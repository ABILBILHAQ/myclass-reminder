import 'package:flutter_test/flutter_test.dart';
import 'package:myclass_reminder/utils/time_utils.dart';

void main() {
  group('time_utils', () {
    test('parseHHmm dan formatMinutes konversi bolak-balik dengan benar', () {
      expect(parseHHmm('08:00'), equals(480));
      expect(parseHHmm('13:45'), equals(825));
      expect(formatMinutes(480), equals('08:00'));
      expect(formatMinutes(825), equals('13:45'));
      expect(() => parseHHmm('25:00'), throwsFormatException);
      expect(() => parseHHmm('0800'), throwsFormatException);
    });

    test('konvensi hari Senin = 1 sampai Minggu = 7', () {
      expect(dayName(1), equals('Senin'));
      expect(dayName(7), equals('Minggu'));
      expect(dayShortName(1), equals('Sen'));
      expect(dayShortName(5), equals('Jum'));
    });

    test('nextClassStart memilih hari ini bila belum lewat atau minggu depan bila sudah lewat', () {
      // Senin, 30 Nov 2026 pukul 09:00 (weekday = 1)
      final now = DateTime(2026, 11, 30, 9, 0);

      // Kelas Senin 10:00 -> hari yang sama
      final sameDay = nextClassStart(now, 1, 10 * 60);
      expect(sameDay, equals(DateTime(2026, 11, 30, 10, 0)));

      // Kelas Senin 08:00 (sudah lewat) -> Senin minggu depan (7 Des 2026)
      final nextWeek = nextClassStart(now, 1, 8 * 60);
      expect(nextWeek, equals(DateTime(2026, 12, 7, 8, 0)));

      // Kelas Rabu (3) 13:00 -> 2 Des 2026 13:00
      final wednesday = nextClassStart(now, 3, 13 * 60);
      expect(wednesday, equals(DateTime(2026, 12, 2, 13, 0)));
    });

    test('nextReminderTime mengurangi jam mulai dengan menit pengingat & berulang mingguan', () {
      final now = DateTime(2026, 11, 30, 7, 30); // Senin 07:30

      // Kelas Senin 08:00, pengingat 15 menit -> Senin 07:45
      final r1 = nextReminderTime(now, 1, 8 * 60, 15);
      expect(r1, equals(DateTime(2026, 11, 30, 7, 45)));

      // Jika sekarang Senin 07:50, pengingat 07:45 sudah lewat -> minggu depan
      final afterReminder = DateTime(2026, 11, 30, 7, 50);
      final r2 = nextReminderTime(afterReminder, 1, 8 * 60, 15);
      expect(r2, equals(DateTime(2026, 12, 7, 7, 45)));

      // Pengingat melewati tengah malam: Selasa 00:10 dengan pengingat 30 menit -> Senin 23:40
      final r3 = nextReminderTime(now, 2, 10, 30);
      expect(r3, equals(DateTime(2026, 11, 30, 23, 40)));
    });
  });
}
