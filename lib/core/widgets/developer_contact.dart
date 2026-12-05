import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const developerTelegram = 'https://t.me/ZAKARIAALMHTRF';
const mushafReviewTitle = 'المصحف في النسخة التجريبية قيد المراجعة';
const mushafReviewDetails =
    'إذا لاحظت خطأً في التشكيل أو الأحرف، يرجى التواصل مع المطور.';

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

class MushafReviewNotice extends StatelessWidget {
  const MushafReviewNotice({super.key, required this.onClose, this.onContact});

  final VoidCallback onClose;
  final VoidCallback? onContact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mushafReviewTitle, style: TextStyle(
                    color: colors.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  )),
                  Text(mushafReviewDetails,
                    style: TextStyle(color: colors.onSecondaryContainer, fontSize: 12)),
                  TextButton(
                    onPressed: onContact ?? () => openDeveloperChat(context),
                    child: const Text('t.me/ZAKARIAALMHTRF',
                      textDirection: TextDirection.ltr),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'إغلاق تنبيه المصحف',
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
