import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:notes_app/services/link_service.dart';
import 'package:notes_app/services/smart_quill_controller.dart';

void main() {
  group('LinkService & URL Detection Tests', () {
    test('isValidUrl detects URLs correctly', () {
      expect(LinkService.isValidUrl('https://flutter.dev'), isTrue);
      expect(LinkService.isValidUrl('http://example.com/test'), isTrue);
      expect(LinkService.isValidUrl('www.google.com'), isTrue);
      expect(LinkService.isValidUrl('github.com/Dvamhmd/notes_apps'), isTrue);
      expect(LinkService.isValidUrl('Bukan sebuah url'), isFalse);
      expect(LinkService.isValidUrl('user@gmail.com'), isFalse);
      expect(LinkService.isValidUrl('www.nama@gmail.com'), isFalse);
      expect(LinkService.isValidUrl('https://user@gmail.com'), isTrue);
    });

    test('normalizeUrl handles protocol and trailing punctuation', () {
      expect(LinkService.normalizeUrl('google.com'), 'https://google.com');
      expect(LinkService.normalizeUrl('www.youtube.com'), 'https://www.youtube.com');
      expect(LinkService.normalizeUrl('https://flutter.dev.'), 'https://flutter.dev');
      expect(LinkService.normalizeUrl('http://test.com/path,'), 'http://test.com/path');
    });

    test('extractDomain extracts domain name cleanly', () {
      expect(LinkService.extractDomain('https://www.google.com/search'), 'google.com');
      expect(LinkService.extractDomain('https://github.com/user/repo'), 'github.com');
    });

    test('autoFormatLinks formats Quill document correctly', () {
      final text = 'Kunjungi tautan ini: https://flutter.dev dan www.google.com ya.';
      final doc = Document();
      doc.insert(0, text);
      LinkService.autoFormatLinks(doc);

      final flutterIdx = text.indexOf('https://flutter.dev');
      final styleFlutter = doc.collectStyle(flutterIdx, 'https://flutter.dev'.length);
      expect(
        styleFlutter.attributes[Attribute.link.key]?.value,
        'https://flutter.dev',
      );

      final googleIdx = text.indexOf('www.google.com');
      final styleGoogle = doc.collectStyle(googleIdx, 'www.google.com'.length);
      expect(
        styleGoogle.attributes[Attribute.link.key]?.value,
        'https://www.google.com',
      );
    });

    test('SmartQuillController formats links automatically on text replacement', () {
      final controller = SmartQuillController.basic();
      controller.replaceText(0, 0, 'Link: https://flutter.dev selesai', null);

      final style = controller.document.collectStyle(6, 19);
      expect(
        style.attributes[Attribute.link.key]?.value,
        'https://flutter.dev',
      );
    });

    test('autoFormatLinks keeps email addresses (local part and domain) as plain text', () {
      final text =
          'Hubungi budi@gmail.com, nama.id@sub.domain.co.id, www.nama@gmail.com, dan mailto:cs@example.org atau kunjungi google.com.';
      final doc = Document();
      doc.insert(0, text);
      LinkService.autoFormatLinks(doc);

      for (final email in [
        'budi@gmail.com',
        'nama.id@sub.domain.co.id',
        'www.nama@gmail.com',
        'mailto:cs@example.org',
      ]) {
        final idx = text.indexOf(email);
        for (var i = 0; i < email.length; i++) {
          final charStyle = doc.collectStyle(idx + i, 1);
          expect(
            charStyle.attributes[Attribute.link.key],
            isNull,
            reason: 'Char "${email[i]}" in "$email" should not be a link',
          );
        }
      }

      final googleIdx = text.indexOf('google.com');
      final googleStyle = doc.collectStyle(googleIdx, 'google.com'.length);
      expect(
        googleStyle.attributes[Attribute.link.key]?.value,
        'https://google.com',
      );
    });

    test('autoFormatLinks strips stale domain or mailto links from email addresses', () {
      final doc = Document();
      doc.insert(0, 'Kirim ke user@gmail.com sekarang');
      final domainIdx = 'Kirim ke user@'.length;
      doc.format(domainIdx, 'gmail.com'.length, const LinkAttribute('https://gmail.com'));

      LinkService.autoFormatLinks(doc);

      final emailIdx = 'Kirim ke '.length;
      for (var i = 0; i < 'user@gmail.com'.length; i++) {
        final style = doc.collectStyle(emailIdx + i, 1);
        expect(style.attributes[Attribute.link.key], isNull);
      }
    });

    test('SmartQuillController turns linked domain into plain text when prepended with user@', () {
      final controller = SmartQuillController.basic();
      controller.replaceText(0, 0, 'gmail.com', null);
      expect(
        controller.document.collectStyle(0, 'gmail.com'.length).attributes[Attribute.link.key]?.value,
        'https://gmail.com',
      );

      controller.replaceText(0, 0, 'user@', null);
      for (var i = 0; i < 'user@gmail.com'.length; i++) {
        expect(
          controller.document.collectStyle(i, 1).attributes[Attribute.link.key],
          isNull,
        );
      }
    });

    test('URLs with @ in path or userinfo still format as links', () {
      final text = 'Cek https://medium.com/@author dan www.example.com/@user';
      final doc = Document();
      doc.insert(0, text);
      LinkService.autoFormatLinks(doc);

      final mediumIdx = text.indexOf('https://medium.com/@author');
      expect(
        doc.collectStyle(mediumIdx, 'https://medium.com/@author'.length).attributes[Attribute.link.key]?.value,
        'https://medium.com/@author',
      );

      final wwwIdx = text.indexOf('www.example.com/@user');
      expect(
        doc.collectStyle(wwwIdx, 'www.example.com/@user'.length).attributes[Attribute.link.key]?.value,
        'https://www.example.com/@user',
      );
    });
  });
}
