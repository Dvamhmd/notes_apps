import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/models/note_model.dart';
import 'package:notes_app/screens/note_editor_screen.dart';

void main() {
  Widget buildTestApp(NoteModel note) {
    return MaterialApp(
      localizationsDelegates: const [
        FlutterQuillLocalizations.delegate,
      ],
      home: NoteEditorScreen(
        note: note,
        folders: const [],
        onSave: (_) {},
        onDelete: (_) {},
        onFolderCreated: (_) {},
      ),
    );
  }

  testWidgets('Bullet list aligns flush left with normal text (no inward indent)', (WidgetTester tester) async {
    final deltaJson = jsonEncode([
      {'insert': '4 Nama Binatang\nAnjing'},
      {
        'insert': '\n',
        'attributes': {'list': 'bullet'},
      },
      {'insert': 'Babi'},
      {
        'insert': '\n',
        'attributes': {'list': 'bullet'},
      },
    ]);

    final note = NoteModel(
      id: 'n1',
      title: 'Test Bullet',
      contentJson: deltaJson,
      plainText: '4 Nama Binatang\nAnjing\nBabi',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(buildTestApp(note));
    await tester.pumpAndSettle();

    final editorFinder = find.byType(QuillEditor);
    expect(editorFinder, findsOneWidget);
    final editorLeft = tester.getTopLeft(editorFinder).dx;

    // Bullet circles are rendered as DecoratedBox/Container with BoxShape.circle inside QuillEditor
    final bulletFinder = find.descendant(
      of: editorFinder,
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(bulletFinder, findsNWidgets(2));

    final firstBulletLeft = tester.getTopLeft(bulletFinder.first).dx;
    final secondBulletLeft = tester.getTopLeft(bulletFinder.last).dx;

    expect(firstBulletLeft, moreOrLessEquals(editorLeft, epsilon: 0.5));
    expect(secondBulletLeft, moreOrLessEquals(editorLeft, epsilon: 0.5));
  });

  testWidgets('Ordered list numbers align flush left with normal text (no inward indent)', (WidgetTester tester) async {
    final deltaJson = jsonEncode([
      {'insert': '4 Nama Binatang\nAnjing'},
      {
        'insert': '\n',
        'attributes': {'list': 'ordered'},
      },
      {'insert': 'Babi'},
      {
        'insert': '\n',
        'attributes': {'list': 'ordered'},
      },
    ]);

    final note = NoteModel(
      id: 'n2',
      title: 'Test Numbering',
      contentJson: deltaJson,
      plainText: '4 Nama Binatang\nAnjing\nBabi',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(buildTestApp(note));
    await tester.pumpAndSettle();

    final editorFinder = find.byType(QuillEditor);
    expect(editorFinder, findsOneWidget);
    final editorLeft = tester.getTopLeft(editorFinder).dx;

    final num1Finder = find.descendant(of: editorFinder, matching: find.text('1.'));
    final num2Finder = find.descendant(of: editorFinder, matching: find.text('2.'));
    expect(num1Finder, findsOneWidget);
    expect(num2Finder, findsOneWidget);

    final num1Left = tester.getTopLeft(num1Finder).dx;
    final num2Left = tester.getTopLeft(num2Finder).dx;

    expect(num1Left, moreOrLessEquals(editorLeft, epsilon: 0.5));
    expect(num2Left, moreOrLessEquals(editorLeft, epsilon: 0.5));
  });

  testWidgets('Explicitly indented list item still indents inward', (WidgetTester tester) async {
    final deltaJson = jsonEncode([
      {'insert': 'Top'},
      {
        'insert': '\n',
        'attributes': {'list': 'bullet'},
      },
      {'insert': 'Nested'},
      {
        'insert': '\n',
        'attributes': {'list': 'bullet', 'indent': 1},
      },
    ]);

    final note = NoteModel(
      id: 'n3',
      title: 'Test Nested',
      contentJson: deltaJson,
      plainText: 'Top\nNested',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(buildTestApp(note));
    await tester.pumpAndSettle();

    final editorFinder = find.byType(QuillEditor);
    final editorLeft = tester.getTopLeft(editorFinder).dx;

    final bulletFinder = find.descendant(
      of: editorFinder,
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(bulletFinder, findsNWidgets(2));

    final topBulletLeft = tester.getTopLeft(bulletFinder.first).dx;
    final nestedBulletLeft = tester.getTopLeft(bulletFinder.last).dx;

    expect(topBulletLeft, moreOrLessEquals(editorLeft, epsilon: 0.5));
    expect(nestedBulletLeft, greaterThan(topBulletLeft + 10.0));
  });
}
