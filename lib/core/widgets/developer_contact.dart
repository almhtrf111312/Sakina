import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const developerTelegram = 'https://t.me/ZAKARIAALMHTRF';
Future<void> openDeveloperChat(
  BuildContext context, {
  int? mushafPage,
  String? surah,
}) async {
  final draft = mushafPage == null
      ? 'السلام عليكم، لدي ملاحظة بخصوص تطبيق المؤذّن.'
      : 'السلام عليكم، لدي ملاحظة على المصحف في تطبيق المؤذّن، صفحة $mushafPage.'
          '${surah == null ? '' : ' السورة: $surah.'}';
  if (mushafPage != null) {
    // Telegram may retain an existing conversation draft. Keep the report
    // available to paste even when the receiving client retains that draft.
    try {
      await Clipboard.setData(ClipboardData(text: draft));
    } on PlatformException {
      // The deep link is still usable if the clipboard is unavailable.
    }
  }
  try {
    await const MethodChannel('com.sakina.app/external_link')
        .invokeMethod<void>('openDeveloperChat', draft);
  } on PlatformException {
    if (context.mounted) _showLinkFallback(context);
  } on MissingPluginException {
    if (context.mounted) _showLinkFallback(context);
  }
}

void _showLinkFallback(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: const Text('تعذّر فتح تيليجرام.'),
    action: SnackBarAction(
      label: 'نسخ الرابط',
      onPressed: () => Clipboard.setData(
        const ClipboardData(text: developerTelegram),
      ),
    ),
  ));
}
