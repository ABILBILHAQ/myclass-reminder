import 'package:flutter_test/flutter_test.dart';
import 'package:myclass_reminder/models/schedule.dart';

void main() {
  group('Schedule model & validasi', () {
    test('toMap dan fromMap sesuai skema SQLite schedules', () {
      const s = Schedule(
        id: 1,
        courseName: 'Pemrograman Web',
        dayOfWeek: 1,
        startMinutes: 8 * 60,
        endMinutes: 10 * 60,
        reminderMinutes: 15,
        notificationEnabled: true,
      );
      final map = s.toMap();
      expect(
        map,
        equals({
          'id': 1,
          'course_name': 'Pemrograman Web',
          'day_of_week': 1,
          'start_time': '08:00',
          'end_time': '10:00',
          'reminder_minutes': 15,
          'notification_enabled': 1,
        }),
      );
      expect(Schedule.fromMap(map), equals(s));
    });

    test('validasi menolak nama mata kuliah kosong dan jam selesai <= jam mulai', () {
      expect(
        Schedule.validate(courseName: '   ', startMinutes: 480, endMinutes: 600),
        equals('Nama mata kuliah wajib diisi.'),
      );
      expect(
        Schedule.validate(
          courseName: 'Basis Data',
          startMinutes: 600,
          endMinutes: 600,
        ),
        equals('Jam selesai harus lebih akhir daripada jam mulai.'),
      );
      expect(
        Schedule.validate(
          courseName: 'Basis Data',
          startMinutes: 600,
          endMinutes: 540,
        ),
        equals('Jam selesai harus lebih akhir daripada jam mulai.'),
      );
      expect(
        Schedule.validate(
          courseName: 'Basis Data',
          startMinutes: 480,
          endMinutes: 600,
        ),
        isNull,
      );
    });

    test('deteksi jadwal beririsan (overlaps) pada hari yang sama', () {
      const a = Schedule(
        id: 1,
        courseName: 'Pemrograman Web',
        dayOfWeek: 1,
        startMinutes: 480, // 08:00
        endMinutes: 600, // 10:00
      );
      const overlapping = Schedule(
        id: 2,
        courseName: 'Jaringan Komputer',
        dayOfWeek: 1,
        startMinutes: 570, // 09:30
        endMinutes: 660, // 11:00
      );
      const adjacent = Schedule(
        id: 3,
        courseName: 'Algoritma',
        dayOfWeek: 1,
        startMinutes: 600, // 10:00 tepat setelah 10:00
        endMinutes: 720,
      );
      const otherDay = Schedule(
        id: 4,
        courseName: 'Sistem Operasi',
        dayOfWeek: 2,
        startMinutes: 480,
        endMinutes: 600,
      );

      expect(a.overlaps(overlapping), isTrue);
      expect(a.overlaps(adjacent), isFalse);
      expect(a.overlaps(otherDay), isFalse);
    });

    test('NextClassInfo memprioritaskan kelas berlangsung lalu kelas terdekat berikutnya', () {
      const mondayMorning = Schedule(
        id: 1,
        courseName: 'Pemrograman Web',
        dayOfWeek: 1,
        startMinutes: 8 * 60,
        endMinutes: 10 * 60,
      );
      const mondayNoon = Schedule(
        id: 2,
        courseName: 'Basis Data',
        dayOfWeek: 1,
        startMinutes: 13 * 60,
        endMinutes: 15 * 60,
      );

      // Senin 09:00 -> Pemrograman Web sedang berlangsung
      final duringFirst = NextClassInfo.find(
        [mondayMorning, mondayNoon],
        DateTime(2026, 11, 30, 9, 0),
      );
      expect(duringFirst, isNotNull);
      expect(duringFirst!.ongoing, isTrue);
      expect(duringFirst.schedule.courseName, equals('Pemrograman Web'));

      // Senin 10:30 -> berikutnya Basis Data pukul 13:00
      final between = NextClassInfo.find(
        [mondayMorning, mondayNoon],
        DateTime(2026, 11, 30, 10, 30),
      );
      expect(between, isNotNull);
      expect(between!.ongoing, isFalse);
      expect(between.schedule.courseName, equals('Basis Data'));
    });
  });
}
