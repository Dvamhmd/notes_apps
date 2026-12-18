import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/widgets/divider_embed_builder.dart';
import 'package:notes_app/widgets/divider_sheet.dart';
import 'package:notes_app/widgets/editor_selection_dropdown.dart';
import 'package:notes_app/widgets/quill_cursor_handle_overlay.dart';

void main() {
  Widget buildTestEditor({
    required QuillController controller,
    required FocusNode focusNode,
    required GlobalKey<QuillEditorState> editorKey,
    required VoidCallback onInsertDivider,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.only(top: 120),
          child: QuillCursorHandleOverlay(
            controller: controller,
            focusNode: focusNode,
            editorKey: editorKey,
            child: QuillEditor.basic(
              key: editorKey,
              controller: controller,
              focusNode: focusNode,
              config: QuillEditorConfig(
                enableInteractiveSelection: true,
                showCursor: true,
                embedBuilders: [DividerEmbedBuilder()],
                contextMenuBuilder: (context, rawEditorState) {
                  return EditorSelectionDropdown(
                    controller: controller,
                    rawEditorState: rawEditorState,
                    onInsertDivider: onInsertDivider,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Dropdown appears on text selection and toggles Bold/Italic/Underline', (tester) async {
    final doc = Document()..insert(0, 'Halo dunia catatan');
    final controller = QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    final focusNode = FocusNode();
    final editorKey = GlobalKey<QuillEditorState>();

    await tester.pumpWidget(
      buildTestEditor(
        controller: controller,
        focusNode: focusNode,
        editorKey: editorKey,
        onInsertDivider: () {},
      ),
    );
    await tester.pumpAndSettle();

    // Focus editor and select 'Halo'
    await tester.tap(find.byKey(editorKey));
    await tester.pumpAndSettle();

    controller.updateSelection(
      const TextSelection(baseOffset: 0, extentOffset: 4),
      ChangeSource.local,
    );
    await tester.pump();
    editorKey.currentState!.editableTextKey.currentState!.showToolbar();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editor_selection_dropdown')), findsOneWidget);
    expect(find.text('Bold'), findsOneWidget);
    expect(find.text('Italic'), findsOneWidget);
    expect(find.text('Underline'), findsOneWidget);
    expect(find.text('Sisipkan Garis Pemisah'), findsOneWidget);

    // Toggle Bold, Italic, Underline
    await tester.tap(find.byKey(const Key('editor_dropdown_bold')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('editor_dropdown_italic')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('editor_dropdown_underline')));
    await tester.pumpAndSettle();

    final style = controller.document.collectStyle(0, 4);
    expect(style.attributes.containsKey(Attribute.bold.key), isTrue);
    expect(style.attributes.containsKey(Attribute.italic.key), isTrue);
    expect(style.attributes.containsKey(Attribute.underline.key), isTrue);

    // Toggle Bold off
    await tester.tap(find.byKey(const Key('editor_dropdown_bold')));
    await tester.pumpAndSettle();
    final updatedStyle = controller.document.collectStyle(0, 4);
    expect(updatedStyle.attributes.containsKey(Attribute.bold.key), isFalse);
    expect(updatedStyle.attributes.containsKey(Attribute.italic.key), isTrue);
  });

  testWidgets('Dropdown appears on teardrop tap and inserts divider', (tester) async {
    final doc = Document()..insert(0, 'Baris pertama');
    final controller = QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    final focusNode = FocusNode();
    final editorKey = GlobalKey<QuillEditorState>();
    bool dividerTriggered = false;

    await tester.pumpWidget(
      buildTestEditor(
        controller: controller,
        focusNode: focusNode,
        editorKey: editorKey,
        onInsertDivider: () {
          dividerTriggered = true;
          DividerSheet.insertDivider(controller, '{"color":"#4F46E5","thickness":2.5,"style":"solid"}');
        },
      ),
    );
    await tester.pumpAndSettle();

    // Tap editor to show teardrop handle
    await tester.tap(find.byKey(editorKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final teardropFinder = find.byKey(const Key('quill_cursor_teardrop_handle'));
    expect(teardropFinder, findsOneWidget);

    // Tap teardrop handle to open dropdown
    await tester.tap(teardropFinder);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('editor_selection_dropdown')), findsOneWidget);
    expect(find.byKey(const Key('editor_dropdown_bold')), findsOneWidget);
    expect(find.byKey(const Key('editor_dropdown_italic')), findsOneWidget);
    expect(find.byKey(const Key('editor_dropdown_underline')), findsOneWidget);
    expect(find.byKey(const Key('editor_dropdown_divider')), findsOneWidget);

    // Tap "Sisipkan Garis Pemisah"
    await tester.tap(find.byKey(const Key('editor_dropdown_divider')));
    await tester.pumpAndSettle();

    expect(dividerTriggered, isTrue);
    expect(find.byKey(const Key('editor_selection_dropdown')), findsNothing);

    final deltaOps = controller.document.toDelta().toJson();
    final hasDivider = deltaOps.any(
      (op) => op['insert'] is Map && (op['insert'] as Map).containsKey('divider'),
    );
    expect(hasDivider, isTrue);
  });
}
