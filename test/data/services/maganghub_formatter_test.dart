import 'package:flutter_test/flutter_test.dart';
import 'package:report_king/data/services/maganghub_formatter.dart';
import 'package:report_king/domain/models/daily_logbook_entry.dart';

void main() {
  group('MaganghubLogbookFormatter', () {
    final formatter = MaganghubLogbookFormatter();
    final now = DateTime(2026, 11, 26, 17, 0);

    final entry = DailyLogbookEntry(
      id: 'd1',
      date: DateTime(2026, 11, 26),
      activities: const [
        'Setting ulang 4 perangkat Wi-Fi menjadi mode Access Point.',
        'Memperbarui SSID dan password masing-masing ruang.',
      ],
      learning:
          'Memahami konfigurasi mode Access Point dan penonaktifan DHCP agar jaringan stabil.',
      obstacles:
          'Salah satu router lama sempat mengalami konflik IP default saat dihubungkan ke switch.',
      createdAt: now,
      updatedAt: now,
    );

    test('formats single entry in exact Maganghub .txt layout', () {
      final out = formatter.formatEntryTxt(entry);

      expect(
        out,
        equals('''26/11/26
Uraian Aktivitas
- Setting ulang 4 perangkat Wi-Fi menjadi mode Access Point.
- Memperbarui SSID dan password masing-masing ruang.

Pembelajaran yang Diperoleh
Memahami konfigurasi mode Access Point dan penonaktifan DHCP agar jaringan stabil.

Kendala yang Dialami
Salah satu router lama sempat mengalami konflik IP default saat dihubungkan ke switch.'''),
      );
    });

    test('appends new entry chronologically onto existing .txt without overwriting history', () {
      const existingTxt = '''24/11/26
Uraian Aktivitas
- Membimbing rekan tim CI/CD pipeline.

Pembelajaran yang Diperoleh
Pengalaman pendampingan teknis.

Kendala yang Dialami
Kesesuaian izin akses direktori runner.
''';

      final updated = formatter.appendEntriesToTxt(
        existingContent: existingTxt,
        entries: [entry],
      );

      expect(updated, startsWith('24/11/26\nUraian Aktivitas'));
      expect(updated, contains('26/11/26\nUraian Aktivitas'));
      expect(updated.indexOf('24/11/26'), lessThan(updated.indexOf('26/11/26')));
    });

    test('formats and appends Markdown .md output', () {
      final updatedMd = formatter.appendEntriesToMarkdown(
        existingContent: '',
        entries: [entry],
      );

      expect(updatedMd, startsWith('# Maganghub Logbook'));
      expect(updatedMd, contains('## 26/11/26'));
      expect(updatedMd, contains('### Uraian Aktivitas'));
      expect(updatedMd, contains('### Pembelajaran yang Diperoleh'));
      expect(updatedMd, contains('### Kendala yang Dialami'));
    });

    test('converts entire multi-day Maganghub .txt into structured .md', () {
      const fullTxt = '''24/11/26
Uraian Aktivitas
- Membimbing rekan tim CI/CD pipeline.

Pembelajaran yang Diperoleh
Pengalaman pendampingan teknis.

Kendala yang Dialami
Izin akses direktori runner.

25/11/26
Uraian Aktivitas
- Menyusun panduan deployment Docker Compose.

Pembelajaran yang Diperoleh
Pemetaan spesifikasi container.

Kendala yang Dialami
Perbedaan server block Nginx.
''';

      final md = formatter.convertTxtToMarkdown(fullTxt);

      expect(md, startsWith('# Maganghub Logbook'));
      expect(md, contains('## 24/11/26'));
      expect(md, contains('## 25/11/26'));
      expect(md, contains('---'));
      expect(md, contains('### Uraian Aktivitas'));
      expect(md, contains('- Membimbing rekan tim CI/CD pipeline.'));
      expect(md, contains('### Pembelajaran yang Diperoleh'));
      expect(md, contains('### Kendala yang Dialami'));
      expect(md, contains('Perbedaan server block Nginx.'));
    });

    test('handles Uraian Aktifitas spelling and strips date suffixes in .md', () {
      const txtWithVariants = '''23/09/26
Uraian Aktifitas
- Menganalisis kode sistem cpb.

Pembelajaran yang diperoleh
Pemahaman teknis bertambah.

Kendala yang dialami
Passing data Laravel.

24/09/26 [TIDAK COMMIT SESUAI HARI]
Uraian Aktivitas
- Menganalisa kode sistem cpb pada bagian edit.
''';

      final md = formatter.convertTxtToMarkdown(txtWithVariants);

      expect(md, contains('## 23/09/26'));
      expect(md, contains('### Uraian Aktifitas'));
      expect(md, contains('### Pembelajaran yang diperoleh'));
      expect(md, contains('### Kendala yang dialami'));
      expect(md, contains('## 24/09/26'));
      expect(md, isNot(contains('[TIDAK COMMIT SESUAI HARI]')));
    });
  });
}
