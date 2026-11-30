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
  });
}
