import 'package:flutter/material.dart';

import '../../core/widgets/bundled_pdf_page.dart';

class HisnScreen extends StatefulWidget {
  const HisnScreen({super.key});

  @override
  State<HisnScreen> createState() => _HisnScreenState();
}

class _HisnScreenState extends State<HisnScreen> {
  static const _pageCount = 159;
  final _pages = PageController();
  int _page = 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حصن المسلم')),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text('سعيد بن علي بن وهف القحطاني • المصدر: IslamHouse'),
            ),
            Expanded(child: PageView.builder(
              controller: _pages,
              itemCount: _pageCount,
              onPageChanged: (index) => setState(() => _page = index + 1),
              itemBuilder: (_, index) => BundledPdfPage(book: 'hisn', page: index + 1),
            )),
            SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _page > 1 ? () => _pages.jumpToPage(_page - 2) : null,
                    child: const Text('السابقة'),
                  ),
                  Text('صفحة $_page من $_pageCount'),
                  TextButton(
                    onPressed: _page < _pageCount ? () => _pages.jumpToPage(_page) : null,
                    child: const Text('التالية'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
