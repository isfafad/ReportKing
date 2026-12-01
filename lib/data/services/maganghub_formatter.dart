import 'package:intl/intl.dart';

import '../../domain/models/daily_logbook_entry.dart';

/// Formats daily logbook entries into the exact Maganghub `.txt` and `.md` formats.
class MaganghubLogbookFormatter {
  static final DateFormat _shortDateFmt = DateFormat('dd/MM/yy');
  static final RegExp _dateLineRegex = RegExp(
    r'^(\d{1,2}/\d{1,2}/\d{2,4})(?:\s+.*)?$',
  );

  String formatDate(DateTime date) => _shortDateFmt.format(date);

  /// Formats a single [DailyLogbookEntry] in the exact Maganghub `.txt` layout.
  String formatEntryTxt(DailyLogbookEntry entry) {
    final buf = StringBuffer()
      ..writeln(_shortDateFmt.format(entry.date))
      ..writeln('Uraian Aktivitas');

    final activities = entry.activities
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    if (activities.isEmpty) {
      buf.writeln('- -');
    } else {
      for (final item in activities) {
        final cleaned = item.startsWith('- ') ? item.substring(2).trim() : item;
        buf.writeln('- $cleaned');
      }
    }

    buf
      ..writeln()
      ..writeln('Pembelajaran yang Diperoleh')
      ..writeln(
        entry.learning.trim().isEmpty ? '-' : entry.learning.trim(),
      )
      ..writeln()
      ..writeln('Kendala yang Dialami')
      ..write(
        entry.obstacles.trim().isEmpty ? '-' : entry.obstacles.trim(),
      );

    return buf.toString();
  }

  /// Formats a single [DailyLogbookEntry] in readable Markdown layout.
  String formatEntryMarkdown(DailyLogbookEntry entry) {
    final buf = StringBuffer()
      ..writeln('## ${_shortDateFmt.format(entry.date)}')
      ..writeln()
      ..writeln('### Uraian Aktivitas');

    final activities = entry.activities
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
    if (activities.isEmpty) {
      buf.writeln('- -');
    } else {
      for (final item in activities) {
        final cleaned = item.startsWith('- ') ? item.substring(2).trim() : item;
        buf.writeln('- $cleaned');
      }
    }

    buf
      ..writeln()
      ..writeln('### Pembelajaran yang Diperoleh')
      ..writeln(
        entry.learning.trim().isEmpty ? '-' : entry.learning.trim(),
      )
      ..writeln()
      ..writeln('### Kendala yang Dialami')
      ..write(
        entry.obstacles.trim().isEmpty ? '-' : entry.obstacles.trim(),
      );

    return buf.toString();
  }

  /// Appends [entries] chronologically to [existingContent] without erasing history.
  String appendEntriesToTxt({
    required String existingContent,
    required List<DailyLogbookEntry> entries,
  }) {
    if (entries.isEmpty) return existingContent;
    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
    final newBlocks = sorted.map(formatEntryTxt).join('\n\n');

    final trimmedExisting = existingContent.trimRight();
    if (trimmedExisting.isEmpty) {
      return '$newBlocks\n';
    }
    return '$trimmedExisting\n\n$newBlocks\n';
  }

  /// Appends [entries] chronologically to existing Markdown logbook content.
  String appendEntriesToMarkdown({
    required String existingContent,
    required List<DailyLogbookEntry> entries,
  }) {
    if (entries.isEmpty) return existingContent;
    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
    final newBlocks = sorted.map(formatEntryMarkdown).join('\n\n---\n\n');

    final trimmedExisting = existingContent.trimRight();
    if (trimmedExisting.isEmpty) {
      return '# Maganghub Logbook\n\n$newBlocks\n';
    }
    return '$trimmedExisting\n\n---\n\n$newBlocks\n';
  }

  /// Converts the entire `Maganghub-logbook.txt` content into structured Markdown.
  ///
  /// Preserves every historical and newly appended entry so `.md` mirrors `.txt` 1:1.
  String convertTxtToMarkdown(String txtContent) {
    final normalized = txtContent.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) {
      return '# Maganghub Logbook\n\n_Belum ada catatan logbook._\n';
    }

    final lines = normalized.split('\n');
    final buf = StringBuffer()..writeln('# Maganghub Logbook');
    var hasAnyDateSection = false;
    var lastWasBlank = false;

    void writeBlankOnce() {
      if (!lastWasBlank) {
        buf.writeln();
        lastWasBlank = true;
      }
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        writeBlankOnce();
        continue;
      }

      final dateMatch = _dateLineRegex.firstMatch(trimmed);
      if (dateMatch != null) {
        final dateOnly = dateMatch.group(1)!;
        if (hasAnyDateSection) {
          writeBlankOnce();
          buf.writeln('---');
          buf.writeln();
        } else {
          writeBlankOnce();
        }
        buf.writeln('## $dateOnly');
        buf.writeln();
        hasAnyDateSection = true;
        lastWasBlank = true;
        continue;
      }

      final lower = trimmed.toLowerCase().replaceAll(RegExp(r':+$'), '').trim();
      if (lower == 'uraian aktivitas' ||
          lower == 'uraian aktifitas' ||
          lower == 'pembelajaran yang diperoleh' ||
          lower == 'kendala yang dialami') {
        if (lower != 'uraian aktivitas' && lower != 'uraian aktifitas') {
          writeBlankOnce();
        }
        buf.writeln('### $trimmed');
        lastWasBlank = false;
        continue;
      }

      buf.writeln(trimmed);
      lastWasBlank = false;
    }

    return '${buf.toString().trimRight()}\n';
  }
}
