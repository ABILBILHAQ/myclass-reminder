import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:myclass_reminder/database/database_helper.dart';
import 'package:myclass_reminder/main.dart';
import 'package:myclass_reminder/models/schedule.dart';
import 'package:myclass_reminder/state/schedule_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID');
    Intl.defaultLocale = 'id_ID';
  });

  group('MyClassReminderApp UI', () {
    late Directory tempDir;
    late DatabaseHelper db;
    late ScheduleStore store;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('myclass_widget_');
      db = DatabaseHelper(
        databasePath: p.join(tempDir.path, 'widget_test.db'),
      );
      store = ScheduleStore(
        database: db,
        notifications: FakeNotificationService(),
        settings: FakeSettingsService(),
      );
      await store.load();
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets('menampilkan Dashboard, memvalidasi form tambah, dan berpindah ke tab Jadwal Mingguan', (tester) async {
      await tester.pumpWidget(MyClassReminderApp(store: store));
      await tester.pumpAndSettle();

      // Dashboard tampil
      expect(find.text('MyClass Reminder'), findsOneWidget);
      expect(find.text('Jadwal Hari Ini'), findsOneWidget);

      // Buka form Tambah Jadwal dari FAB
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Jadwal'), findsOneWidget);

      // Coba simpan tanpa mengisi nama mata kuliah -> muncul pesan validasi
      await tester.tap(find.text('Simpan Jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('Nama mata kuliah wajib diisi'), findsOneWidget);

      // Kembali ke beranda
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Tambahkan satu jadwal (real SQLite FFI jalan di luar FakeAsync)
      await tester.runAsync(
        () => store.add(
          const Schedule(
            courseName: 'Pemrograman Web',
            dayOfWeek: 1,
            startMinutes: 8 * 60,
            endMinutes: 10 * 60,
            reminderMinutes: 15,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('Jadwal Mingguan'), findsOneWidget);
      expect(find.text('Pemrograman Web'), findsWidgets);

      await tester.tap(find.text('Pengingat'));
      await tester.pumpAndSettle();
      expect(find.text('Jadwal Pengingat'), findsOneWidget);

      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();
      expect(find.text('Waktu pengingat default'), findsOneWidget);
    });
  });
}
