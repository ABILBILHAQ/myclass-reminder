import 'dart:collection';

import 'package:flutter/widgets.dart';

import '../database/database_helper.dart';
import '../models/schedule.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

/// Sumber data tunggal aplikasi: jadwal + pengaturan notifikasi.
///
/// Setiap perubahan jadwal disimpan ke SQLite lalu notifikasi terkait
/// diperbarui atau dibatalkan.
class ScheduleStore extends ChangeNotifier {
  ScheduleStore({
    DatabaseHelper? database,
    NotificationService? notifications,
    SettingsService? settings,
  })  : _db = database ?? DatabaseHelper.instance,
        _notifications = notifications ?? NotificationService.instance,
        _settings = settings ?? SettingsService();

  final DatabaseHelper _db;
  final NotificationService _notifications;
  final SettingsService _settings;

  List<Schedule> _schedules = [];
  bool _loading = true;
  bool _notificationsEnabled = true;
  int _defaultReminder = 15;

  NotificationService get notifications => _notifications;
  SettingsService get settings => _settings;

  bool get loading => _loading;
  bool get notificationsEnabled => _notificationsEnabled;
  int get defaultReminder => _defaultReminder;
  UnmodifiableListView<Schedule> get schedules =>
      UnmodifiableListView(_schedules);

  List<Schedule> forDay(int dayOfWeek) =>
      _schedules.where((s) => s.dayOfWeek == dayOfWeek).toList();

  int get activeReminderCount => _notificationsEnabled
      ? _schedules.where((s) => s.notificationEnabled).length
      : 0;

  Duration get weeklyDuration => _schedules.fold(
        Duration.zero,
        (total, s) => total + s.duration,
      );

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _notificationsEnabled = await _settings.getNotificationsEnabled();
      _defaultReminder = await _settings.getDefaultReminder();
      _schedules = await _db.getAll();
    } finally {
      _loading = false;
      notifyListeners();
    }
    // Sinkronkan notifikasi (mis. setelah update aplikasi / ganti zona waktu).
    await _notifications.rescheduleAll(
      _schedules,
      globalEnabled: _notificationsEnabled,
    );
  }

  void _sort() {
    _schedules.sort((a, b) {
      final byDay = a.dayOfWeek.compareTo(b.dayOfWeek);
      if (byDay != 0) return byDay;
      final byStart = a.startMinutes.compareTo(b.startMinutes);
      if (byStart != 0) return byStart;
      return a.courseName.compareTo(b.courseName);
    });
  }

  Future<void> _syncNotification(Schedule s) async {
    if (_notificationsEnabled) {
      await _notifications.scheduleFor(s);
    } else if (s.id != null) {
      await _notifications.cancel(s.id!);
    }
  }

  /// Jadwal lain pada hari yang sama yang beririsan waktu dengan [s].
  Schedule? findConflict(Schedule s) {
    for (final other in _schedules) {
      if (other.id != null && other.id == s.id) continue;
      if (s.overlaps(other)) return other;
    }
    return null;
  }

  Future<Schedule> add(Schedule schedule) async {
    final id = await _db.insert(schedule);
    final saved = schedule.copyWith(id: id);
    _schedules.add(saved);
    _sort();
    notifyListeners();
    await _syncNotification(saved);
    return saved;
  }

  Future<void> update(Schedule schedule) async {
    assert(schedule.id != null, 'Jadwal yang diedit harus memiliki id');
    await _db.update(schedule);
    final index = _schedules.indexWhere((s) => s.id == schedule.id);
    if (index >= 0) _schedules[index] = schedule;
    _sort();
    notifyListeners();
    await _syncNotification(schedule);
  }

  Future<void> delete(Schedule schedule) async {
    final id = schedule.id;
    if (id == null) return;
    await _db.delete(id);
    _schedules.removeWhere((s) => s.id == id);
    notifyListeners();
    await _notifications.cancel(id);
  }

  Future<void> toggleNotification(Schedule schedule, bool enabled) =>
      update(schedule.copyWith(notificationEnabled: enabled));

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    await _settings.setNotificationsEnabled(enabled);
    await _notifications.rescheduleAll(_schedules, globalEnabled: enabled);
  }

  Future<void> setDefaultReminder(int minutes) async {
    _defaultReminder = minutes;
    notifyListeners();
    await _settings.setDefaultReminder(minutes);
  }

  /// Menerapkan waktu pengingat default ke semua jadwal.
  Future<void> applyReminderToAll(int minutes) async {
    final updated = <Schedule>[];
    for (final s in _schedules) {
      final next = s.copyWith(reminderMinutes: minutes);
      await _db.update(next);
      updated.add(next);
    }
    _schedules = updated;
    notifyListeners();
    await _notifications.rescheduleAll(
      _schedules,
      globalEnabled: _notificationsEnabled,
    );
  }

  /// Dipanggil setelah izin berubah agar mode exact/inexact diperbarui.
  Future<void> resync() => _notifications.rescheduleAll(
        _schedules,
        globalEnabled: _notificationsEnabled,
      );

  Future<void> deleteAll() async {
    await _db.deleteAll();
    _schedules = [];
    notifyListeners();
    await _notifications.cancelAll();
  }
}

/// Menyediakan [ScheduleStore] ke seluruh widget tree.
class AppScope extends InheritedNotifier<ScheduleStore> {
  const AppScope({
    super.key,
    required ScheduleStore store,
    required super.child,
  }) : super(notifier: store);

  /// Mengambil store dan mendengarkan perubahan (rebuild otomatis).
  static ScheduleStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di widget tree');
    return scope!.notifier!;
  }

  /// Mengambil store tanpa mendengarkan perubahan (untuk callback).
  static ScheduleStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di widget tree');
    return scope!.notifier!;
  }
}
