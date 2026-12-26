import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings/settings_repository.dart';
import 'package:sakina/features/settings/pages/tv_launcher_settings_page.dart';
import 'package:sakina/features/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const launcherChannel = MethodChannel('com.sakina.app/tv_launcher');
  const appInfoChannel = MethodChannel('com.sakina.app/app_info');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcherChannel, (call) async {
      switch (call.method) {
        case 'isLauncherEnabled':
        case 'isDefaultHome':
          return false;
        case 'setLauncherEnabled':
          return call.arguments == true;
        default:
          return null;
      }
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appInfoChannel, (call) async => '1.2.35');
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(launcherChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(appInfoChannel, null);
  });

  testWidgets('settings are grouped and launcher stays off until enabled',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: SettingsScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('الصلاة والمواقيت'), findsOneWidget);
    expect(find.text('التنبيهات والصامت'), findsOneWidget);
    expect(find.text('المظهر والشاشة'), findsOneWidget);
    expect(find.text('الأذكار والقبلة'), findsOneWidget);
    expect(find.text('الجهاز'), findsOneWidget);
    expect(find.text('يظهر فقط بعد تفعيله من هنا'), findsOneWidget);
    expect(find.text('عن التطبيق'), findsOneWidget);
    expect(find.text('التواصل مع المطور'), findsOneWidget);

    await tester.tap(find.text('وضع التلفاز واللانشر'));
    await tester.pumpAndSettle();
    expect(find.byType(TvLauncherSettingsPage), findsOneWidget);
    expect(find.text('تفعيل وضع اللانشر'), findsOneWidget);
    expect(find.text('المؤذان لا يطلب أن يكون اللانشر.'), findsOneWidget);

    final toggle = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(toggle.value, isFalse);
  });
}
