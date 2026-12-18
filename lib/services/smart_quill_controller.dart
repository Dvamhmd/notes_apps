// ignore_for_file: experimental_member_use
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'link_service.dart';
import 'rich_clipboard_service.dart';

/// Smart QuillController that preserves formatting across lines and spaces
/// and automatically detects URLs to make them clickable.
class SmartQuillController extends QuillController {
  SmartQuillController({
    required super.document,
    required super.selection,
    super.readOnly = false,
  }) {
    LinkService.autoFormatLinks(document);
  }

  factory SmartQuillController.basic() {
    final doc = Document();
    return SmartQuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  final Map<String, Attribute> _lastActiveInlineMap = <String, Attribute>{};
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  bool clipboardSelection(bool copy) {
    if (selection.isCollapsed) return false;
    if (copy) {
      RichClipboardService.copySelection(this);
    } else {
      if (readOnly) return false;
      RichClipboardService.cutSelection(this);
    }
    return true;
  }

  @override
  Future<bool> clipboardPaste({void Function()? updateEditor}) async {
    if (readOnly || !selection.isValid) return true;
    final pasted = await RichClipboardService.paste(this);
    if (pasted) {
      updateEditor?.call();
    }
    return pasted;
  }

  @override
  void formatSelection(Attribute? attribute, {bool shouldNotifyListeners = true}) {
    super.formatSelection(attribute, shouldNotifyListeners: shouldNotifyListeners);
    if (attribute != null && attribute.scope == AttributeScope.inline) {
      if (attribute.value == null) {
        _lastActiveInlineMap.remove(attribute.key);
      } else {
        _lastActiveInlineMap[attribute.key] = attribute;
      }
    }
  }

  @override
  void replaceText(
    int index,
    int len,
    Object? data,
    TextSelection? textSelection, {
    bool ignoreFocus = false,
    bool shouldNotifyListeners = true,
  }) {
    // Intercept plain-text pastes coming from Android IME/keyboard clipboard chips
    // (e.g. Gboard / Samsung Keyboard) and preserve rich formatting when matched.
    if (!RichClipboardService.isApplyingRichPaste &&
        data is String &&
        data.isNotEmpty) {
      final cachedDelta = RichClipboardService.matchCachedDeltaForPlainText(data);
      if (cachedDelta != null) {
        RichClipboardService.insertDeltaAt(this, index, len, cachedDelta);
        return;
      }
    }

    Map<String, Attribute>? deletedInlineMap;
    bool isDeletionAtBoundary = false;

    if (len > 0) {
      // Capture the inline style of the text being deleted
      try {
        final collected = document.collectStyle(index, len);
        final inlineMap = <String, Attribute>{};
        for (final entry in collected.attributes.entries) {
          if (entry.value.scope == AttributeScope.inline) {
            inlineMap[entry.key] = entry.value;
          }
        }
        deletedInlineMap = inlineMap;
      } catch (_) {}

      if (index > 0) {
        try {
          final prevChar = document.getPlainText(index - 1, 1);
          if (prevChar == '\n' || prevChar == ' ' || prevChar == '\t' || prevChar == '\r') {
            isDeletionAtBoundary = true;
          }
        } catch (_) {}
      }
    }

    super.replaceText(
      index,
      len,
      data,
      textSelection,
      ignoreFocus: ignoreFocus,
      shouldNotifyListeners: shouldNotifyListeners,
    );

    // Auto-detect links in the edited line(s) if text was inserted, deleted, or changed
    if ((data is String && data.isNotEmpty) || len > 0) {
      final insertedLen = data is String ? data.length : 0;
      LinkService.autoFormatLinksInRange(document, index, insertedLen);
    }

    if (data is String && data.isNotEmpty) {
      if (!RichClipboardService.isApplyingRichPaste &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          (data.length >= 2 || data.contains('\n'))) {
        RichClipboardService.upgradePlainPasteIfRichHtml(
          this,
          index,
          data,
          isDisposed: () => _disposed,
        );
      }
    }

    // If text was inserted, update _lastActiveInlineMap from current selection style
    if (data is String && data.isNotEmpty) {
      final currentStyle = getSelectionStyle();
      final inlineMap = <String, Attribute>{};
      for (final entry in currentStyle.attributes.entries) {
        if (entry.value.scope == AttributeScope.inline) {
          inlineMap[entry.key] = entry.value;
        }
      }
      _lastActiveInlineMap
        ..clear()
        ..addAll(inlineMap);
    }

    // If a deletion occurred at a newline or space boundary, restore the style of the deleted text
    if (len > 0 && (data is! String || data.isEmpty) && isDeletionAtBoundary && deletedInlineMap != null) {
      final targetMap = deletedInlineMap;
      final baseStyle = document.collectStyle(index, 0);

      // Compute attributes that need to be toggled to match targetMap
      // 1. Attributes in baseStyle that are NOT in targetMap -> set to null
      for (final entry in baseStyle.attributes.entries) {
        if (entry.value.scope == AttributeScope.inline) {
          if (!targetMap.containsKey(entry.key)) {
            toggledStyle = toggledStyle.put(Attribute.clone(entry.value, null));
          } else if (targetMap[entry.key]!.value != entry.value.value) {
            toggledStyle = toggledStyle.put(targetMap[entry.key]!);
          }
        }
      }
      // 2. Attributes in targetMap that are NOT in baseStyle -> set to targetMap value
      for (final entry in targetMap.entries) {
        if (entry.value.scope == AttributeScope.inline) {
          if (!baseStyle.attributes.containsKey(entry.key)) {
            toggledStyle = toggledStyle.put(entry.value);
          }
        }
      }

      if (shouldNotifyListeners) {
        notifyListeners();
      }
    }
  }
}

