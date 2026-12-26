import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sakina/features/mushaf/mushaf_screen.dart';


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF reader reuses its surah and verse index across tab visits', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final first = await container.read(mushafDataProvider.future);
    final second = await container.read(mushafDataProvider.future);
    expect(second, same(first));
    final pages = first['pages'] as List<dynamic>;
    expect(pages.length, 604);
    expect((pages.first as List).first.take(2), [1, 1]);
    expect([for (final page in pages) ...(page as List)].length, 6236);
  });

  test('the searchable Hisn text contains all chapters and source notes', () async {
    final chapters = jsonDecode(await rootBundle.loadString(
        'assets/books/hisn-al-muslim.json')) as List;
    expect(chapters.length, 135);
    final paragraphs = chapters.expand((chapter) => chapter['paragraphs'] as List);
    expect(paragraphs.length, 291);
    expect(paragraphs.expand((paragraph) => paragraph['notes'] as List).length, 314);
    expect(chapters.every((chapter) => chapter['page'] is int), isTrue);
  });

  test('all original Mushaf PDF segments are bundled in order', () async {
    var size = 0;
    for (var index = 0; index <= 5; index++) {
      final suffix = index.toString().padLeft(2, '0');
      final part = await rootBundle.load('assets/books/mushaf.pdf.$suffix');
      size += part.lengthInBytes;
    }
    expect(size, 15183583);
  });

  test('offline mushaf contains every ayah exactly once in 604 pages', () async {
    final index = jsonDecode(await rootBundle.loadString(
        'assets/data/mushaf_pages.json')) as Map<String, dynamic>;
    final pages = index['pages'] as List<dynamic>;
    final surahs = index['surahs'] as List<dynamic>;
    final parts = await Future.wait([
      for (var i = 0; i < 16; i++)
        rootBundle.loadString('assets/data/mushaf/part_${i.toString().padLeft(2, '0')}.txt'),
    ]);
    final text = utf8.decode(gzip.decode(base64Decode(parts.join())));

    expect(pages.length, 604);
    expect(surahs.length, 114);
    expect(text.contains('Tanzil Quran Text (Uthmani, Version 1.1)'), isTrue);

    final verses = <String, String>{};
    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final first = line.indexOf('|');
      final second = line.indexOf('|', first + 1);
      expect(first, greaterThan(0));
      expect(second, greaterThan(first));
      final key = '${line.substring(0, first)}:${line.substring(first + 1, second)}';
      expect(verses.containsKey(key), isFalse, reason: key);
      verses[key] = line.substring(second + 1);
      expect(verses[key], isNotEmpty);
    }

    final indexKeys = <String>[];
    for (final page in pages) {
      expect(page, isNotEmpty);
      for (final entry in page as List<dynamic>) {
        final ayah = entry as List<dynamic>;
        indexKeys.add('${ayah[0]}:${ayah[1]}');
      }
    }
    final expected = <String>[
      for (var chapter = 1; chapter <= surahs.length; chapter++)
        for (var ayah = 1;
            ayah <= ((surahs[chapter - 1] as Map<String, dynamic>)['count'] as int);
            ayah++)
          '$chapter:$ayah',
    ];
    expect(indexKeys, expected);
    expect(verses.keys.toList(), expected);
    expect(verses.length, 6236);
    expect(indexKeys.first, '1:1');
    expect(indexKeys.last, '114:6');

    final parsed = parseMushafSources([
      await rootBundle.loadString('assets/data/mushaf_pages.json'),
      parts.join(),
    ]);
    final parsedPages = parsed['pages'] as List<dynamic>;
    for (final page in parsedPages) {
      for (final entry in page as List<dynamic>) {
        final ayah = entry as List<dynamic>;
        expect(ayah.length, 3);
        expect(ayah[2], verses['${ayah[0]}:${ayah[1]}']);
      }
    }
    expect(((parsedPages[0] as List).first as List)[2], verses['1:1']);
    expect(((parsedPages[1] as List).first as List)[2], verses['2:1']);

    const marks = {
      'fatha': '\u064E',
      'damma': '\u064F',
      'kasra': '\u0650',
      'shadda': '\u0651',
      'sukun': '\u0652',
    };
    final sourceCorpus = StringBuffer();
    final shownCorpus = StringBuffer();
    for (final page in parsedPages) {
      for (final entry in page as List<dynamic>) {
        final ayah = entry as List<dynamic>;
        final key = '${ayah[0]}:${ayah[1]}';
        final source = verses[key]!;
        final shown = displayedScripture(ayah[0] as int, ayah[1] as int, source);
        expect(shown, source, reason: key);
        for (var i = 0; i < source.length; i++) {
          expect(shown.codeUnitAt(i), source.codeUnitAt(i),
              reason: '$key character ${i + 1}');
        }
        sourceCorpus.write(source);
        shownCorpus.write(shown);
      }
    }
    for (final entry in marks.entries) {
      expect(shownCorpus.toString().split(entry.value).length,
          sourceCorpus.toString().split(entry.value).length,
          reason: entry.key);
    }
  });
}
