import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

String _key(String text) => text
    .replaceAll(RegExp(r'[\u0610-\u061a\u0640\u064b-\u065f\u0670]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class HisnScreen extends StatefulWidget {
  const HisnScreen({super.key});

  @override
  State<HisnScreen> createState() => _HisnScreenState();
}

class _HisnScreenState extends State<HisnScreen> {
  late final _book = rootBundle.loadString('assets/books/hisn-al-muslim.json')
      .then((text) => (jsonDecode(text) as List).cast<Map<String, dynamic>>());
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حصن المسلم')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                onChanged: (text) => setState(() => _query = _key(text)),
                decoration: const InputDecoration(
                  hintText: 'ابحث عن ذكر أو حديث أو رقم صفحة',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const Text('سعيد بن علي بن وهف القحطاني • المصدر: IslamHouse'),
            Expanded(child: FutureBuilder(
              future: _book,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('تعذّر فتح نص الكتاب.'));
                }
                final book = snapshot.data;
                if (book == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final results = <(Map<String, dynamic>, int?)>[];
                for (final chapter in book) {
                  final title = chapter['title'] as String;
                  final paragraphs = (chapter['paragraphs'] as List)
                      .cast<Map<String, dynamic>>();
                  if (_query.isEmpty || _key(title).contains(_query) ||
                      '${chapter['page']}' == _query) {
                    results.add((chapter, null));
                  } else {
                    for (final (index, paragraph) in paragraphs.indexed) {
                      if (_key(paragraph['text'] as String).contains(_query)) {
                        results.add((chapter, index));
                      }
                    }
                  }
                }
                if (results.isEmpty) {
                  return const Center(child: Text('لا توجد نتائج مطابقة'));
                }
                return ListView.builder(
                  key: ValueKey(_query),
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final (chapter, match) = results[index];
                    final sourcePage = chapter['page'];
                    final paragraph = match == null ? null
                        : (chapter['paragraphs'] as List)[match]['text'] as String;
                    return ListTile(
                      title: Text(chapter['title'] as String),
                      subtitle: Text(
                        paragraph ?? 'يبدأ في صفحة $sourcePage من الطبعة',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) =>
                            _HisnChapter(chapter: chapter, match: match)),
                      ),
                    );
                  },
                );
              },
            )),
          ],
        ),
      );
}

class _HisnChapter extends StatefulWidget {
  const _HisnChapter({required this.chapter, required this.match});

  final Map<String, dynamic> chapter;
  final int? match;

  @override
  State<_HisnChapter> createState() => _HisnChapterState();
}

class _HisnChapterState extends State<_HisnChapter> {
  final _matchKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.match != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _matchKey.currentContext;
        if (target != null) Scrollable.ensureVisible(target, alignment: 0.1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.chapter['title'] as String;
    final paragraphs = (widget.chapter['paragraphs'] as List)
        .cast<Map<String, dynamic>>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('حصن المسلم')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: theme.textTheme.titleLarge),
          Text('بداية الباب في صفحة ${widget.chapter['page']} من الطبعة'),
          for (final (index, paragraph) in paragraphs.indexed)
            Padding(
              key: widget.match == index ? _matchKey : null,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(
                    paragraph['text'] as String,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.8),
                  ),
                  for (final note in (paragraph['notes'] as List).cast<String>())
                    SelectableText(note, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
        ]),
      ),
    );
  }
}
