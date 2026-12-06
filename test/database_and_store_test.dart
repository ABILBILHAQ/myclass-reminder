import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:myclass_reminder/database/database_helper.dart';
import 'package:myclass_reminder/models/schedule.dart';
import 'package:myclass_reminder/state/schedule_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SQLite DatabaseHelper & ScheduleStore', () {
    late Directory tempDir;
    late String dbPath;
    late DatabaseHelper db;
    late FakeNotificationService notifications;
    late FakeSettingsService settings;
    late ScheduleStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('myclass_test_');
      dbPath = p.join(tempDir.path, 'myclass_reminder_test.db');
      db = DatabaseHelper(databasePath: dbPath);
      notifications = FakeNotificationService();
      settings = FakeSettingsService();
      store = ScheduleStore(
        database: db,
        notifications: notifications,
        settings: settings,
      );
      await store.load();
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('menyimpan jadwal ke SQLite, mengurutkan per hari & jam, serta bertahan saat dibuka ulang', () async {
      await store.add(
        const Schedule(
          courseName: 'Basis Data',
          dayOfWeek: 3,
          startMinutes: 13 * 60,
          endMinutes: 15 * 60,
          reminderMinutes: 10,
        ),
      );
      await store.add(
        const Schedule(
          courseName: 'Pemrograman Web',
          dayOfWeek: 1,
          startMinutes: 10 * 60,
          endMinutes: 12 * 60,
          reminderMinutes: 15,
        ),
      );
      await store.add(
        const Schedule(
          courseName: 'Algoritma',
          dayOfWeek: 1,
          startMinutes: 8 * 60,
          endMinutes: 10 * 60,
          reminderMinutes: 30,
        ),
      );

      expect(
        store.schedules.map((s) => s.courseName).toList(),
        equals(['Algoritma', 'Pemrograman Web', 'Basis Data']),
      );
      expect(store.forDay(1).length, equals(2));
      expect(store.forDay(3).length, equals(1));
      expect(notifications.scheduled.length, equals(3));

      // Simulasikan aplikasi ditutup lalu dibuka kembali dengan file DB yang sama
      await db.close();
      final reopenedDb = DatabaseHelper(databasePath: dbPath);
      final reopenedNotifications = FakeNotificationService();
      final reopenedStore = ScheduleStore(
        database: reopenedDb,
        notifications: reopenedNotifications,
        settings: settings,
      );
      await reopenedStore.load();

      expect(reopenedStore.schedules.length, equals(3));
      expect(
        reopenedStore.schedules.first.courseName,
        equals('Algoritma'),
      );
      expect(reopenedNotifications.scheduled.length, equals(3));
      await reopenedDb.close();
    });

    test('edit jadwal memperbarui notifikasi tanpa duplikasi & hapus jadwal membatalkan notifikasi', () async {
      final saved = await store.add(
        const Schedule(
          courseName: 'Pemrograman Mobile',
          dayOfWeek: 2,
          startMinutes: 9 * 60,
          endMinutes: 11 * 60,
          reminderMinutes: 15,
        ),
      );

      expect(notifications.scheduled.keys.toList(), equals([saved.id]));
      expect(notifications.scheduled[saved.id]?.reminderMinutes, equals(15));

      // Edit jadwal berkali-kali -> tidak menduplikasi notifikasi
      final edited = saved.copyWith(
        courseName: 'Pemrograman Mobile Lanjut',
        reminderMinutes: 30,
      );
      await store.update(edited);

      expect(notifications.scheduled.length, equals(1));
      expect(
        notifications.scheduled[saved.id]?.courseName,
        equals('Pemrograman Mobile Lanjut'),
      );
      expect(notifications.scheduled[saved.id]?.reminderMinutes, equals(30));

      // Matikan notifikasi pada jadwal tersebut -> dibatalkan
      await store.toggleNotification(edited, false);
      expect(notifications.scheduled.containsKey(saved.id), isFalse);

      // Nyalakan kembali lalu hapus jadwal -> dibatalkan & terhapus dari SQLite
      await store.toggleNotification(
        edited.copyWith(notificationEnabled: false),
        true,
      );
      expect(notifications.scheduled.containsKey(saved.id), isTrue);

      await store.delete(edited);
      expect(store.schedules, isEmpty);
      expect(notifications.scheduled, isEmpty);
    });

    test('sakelar global notifikasi menonaktifkan & menjadwalkan ulang semua pengingat', () async {
      await store.add(
        const Schedule(
          courseName: 'Jaringan Komputer',
          dayOfWeek: 4,
          startMinutes: 8 * 60,
          endMinutes: 10 * 60,
        ),
      );
      expect(notifications.scheduled.length, equals(1));

      await store.setNotificationsEnabled(false);
      expect(store.activeReminderCount, equals(0));
      expect(notifications.scheduled, isEmpty);

      await store.setNotificationsEnabled(true);
      expect(store.activeReminderCount, equals(1));
      expect(notifications.scheduled.length, equals(1));
    });
  });
}
