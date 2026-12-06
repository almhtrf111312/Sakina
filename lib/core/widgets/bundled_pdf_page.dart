import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BundledPdfPage extends StatefulWidget {
  const BundledPdfPage({super.key, required this.book, required this.page, this.onTap});

  final String book;
  final int page;
  final VoidCallback? onTap;

  @override
  State<BundledPdfPage> createState() => _BundledPdfPageState();
}

class _BundledPdfPageState extends State<BundledPdfPage> {
  static const _channel = MethodChannel('com.sakina.app/book_pdf');
  late Future<Uint8List?> _image = _render();

  Future<Uint8List?> _render() => _channel.invokeMethod<Uint8List>(
        'renderPage', {'book': widget.book, 'page': widget.page},
      );

  @override
  void didUpdateWidget(covariant BundledPdfPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.book != widget.book || oldWidget.page != widget.page) {
      _image = _render();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return Center(child: TextButton.icon(
              onPressed: () => setState(() => _image = _render()),
              icon: const Icon(Icons.refresh),
              label: const Text('تعذّر فتح الصفحة. إعادة المحاولة'),
            ));
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: InteractiveViewer(
            maxScale: 4,
            child: SizedBox.expand(
              child: Image.memory(bytes, fit: BoxFit.contain,
                  semanticLabel: 'صفحة ${widget.page}'),
            ),
            ),
          );
        },
      );
}
