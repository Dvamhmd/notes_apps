import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/widgets/custom_toolbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Note color picker shows 6 base colors and supports adding/removing custom color', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final doc = Document()..insert(0, 'Contoh teks catatan\n');
    final controller = QuillController(
      document: doc,
      selection: const TextSelection(baseOffset: 0, extentOffset: 6),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomToolbar(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open text color picker
    await tester.tap(find.byTooltip('Warna Teks'));
    await tester.pumpAndSettle();

    // Verify 6 basic colors exist under Pilihan Utama
    expect(find.text('Pilihan Utama'), findsOneWidget);
    expect(find.byTooltip('Hitam (Default)'), findsOneWidget);
    expect(find.byTooltip('Biru'), findsOneWidget);
    expect(find.byTooltip('Merah'), findsOneWidget);
    expect(find.byTooltip('Kuning'), findsOneWidget);
    expect(find.byTooltip('Hijau'), findsOneWidget);
    expect(find.byTooltip('Orange'), findsOneWidget);
    expect(find.text('Warna Custom'), findsNothing);

    // Open custom color creator
    await tester.tap(find.byTooltip('Tambah Warna Custom'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Warna Custom'), findsOneWidget);

    // Enter a custom hex color
    final hexField = find.byType(TextField);
    await tester.enterText(hexField, '#FF00AA');
    await tester.pumpAndSettle();

    // Add and apply custom color
    await tester.tap(find.text('Tambah & Gunakan Warna'));
    await tester.pumpAndSettle();

    // Verify applied to controller selection
    final colorAttr = controller.getSelectionStyle().attributes[Attribute.color.key];
    expect(colorAttr?.value, '#FF00AA');

    // Reopen color picker and verify custom color is saved & displayed
    await tester.tap(find.byTooltip('Warna Teks'));
    await tester.pumpAndSettle();

    expect(find.text('Warna Custom'), findsOneWidget);
    expect(find.byTooltip('#FF00AA'), findsOneWidget);

    // Remove custom color via close icon
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();

    expect(find.text('Warna Custom'), findsNothing);
    expect(find.byTooltip('#FF00AA'), findsNothing);

    controller.dispose();
  });
}
