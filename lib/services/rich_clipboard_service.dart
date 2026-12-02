import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill/quill_delta.dart';
import 'html_delta_converter.dart';
import 'link_service.dart';

/// Service that preserves rich text formatting (bold, italic, underline, strike, color,
/// background highlight, font size, headings, lists, alignment, links, line height, dividers)
/// when copying and pasting notes across all Android versions, keyboards, and other apps.
class RichClipboardService {
  static const MethodChannel _channel = MethodChannel('com.example.notes_app/clipboard');

  static Delta? _cachedRichDelta;
  static String? _cachedPlainText;
  static Future<void>? _pendingCopyFuture;
  static bool _isApplyingRichPaste = false;
  static QuillController? activeController;

  /// Whether [insertDeltaAt] is currently composing a rich paste into a controller.
  static bool get isApplyingRichPaste => _isApplyingRichPaste;

  /// Returns the current cached rich delta if available
  static Delta? get cachedRichDelta => _cachedRichDelta;

  /// Returns the current cached plain text
  static String? get cachedPlainText => _cachedPlainText;

  /// Returns true if rich clipboard data is currently held in cache
  static bool get hasData => _cachedRichDelta != null && _cachedPlainText != null;

  /// Set rich clipboard data directly
  static void setRichData(Delta delta, String plainText) {
    _cachedRichDelta = delta;
    _cachedPlainText = plainText;
  }

  /// Clears the internal rich clipboard cache
  static void clearCache() {
    _cachedRichDelta = null;
    _cachedPlainText = null;
    _pendingCopyFuture = null;
  }

  /// Copies the currently selected text along with all its rich text attributes.
  /// Writes both rich HTML and plain text to the Android System Clipboard.
  static Future<void> copySelection(QuillController controller) async {
    final selection = controller.selection;
    if (selection.isCollapsed) return;

    final docLength = controller.document.length;
    final start = selection.start.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final end = selection.end.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final length = end - start;
    if (length <= 0) return;

    final deltaSlice = controller.document.toDelta().slice(start, end);
    final plainText = controller.document.getPlainText(start, length);
    final htmlText = HtmlDeltaConverter.deltaToHtml(deltaSlice);

    _cachedRichDelta = deltaSlice;
    _cachedPlainText = plainText;

    final writeFuture = _writeNativeClipboard(plainText, htmlText);
    _pendingCopyFuture = writeFuture;
    try {
      await writeFuture;
    } finally {
      if (identical(_pendingCopyFuture, writeFuture)) {
        _pendingCopyFuture = null;
      }
    }
  }

  static Future<void> _writeNativeClipboard(String plainText, String htmlText) async {
    // 1. Write rich HTML and plain text to Android Native Clipboard
    bool nativeSuccess = false;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('setClipboardData', {
          'plainText': plainText,
          'htmlText': htmlText,
        });
        nativeSuccess = true;
      } catch (_) {}
    }

    // 2. Fallback / supplementary write to standard Flutter Clipboard
    if (!nativeSuccess) {
      try {
        await Clipboard.setData(ClipboardData(text: plainText));
      } catch (_) {}
    }
  }

  /// Cuts the currently selected text and copies its rich text attributes to clipboard.
  static Future<void> cutSelection(QuillController controller) async {
    final selection = controller.selection;
    if (selection.isCollapsed) return;

    final docLength = controller.document.length;
    final start = selection.start.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final end = selection.end.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final length = end - start;
    if (length <= 0) return;

    await copySelection(controller);

    controller.replaceText(
      start,
      length,
      '',
      TextSelection.collapsed(offset: start),
    );
  }

  /// Synchronously returns cached rich [Delta] if [plainText] is a multi-character
  /// paste matching the last in-app copy (used when Android keyboards commit text directly).
  static Delta? matchCachedDeltaForPlainText(String plainText) {
    if (_cachedRichDelta == null || _cachedPlainText == null) return null;
    if (plainText.length < 2 && !plainText.contains('\n')) return null;

    final normInput = plainText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final normCached = _cachedPlainText!.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    if (normInput == normCached) {
      return _cachedRichDelta;
    }
    return null;
  }

  /// Checks Android's native clipboard asynchronously after an IME plain-text paste
  /// (e.g. Gboard or Samsung Keyboard clipboard strip) and upgrades the pasted range
  /// with rich formatting if the system clipboard holds matching HTML.
  static Future<void> upgradePlainPasteIfRichHtml(
    QuillController controller,
    int startIndex,
    String insertedText, {
    bool Function()? isDisposed,
  }) async {
    if (insertedText.length < 2 && !insertedText.contains('\n')) return;
    if (_pendingCopyFuture != null) {
      try {
        await _pendingCopyFuture;
      } catch (_) {}
    }
    if (isDisposed?.call() == true) return;

    final clip = await _readClipboard();
    if (isDisposed?.call() == true) return;

    final normInserted = insertedText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final normClip = clip.plainText?.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    Delta? richDelta;
    if (_cachedRichDelta != null &&
        _cachedPlainText != null &&
        _cachedPlainText!.replaceAll('\r\n', '\n').replaceAll('\r', '\n') == normInserted &&
        (normClip == null || normClip == normInserted)) {
      richDelta = _cachedRichDelta;
    } else if (clip.hasHtml &&
        clip.htmlText != null &&
        normClip != null &&
        normClip == normInserted) {
      final parsed = HtmlDeltaConverter.htmlToDelta(clip.htmlText!);
      if (parsed.isNotEmpty) {
        richDelta = parsed;
      }
    }

    if (richDelta == null || richDelta.isEmpty) return;

    final docLen = controller.document.length;
    if (startIndex < 0 || startIndex + insertedText.length >= docLen) return;
    final currentSlice = controller.document.getPlainText(startIndex, insertedText.length);
    if (currentSlice != insertedText) return;

    insertDeltaAt(controller, startIndex, insertedText.length, richDelta);
  }

  static Future<({String? plainText, String? htmlText, bool hasHtml})> _readClipboard() async {
    String? nativePlainText;
    String? nativeHtmlText;
    bool hasNativeHtml = false;

    // 1. Check Native Android rich clipboard
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final res = await _channel.invokeMethod<Map>('getClipboardData');
        if (res != null) {
          nativePlainText = res['plainText']?.toString();
          nativeHtmlText = res['htmlText']?.toString();
          hasNativeHtml = res['hasHtml'] == true &&
              nativeHtmlText != null &&
              nativeHtmlText.trim().isNotEmpty;
        }
      } catch (_) {}
    }

    // 2. Fallback to standard Flutter Clipboard if native plain text is absent
    if (nativePlainText == null || nativePlainText.isEmpty) {
      try {
        final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
        if (clipboardData?.text != null && clipboardData!.text!.isNotEmpty) {
          nativePlainText = clipboardData.text;
        } else if (nativePlainText != null && nativePlainText.isEmpty && !hasNativeHtml) {
          nativePlainText = null;
        }
      } catch (_) {}
    }

    return (
      plainText: nativePlainText,
      htmlText: nativeHtmlText,
      hasHtml: hasNativeHtml,
    );
  }

  /// Pastes clipboard content. If rich formatting is available (either from native Android
  /// HTML clipboard, Gboard, external apps, or internal cache), it converts and inserts
  /// preserving all rich formatting (size, color, align, bold, list, header, etc.).
  static Future<bool> paste(QuillController controller) async {
    if (_pendingCopyFuture != null) {
      try {
        await _pendingCopyFuture;
      } catch (_) {}
    }

    final clip = await _readClipboard();
    final nativePlainText = clip.plainText;
    final nativeHtmlText = clip.htmlText;
    final hasNativeHtml = clip.hasHtml;

    final selection = controller.selection;
    final docLength = controller.document.length;
    final start = selection.start.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final end = selection.end.clamp(0, docLength > 0 ? docLength - 1 : 0);
    final length = selection.isCollapsed ? 0 : (end - start);

    // Normalize strings for matching
    final normClip = nativePlainText?.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    final normCached = _cachedPlainText?.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();

    final isMatchingCachedDelta = _cachedRichDelta != null &&
        (nativePlainText == null ||
         _cachedPlainText == nativePlainText ||
         (normClip != null && normCached != null && normClip == normCached));

    // A. Priority 1: Use cached rich Delta if copied within this app session
    if (isMatchingCachedDelta && _cachedRichDelta != null) {
      insertDeltaAt(controller, start, length, _cachedRichDelta!);
      return true;
    }

    // B. Priority 2: Use Native HTML clipboard data if available (from Chrome, Docs, Word, Gboard, etc.)
    if (hasNativeHtml && nativeHtmlText != null && nativeHtmlText.trim().isNotEmpty) {
      final richDelta = HtmlDeltaConverter.htmlToDelta(nativeHtmlText);
      if (richDelta.isNotEmpty) {
        insertDeltaAt(controller, start, length, richDelta);
        return true;
      }
    }

    // C. Priority 3: Check if plain text is raw JSON Delta or contains HTML tags
    if (nativePlainText != null && nativePlainText.isNotEmpty) {
      final trimmedText = nativePlainText.trim();

      // Check if it's JSON Delta array: e.g. [{"insert":"..."}]
      if (trimmedText.startsWith('[') && trimmedText.endsWith(']')) {
        try {
          final decoded = json.decode(trimmedText);
          if (decoded is List) {
            final deltaFromJson = Delta.fromJson(decoded);
            insertDeltaAt(controller, start, length, deltaFromJson);
            return true;
          }
        } catch (_) {}
      }

      // Check if text is raw HTML string: e.g. <p><b>...</b></p>
      if (trimmedText.startsWith('<') && trimmedText.contains('>') &&
          (trimmedText.contains('<p') ||
           trimmedText.contains('<span') ||
           trimmedText.contains('<h') ||
           trimmedText.contains('<b') ||
           trimmedText.contains('<i') ||
           trimmedText.contains('<u') ||
           trimmedText.contains('<div') ||
           trimmedText.contains('<ul') ||
           trimmedText.contains('<ol'))) {
        final richDelta = HtmlDeltaConverter.htmlToDelta(trimmedText);
        if (richDelta.isNotEmpty) {
          insertDeltaAt(controller, start, length, richDelta);
          return true;
        }
      }

      // Standard plain text paste
      controller.replaceText(
        start,
        length,
        nativePlainText,
        TextSelection.collapsed(offset: start + nativePlainText.length),
      );
      return true;
    }

    return false;
  }

  /// Inserts a rich Delta at the specified offset, replacing [replaceLength] characters,
  /// perfectly preserving all inline (size, color, styles) and block (align, headers, lists) attributes.
  static void insertDeltaAt(
    QuillController controller,
    int start,
    int replaceLength,
    Delta richDelta,
  ) {
    if (richDelta.isEmpty) return;

    // Clean trailing single newline from delta if inserting inline without replacing a whole line
    final ops = richDelta.toList();
    final cleanOps = <Operation>[];

    for (int i = 0; i < ops.length; i++) {
      final op = ops[i];
      if (i == ops.length - 1 && op.data is String) {
        final str = op.data as String;
        // If it's a single trailing newline with no block attributes, strip it to prevent unwanted empty paragraph
        if (str == '\n' && (op.attributes == null || op.attributes!.isEmpty)) {
          continue;
        } else if (str.endsWith('\n') && (op.attributes == null || op.attributes!.isEmpty)) {
          final trimmedStr = str.substring(0, str.length - 1);
          if (trimmedStr.isNotEmpty) {
            cleanOps.add(Operation.insert(trimmedStr, op.attributes));
          }
          continue;
        }
      }
      cleanOps.add(op);
    }

    if (cleanOps.isEmpty && replaceLength == 0) return;

    int totalInsertedLength = 0;
    for (final op in cleanOps) {
      if (op.data is String) {
        totalInsertedLength += (op.data as String).length;
      } else {
        totalInsertedLength += 1;
      }
    }

    final changeDelta = Delta();
    if (start > 0) {
      changeDelta.retain(start);
    }
    if (replaceLength > 0) {
      changeDelta.delete(replaceLength);
    }
    for (final op in cleanOps) {
      changeDelta.push(op);
    }

    final targetCursor = start + totalInsertedLength;
    final newSelection = TextSelection.collapsed(offset: targetCursor);

    _isApplyingRichPaste = true;
    try {
      controller.compose(
        changeDelta,
        newSelection,
        ChangeSource.local,
      );
      LinkService.autoFormatLinks(controller.document);
      final maxOffset = controller.document.length > 0 ? controller.document.length - 1 : 0;
      controller.updateSelection(
        TextSelection.collapsed(offset: targetCursor.clamp(0, maxOffset)),
        ChangeSource.local,
      );
    } finally {
      _isApplyingRichPaste = false;
    }
  }
}
