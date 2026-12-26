import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Lets the user opt in to Al Muadhan as Android's Home app. The launcher alias
/// stays disabled until this switch is turned on, and Android still owns the
/// actual default-launcher confirmation.
class TvLauncherSettingsPage extends StatefulWidget {
  const TvLauncherSettingsPage({super.key});

  @override
  State<TvLauncherSettingsPage> createState() => _TvLauncherSettingsPageState();
}

class _TvLauncherSettingsPageState extends State<TvLauncherSettingsPage>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.sakina.app/tv_launcher');
  bool _enabled = false;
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
      final enabled = await _channel.invokeMethod<bool>('isLauncherEnabled') ?? false;
      final home = await _channel.invokeMethod<bool>('isDefaultHome') ?? false;
      if (mounted) {
        setState(() {
          _enabled = enabled;
          _isDefaultHome = home;
          _checking = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _setEnabled(bool enabled) async {
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<bool>('setLauncherEnabled', enabled);
      await _refresh();
      if (enabled && mounted) await _openHomeSettings();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تعذر تغيير وضع اللانشر على هذا الجهاز.'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openHomeSettings() async {
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<void>('openHomeSettings');
    } catch (_) {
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
              const Text('اجعل المؤذان الشاشة الرئيسية',
                style: TextStyle(fontFamily: 'sans-serif', fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('وضع اللانشر مطفي افتراضياً. بعد تفعيله من هنا فقط يظهر المؤذان ضمن تطبيقات الشاشة الرئيسية، ثم يعرض Android شاشة النظام لتأكيد الاختيار.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.7)),
            ]),
          ),
          const SizedBox(height: 18),
          Card(
            child: SwitchListTile(
              secondary: Icon(_enabled ? Icons.tv_rounded : Icons.tv_off_rounded,
                color: theme.colorScheme.primary),
              title: const Text('تفعيل وضع اللانشر',
                style: TextStyle(fontFamily: 'sans-serif', fontWeight: FontWeight.bold)),
              subtitle: Text(!isAndroid
                  ? 'هذه الميزة متاحة على Android فقط.'
                  : _enabled
                      ? 'المؤذان ظاهر الآن ضمن تطبيقات الشاشة الرئيسية.'
                      : 'المؤذان لا يطلب أن يكون اللانشر.'),
              value: _enabled,
              onChanged: isAndroid && !_busy && !_checking ? _setEnabled : null,
            ),
          ),
          const SizedBox(height: 12),
          Card(child: ListTile(
            leading: Icon(_isDefaultHome ? Icons.check_circle : Icons.home_outlined,
              color: _isDefaultHome ? Colors.green : theme.colorScheme.primary),
            title: const Text('حالة الشاشة الرئيسية', style: TextStyle(fontFamily: 'sans-serif', fontWeight: FontWeight.bold)),
            subtitle: Text(_checking ? 'جارٍ التحقق…' : !isAndroid
                ? 'هذه الميزة متاحة على Android فقط.'
                : !_enabled ? 'فعّل وضع اللانشر أولاً.'
                    : _isDefaultHome ? 'المؤذان هو الشاشة الرئيسية الافتراضية.'
                        : 'لم يتم اختيار المؤذان كشاشة رئيسية.'),
          )),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: isAndroid && _enabled && !_busy ? _openHomeSettings : null,
            icon: _busy ? const SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.settings_rounded),
            label: const Text('اختيار الشاشة الرئيسية من إعدادات Android'),
          ),
          const SizedBox(height: 16),
          const Text('لإيقاف وضع اللانشر، أطفئ المفتاح أعلاه. إذا كان المؤذان هو الشاشة الرئيسية، اختر تطبيق الشاشة السابق من إعدادات Android. قد تختلف أسماء الخيارات بحسب الشركة المصنّعة.',
            style: TextStyle(fontFamily: 'sans-serif', height: 1.7)),
          const SizedBox(height: 12),
          const Text('ملاحظة: دعم اختيار اللانشر يختلف بين أجهزة التلفاز وTV Box وإصدارات Android. تفعيل هذا الوضع لا يضمن أن كل جهاز سيشغّل المؤذان تلقائيًا بعد الإقلاع.',
            style: TextStyle(fontFamily: 'sans-serif', fontSize: 12, height: 1.7)),
        ],
      ),
    );
  }
}
