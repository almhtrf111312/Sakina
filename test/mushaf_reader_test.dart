import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/settings/settings_repository.dart';
import 'package:sakina/features/mushaf/mushaf_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pdfChannel = MethodChannel('com.sakina.app/book_pdf');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pdfChannel, null);
  });

  testWidgets('text mushaf shows source ayahs and font controls', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: MushafScreen()),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();

    expect(find.text('سورة الفاتحة'), findsOneWidget);
    expect(
      find.textContaining('ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('إظهار الأدوات'), findsOneWidget);

    await tester.tap(find.text('إظهار الأدوات'));
    await tester.pump();
    expect(find.byTooltip('تكبير الخط'), findsOneWidget);
    expect(find.byTooltip('تصغير الخط'), findsOneWidget);
    expect(find.byTooltip('إخفاء الأدوات'), findsOneWidget);

    RichText ayahText() => tester.widget<RichText>(find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText().contains('ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ'),
        ));
    final beforeSize = ayahText().text.style?.fontSize;
    await tester.tap(find.byTooltip('تكبير الخط'));
    await tester.pump();
    expect(ayahText().text.style?.fontSize, greaterThan(beforeSize ?? 0));

    await tester.tap(find.byTooltip('إخفاء الأدوات'));
    await tester.pump();
    expect(find.text('إظهار الأدوات'), findsOneWidget);
  });
}
