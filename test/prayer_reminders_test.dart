import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/data/notifications/prayer_alarm_sync.dart';
import 'package:sakina/data/prayer/prayer_repository.dart';
import 'package:sakina/data/settings/settings_repository.dart';

void main() {
  test('reminders honor prayer selection, offset, sound, and off switches', () {
    final friday = DateTime(2026, 12, 4);
    final maghrib = DateTime(2026, 12, 4, 17);
    final days = [
      DayPrayerTimes(date: friday, times: {
        'Fajr': DateTime(2026, 12, 4, 6),
        'Maghrib': maghrib,
      }),
    ];
    const disabled = AppSettings(
      fridayReminder: false, iqamaReminder: false, fastingReminder: false,
    );
    expect(buildPrayerReminders(days, disabled, friday), isEmpty);
    final enabled = disabled.copyWith(
      preAdhanReminderMinutes: 10,
      preAdhanPrayers: ['Maghrib'],
      preAdhanTone: 'silent',
      fridayReminder: true,
    );
    final reminders = buildPrayerReminders(days, enabled, friday);
    expect(reminders.map((entry) => entry['name']), ['PreMaghrib', 'Friday']);
    expect(reminders.first['timestamp'],
        maghrib.subtract(const Duration(minutes: 10)).millisecondsSinceEpoch);
    expect(reminders.first['tone'], 'silent');
    expect(buildPrayerReminders(days, enabled, maghrib), isEmpty);
    expect(buildPrayerReminders(days,
        enabled.copyWith(preAdhanReminderMinutes: 0, fridayReminder: false),
        friday), isEmpty);
  });
}
