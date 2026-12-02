import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/models/folder_model.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/screens/note_editor_screen.dart';
import 'package:notes_app/screens/note_manage_screen.dart';
import 'package:notes_app/services/storage_service.dart';
import 'package:notes_app/utils/note_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NoteUtils tests', () {
    test('formatDefaultTitle formats creation date in Indonesian short format', () {
      expect(NoteUtils.formatDefaultTitle(DateTime(2026, 12, 2)), '2 Des 2026');
      expect(NoteUtils.formatDefaultTitle(DateTime(2026, 5, 15)), '15 Mei 2026');
      expect(NoteUtils.formatDefaultTitle(DateTime(2026, 8, 1)), '1 Agu 2026');
      expect(NoteUtils.formatDefaultTitle(DateTime(2026, 10, 30)), '30 Okt 2026');
    });

    test('createNewNote sets default title to creation date and preserves folderId', () {
      final createdAt = DateTime(2026, 12, 2, 10, 30);
      final note = NoteUtils.createNewNote(
        folderId: 'folder-123',
        createdAt: createdAt,
      );

      expect(note.title, '2 Des 2026');
      expect(note.folderId, 'folder-123');
      expect(note.createdAt, createdAt);
      expect(note.updatedAt, createdAt);
      expect(note.plainText, '');
    });
  });

  group('Direct new note flow widget tests', () {
    testWidgets('HomeScreen FAB opens NoteEditorScreen directly with creation date as default title', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const NotesApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Catatan Baru'));
      await tester.pumpAndSettle();

      // Should not show CreateNoteDialog
      expect(find.text('Buat Catatan Baru'), findsNothing);
      // Should open NoteEditorScreen directly
      expect(find.byType(NoteEditorScreen), findsOneWidget);

      final expectedTitle = NoteUtils.formatDefaultTitle(DateTime.now());
      expect(find.text(expectedTitle), findsOneWidget);

      // Verify saved in storage with default title
      final storage = StorageService();
      final notes = await storage.getNotes();
      expect(notes.any((n) => n.title == expectedTitle), isTrue);
    });

    testWidgets('NoteEditorScreen falls back to creation date when title is cleared', (
      WidgetTester tester,
    ) async {
      final createdAt = DateTime(2026, 3, 9, 8, 0);
      final note = NoteUtils.createNewNote(createdAt: createdAt);
      NoteModel? savedNote;

      await tester.pumpWidget(
        MaterialApp(
          home: NoteEditorScreen(
            note: note,
            folders: const [],
            isNewNote: true,
            onSave: (updated) {
              savedNote = updated;
            },
            onDelete: (_) {},
            onFolderCreated: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titleField = find.widgetWithText(TextField, '9 Mar 2026');
      expect(titleField, findsOneWidget);

      await tester.enterText(titleField, '   ');
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(savedNote, isNotNull);
      expect(savedNote!.title, '9 Mar 2026');
    });

    testWidgets('NoteManageScreen creates note directly into NoteEditorScreen with initialFolderId', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final folder = FolderModel(
        id: 'f-1',
        name: 'Kerja',
        colorValue: 0xFF3B82F6,
        createdAt: DateTime(2026, 1, 1),
      );

      NoteModel? callbackNote;

      await tester.pumpWidget(
        MaterialApp(
          home: NoteManageScreen(
            notes: const [],
            folders: [folder],
            initialFolderId: 'f-1',
            onNoteSaved: (n) {
              callbackNote = n;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Catatan Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Buat Catatan Baru'), findsNothing);
      expect(find.byType(NoteEditorScreen), findsOneWidget);

      final expectedTitle = NoteUtils.formatDefaultTitle(DateTime.now());
      expect(find.text(expectedTitle), findsOneWidget);
      expect(callbackNote, isNotNull);
      expect(callbackNote!.folderId, 'f-1');
      expect(callbackNote!.title, expectedTitle);
    });
  });
}
