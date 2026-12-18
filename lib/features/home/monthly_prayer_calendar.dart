import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../data/location/location_service.dart';
import '../../data/prayer/prayer_repository.dart';
import '../../data/settings/settings_repository.dart';

const _prayers = {
  'Fajr': 'الفجر',
  'Dhuhr': 'الظهر',
  'Asr': 'العصر',
  'Maghrib': 'المغرب',
  'Isha': 'العشاء',
};

DateTime _step(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day + days);

HijriDate _hijri(DateTime date, int offset) =>
    AppDateUtils.toHijri(date, adjustmentDays: offset);

({int year, int month}) _month(DateTime date, int offset) {
  final hijri = _hijri(date, offset);
  return (year: hijri.year, month: hijri.month);
}

/// Civil date bounds of the Hijri month containing [date].
({DateTime start, DateTime end}) hijriMonthRange(DateTime date, int offset) {
  final month = _month(date, offset);
  var start = date;
  var end = _step(date, 1);
  while (_month(_step(start, -1), offset) == month) {
    start = _step(start, -1);
  }
  while (_month(end, offset) == month) {
    end = _step(end, 1);
  }
  return (start: start, end: end);
}

class MonthlyPrayerCalendar extends ConsumerStatefulWidget {
  const MonthlyPrayerCalendar({super.key});

  @override
  ConsumerState<MonthlyPrayerCalendar> createState() =>
      _MonthlyPrayerCalendarState();
}

class _MonthlyPrayerCalendarState extends ConsumerState<MonthlyPrayerCalendar> {
  final _today = DateTime.now();
  late var _selected = DateTime.utc(_today.year, _today.month, _today.day);

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final city = ref.watch(locationProvider).cityName;
    final repository = ref.watch(prayerRepositoryProvider);
    final range = hijriMonthRange(_selected, settings.hijriOffset);
    final month = _hijri(range.start, settings.hijriOffset);
    final days = repository.calculateRange(
      range.start,
      range.end.difference(range.start).inDays,
    );
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Keep calendar dates and prayer times in Western numerals regardless of
    // the app-wide numeral preference, as requested for this calendar view.
    String digits(String text) => text.replaceAllMapped(
          RegExp(r'[٠-٩۰-۹]'),
          (match) {
            final code = match[0]!.runes.first;
            return String.fromCharCode(code >= 0x06F0 ? code - 0x06F0 + 0x30 : code - 0x0660 + 0x30);
          },
        );

    // Use related hues derived from the active theme so each prayer column is
    // easy to track across a wide table, while remaining legible in both themes.
    final baseHue = HSLColor.fromColor(colors.primary);
    final columnColors = List<Color>.generate(6, (index) {
      final hue = (baseHue.hue + index * 43.0) % 360;
      return baseHue.withHue(hue).withSaturation(
        (baseHue.saturation * 0.68).clamp(0.28, 0.48).toDouble(),
      ).withLightness(theme.brightness == Brightness.dark ? 0.24 : 0.90).toColor();
    });

    Color headerColor(int index) => HSLColor.fromColor(columnColors[index])
        .withLightness(theme.brightness == Brightness.dark ? 0.34 : 0.82)
        .toColor();

    Widget cell(String text, {bool bold = false, bool ltr = false, Color? background}) =>
        Container(
          decoration: BoxDecoration(
            color: background,
            border: BorderDirectional(
              end: BorderSide(color: colors.outlineVariant.withOpacity(0.55), width: 0.8),
              bottom: BorderSide(color: colors.outlineVariant.withOpacity(0.28), width: 0.5),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
          child: Text(
            digits(text),
            textAlign: TextAlign.center,
            textDirection: ltr ? TextDirection.ltr : null,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'NotoSansArabic',
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('التقويم الشهري', style: TextStyle(fontFamily: 'NotoSansArabic')),
        ),
        body: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'الشهر السابق',
                  onPressed: () => setState(() => _selected = _step(range.start, -1)),
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        digits('${AppDateUtils.hijriMonthsAr[month.month - 1]} ${month.year} هـ'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFamily: 'NotoSansArabic',
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (city.isNotEmpty) Text(city, textAlign: TextAlign.center),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'الشهر التالي',
                  onPressed: () => setState(() => _selected = range.end),
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: constraints.maxWidth < 350 ? 350 : constraints.maxWidth,
                    child: Column(
                      children: [
                        Table(
                          children: [
                            TableRow(
                              decoration: BoxDecoration(color: colors.surfaceContainerHighest),
                              children: [
                                cell('اليوم', bold: true, background: headerColor(0)),
                                for (var i = 0; i < _prayers.values.length; i++)
                                  cell(_prayers.values.elementAt(i), bold: true,
                                      background: headerColor(i + 1)),
                              ],
                            ),
                          ],
                        ),
                        Expanded(
                          child: ListView.builder(
                            key: ValueKey((month.year, month.month)),
                            itemCount: days.length,
                            itemBuilder: (context, index) {
                              final day = days[index];
                              final date = day.date;
                              final isToday = DateUtils.isSameDay(date, _today);
                              final hijri = _hijri(DateTime.utc(date.year, date.month, date.day),
                                  settings.hijriOffset);
                              return Table(
                                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                                children: [
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: isToday
                                          ? colors.primary.withOpacity(0.15)
                                          : index.isEven ? colors.surfaceContainerLow : colors.surface,
                                    ),
                                    children: [
                                      cell('${hijri.day}\n${date.day}/${date.month}',
                                          bold: isToday, ltr: true, background: columnColors[0]),
                                      for (var i = 0; i < _prayers.keys.length; i++)
                                        cell(
                                          day.times[_prayers.keys.elementAt(i)] == null
                                              ? '—'
                                              : AppDateUtils.formatPrayerTime(
                                                  day.times[_prayers.keys.elementAt(i)]!.toLocal(),
                                                  is24Hour: settings.use24HourTime,
                                                ),
                                          ltr: true,
                                          background: columnColors[i + 1],
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
