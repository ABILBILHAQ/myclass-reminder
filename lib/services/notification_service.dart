import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/schedule.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

/// Status izin yang relevan untuk pengingat.
class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsAllowed,
    required this.exactAlarmsAllowed,
  });

  final bool notificationsAllowed;
  final bool exactAlarmsAllowed;
}

/// Izin dan pengelolaan notifikasi lokal.
///
/// Setiap jadwal memiliki satu notifikasi berulang mingguan dengan
/// ID notifikasi = ID jadwal, sehingga edit/hapus jadwal cukup membatalkan
/// notifikasi dengan ID yang sama (tidak ada duplikasi).
class NotificationService {
  NotificationService();

  static final NotificationService instance = NotificationService();

  static const _channelId = 'class_reminder';
  static const _channelName = 'Pengingat Kelas';
  static const _channelDescription =
      'Notifikasi sebelum jadwal mata kuliah dimulai';

  /// ID untuk notifikasi uji. ID jadwal (AUTOINCREMENT) selalu >= 1.
  static const testNotificationId = 0;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('Gagal membaca zona waktu perangkat: $e');
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_notify'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.high,
      ),
    );
    _initialized = true;
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          color: AppColors.primary,
          ticker: 'Pengingat kelas',
        ),
        iOS: DarwinNotificationDetails(),
      );

  // ---------------------------------------------------------------------------
  // Izin
  // ---------------------------------------------------------------------------

  Future<NotificationPermissionStatus> permissionStatus() async {
    if (!_initialized) {
      return const NotificationPermissionStatus(
        notificationsAllowed: false,
        exactAlarmsAllowed: false,
      );
    }
    final android = _android;
    if (android == null) {
      return const NotificationPermissionStatus(
        notificationsAllowed: true,
        exactAlarmsAllowed: true,
      );
    }
    final enabled = await android.areNotificationsEnabled() ?? false;
    final exact = await android.canScheduleExactNotifications() ?? false;
    return NotificationPermissionStatus(
      notificationsAllowed: enabled,
      exactAlarmsAllowed: exact,
    );
  }

  /// Meminta izin menampilkan notifikasi (Android 13+ / iOS).
  Future<bool> requestNotificationPermission() async {
    if (!_initialized) return false;
    final android = _android;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  /// Membuka layar izin "Alarm & pengingat" (Android 12+).
  Future<bool> requestExactAlarmPermission() async {
    if (!_initialized) return false;
    return await _android?.requestExactAlarmsPermission() ?? true;
  }

  // ---------------------------------------------------------------------------
  // Penjadwalan
  // ---------------------------------------------------------------------------

  /// Menjadwalkan (atau menjadwalkan ulang) pengingat mingguan untuk [s].
  Future<void> scheduleFor(Schedule s) async {
    if (!_initialized || s.id == null) return;
    await cancel(s.id!);
    if (!s.notificationEnabled) return;

    final reminderAt = nextReminderTime(
      DateTime.now(),
      s.dayOfWeek,
      s.startMinutes,
      s.reminderMinutes,
    );
    final scheduledDate = tz.TZDateTime.from(reminderAt, tz.local);
    final exact = (await permissionStatus()).exactAlarmsAllowed;

    Future<void> schedule(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id: s.id!,
          title: '${s.courseName} dimulai ${s.reminderMinutes} menit lagi',
          body: '${dayName(s.dayOfWeek)}, ${s.timeRange}. '
              'Yuk siap-siap masuk kelas!',
          scheduledDate: scheduledDate,
          notificationDetails: _details,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: 'schedule:${s.id}',
        );

    try {
      await schedule(exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle);
    } on PlatformException catch (e) {
      // Contoh: izin alarm tepat waktu dicabut saat aplikasi berjalan.
      debugPrint('Penjadwalan exact gagal, memakai inexact: $e');
      await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }

  /// Sinkronisasi penuh: batalkan semua lalu jadwalkan ulang yang aktif.
  Future<void> rescheduleAll(
    List<Schedule> schedules, {
    required bool globalEnabled,
  }) async {
    if (!_initialized) return;
    await cancelAll();
    if (!globalEnabled) return;
    for (final s in schedules) {
      await scheduleFor(s);
    }
  }

  Future<int> pendingCount() async {
    if (!_initialized) return 0;
    final pending = await _plugin.pendingNotificationRequests();
    return pending.where((p) => p.id != testNotificationId).length;
  }

  Future<void> showTestNotification() async {
    if (!_initialized) return;
    await _plugin.show(
      id: testNotificationId,
      title: 'Notifikasi berhasil! 🎉',
      body: 'Pengingat MyClass Reminder akan tampil seperti ini.',
      notificationDetails: _details,
    );
  }
}
