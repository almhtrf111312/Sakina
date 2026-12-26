import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Helps the user opt in to Sakina as Android's Home app. Android owns the
/// actual default-launcher choice and presents its own system confirmation UI.
class TvLauncherSettingsPage extends StatefulWidget {
  const TvLauncherSettingsPage({super.key});

  @override
  State<TvLauncherSettingsPage> createState() => _TvLauncherSettingsPageState();
}

class _TvLauncherSettingsPageState extends State<TvLauncherSettingsPage>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.sakina.app/tv_launcher');
  bool _isDefaultHome = false;
  bool _checking = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      setState(() => _checking = false);
      return;
    }
    try {
      final value = await _channel.invokeMethod<bool>('isDefaultHome') ?? false;
      if (mounted) setState(() { _isDefaultHome = value; _checking = false; });
    } on PlatformException {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openHomeSettings() async {
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<void>('openHomeSettings');
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('تعذر فتح إعدادات الشاشة الرئيسية على هذا الجهاز.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('وضع التلفاز واللانشر')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [theme.colorScheme.primary.withOpacity(.18),
                  theme.colorScheme.secondary.withOpacity(.10)],
                begin: Alignment.topRight, end: Alignment.bottomLeft,
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.tv_rounded, size: 44, color: theme.colorScheme.primary),
              const SizedBox(height: 14),
              const Text('اجعل سكينة الشاشة الرئيسية',
                style: TextStyle(fontFamily: 'sans-serif', fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('على أجهزة Android TV وGoogle TV المتوافقة، يمكنك اختيار سكينة كتطبيق الشاشة الرئيسية. سيعرض Android شاشة النظام لتأكيد الاختيار؛ لا يستطيع التطبيق تغييره من تلقاء نفسه.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.7)),
            ]),
          ),
          const SizedBox(height: 18),
          Card(child: ListTile(
            leading: Icon(_isDefaultHome ? Icons.check_circle : Icons.home_outlined,
              color: _isDefaultHome ? Colors.green : theme.colorScheme.primary),
            title: const Text('حالة الشاشة الرئيسية', style: TextStyle(fontFamily: 'sans-serif', fontWeight: FontWeight.bold)),
            subtitle: Text(_checking ? 'جارٍ التحقق…' : !isAndroid
                ? 'هذه الميزة متاحة على Android فقط.'
                : _isDefaultHome ? 'سكينة هي الشاشة الرئيسية الافتراضية.'
                    : 'لم يتم اختيار سكينة كشاشة رئيسية.'),
          )),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: isAndroid && !_busy ? _openHomeSettings : null,
            icon: _busy ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.settings_rounded),
            label: const Text('اختيار الشاشة الرئيسية من إعدادات Android'),
          ),
          const SizedBox(height: 16),
          const Text('للعودة إلى وضع الهاتف، اختر تطبيق الشاشة الرئيسية السابق من صفحة إعدادات Android نفسها. قد تختلف أسماء الخيارات وطريقة الوصول إليها بحسب الشركة المصنّعة.',
            style: TextStyle(fontFamily: 'sans-serif', height: 1.7)),
          const SizedBox(height: 12),
          const Text('ملاحظة: دعم اختيار اللانشر يختلف بين أجهزة التلفاز وTV Box وإصدارات Android. اختيار سكينة هنا يجعلها تطبيق Home، لكنه لا يضمن أن كل جهاز سيشغّلها تلقائيًا بعد الإقلاع.',
            style: TextStyle(fontFamily: 'sans-serif', fontSize: 12, height: 1.7)),
        ],
      ),
    );
  }
}
