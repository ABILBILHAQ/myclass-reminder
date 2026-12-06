import 'package:myclass_reminder/models/schedule.dart';
import 'package:myclass_reminder/services/notification_service.dart';
import 'package:myclass_reminder/services/settings_service.dart';

/// Implementasi in-memory `SettingsService` untuk pengujian unit & widget.
class FakeSettingsService implements SettingsService {
  FakeSettingsService({
    this.notificationsEnabled = true,
    this.defaultReminder = 15,
    this.permissionPromptShown = true,
  });

  bool notificationsEnabled;
  int defaultReminder;
  bool permissionPromptShown;

  @override
  Future<bool> getNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<void> setNotificationsEnabled(bool value) async {
    notificationsEnabled = value;
  }

  @override
  Future<int> getDefaultReminder() async => defaultReminder;

  @override
  Future<void> setDefaultReminder(int minutes) async {
    defaultReminder = minutes;
  }

  @override
  Future<bool> getPermissionPromptShown() async => permissionPromptShown;

  @override
  Future<void> setPermissionPromptShown() async {
    permissionPromptShown = true;
  }
}

/// Implementasi palsu `NotificationService` untuk memverifikasi penjadwalan,
/// pembaruan tanpa duplikasi, dan pembatalan notifikasi.
class FakeNotificationService extends NotificationService {
  FakeNotificationService({
    this.notificationsAllowed = true,
    this.exactAlarmsAllowed = true,
  });

  bool notificationsAllowed;
  bool exactAlarmsAllowed;
  bool permissionRequested = false;
  bool exactPermissionRequested = false;

  /// Map ID notifikasi -> jadwal aktif yang sedang terjadwal.
  final Map<int, Schedule> scheduled = {};

  @override
  Future<void> init() async {}

  @override
  Future<NotificationPermissionStatus> permissionStatus() async {
    return NotificationPermissionStatus(
      notificationsAllowed: notificationsAllowed,
      exactAlarmsAllowed: exactAlarmsAllowed,
    );
  }

  @override
  Future<bool> requestNotificationPermission() async {
    permissionRequested = true;
    notificationsAllowed = true;
    return true;
  }

  @override
  Future<bool> requestExactAlarmPermission() async {
    exactPermissionRequested = true;
    exactAlarmsAllowed = true;
    return true;
  }

  @override
  Future<void> scheduleFor(Schedule s) async {
    if (s.id == null) return;
    await cancel(s.id!);
    if (!s.notificationEnabled) return;
    scheduled[s.id!] = s;
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    scheduled.clear();
  }

  @override
  Future<void> rescheduleAll(
    List<Schedule> schedules, {
    required bool globalEnabled,
  }) async {
    await cancelAll();
    if (!globalEnabled) return;
    for (final s in schedules) {
      await scheduleFor(s);
    }
  }

  @override
  Future<int> pendingCount() async => scheduled.length;

  @override
  Future<void> showTestNotification() async {}
}
