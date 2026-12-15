import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/main.dart';
import 'package:notes_app/widgets/note_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'NoteCard only starts drag from top-right hand icon, not when scrolling card body',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const NotesApp());
      await tester.pumpAndSettle();

      final noteCardFinder = find.byType(NoteCard).first;
      expect(noteCardFinder, findsOneWidget);

      final handIconFinder = find.descendant(
        of: noteCardFinder,
        matching: find.byIcon(Icons.pan_tool_rounded),
      );
      expect(handIconFinder, findsOneWidget);

      // Verify hand icon sits in the top-right area of the NoteCard.
      final cardRect = tester.getRect(noteCardFinder);
      final handRect = tester.getRect(handIconFinder);
      expect(handRect.center.dx, greaterThan(cardRect.center.dx));
      expect(handRect.center.dy, lessThan(cardRect.center.dy));

      // Dragging from the card body (e.g. title/center) must NOT trigger note drag.
      final bodyGesture = await tester.startGesture(cardRect.centerLeft + const Offset(24, 0));
      await tester.pump(const Duration(milliseconds: 50));
      await bodyGesture.moveBy(const Offset(0, -80));
      await tester.pump();
      expect(find.text('Geser ke folder target...'), findsNothing);
      await bodyGesture.up();
      await tester.pumpAndSettle();

      // Dragging from the hand icon in the top-right corner MUST start dragging the note.
      final handleGesture = await tester.startGesture(handRect.center);
      await tester.pump(const Duration(milliseconds: 50));
      await handleGesture.moveBy(const Offset(0, -60));
      await tester.pump();
      expect(find.text('Geser ke folder target...'), findsOneWidget);

      await handleGesture.up();
      await tester.pumpAndSettle();
    },
  );
}
