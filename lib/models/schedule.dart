import '../utils/time_utils.dart';

/// Status sebuah kelas relatif terhadap waktu sekarang (untuk hari ini).
enum ClassStatus { upcoming, ongoing, finished }

/// Model data jadwal mata kuliah (tabel `schedules`).
class Schedule {
  const Schedule({
    this.id,
    required this.courseName,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    this.reminderMinutes = 15,
    this.notificationEnabled = true,
  });

  final int? id;
  final String courseName;

  /// Senin = 1 ... Minggu = 7.
  final int dayOfWeek;

  /// Jam mulai dalam menit sejak 00:00.
  final int startMinutes;

  /// Jam selesai dalam menit sejak 00:00.
  final int endMinutes;
  final int reminderMinutes;
  final bool notificationEnabled;

  String get startTime => formatMinutes(startMinutes);
  String get endTime => formatMinutes(endMinutes);
  String get timeRange => '$startTime – $endTime';
  Duration get duration => Duration(minutes: endMinutes - startMinutes);

  factory Schedule.fromMap(Map<String, Object?> map) {
    return Schedule(
      id: map['id'] as int?,
      courseName: map['course_name'] as String,
      dayOfWeek: map['day_of_week'] as int,
      startMinutes: parseHHmm(map['start_time'] as String),
      endMinutes: parseHHmm(map['end_time'] as String),
      reminderMinutes: (map['reminder_minutes'] as int?) ?? 15,
      notificationEnabled: ((map['notification_enabled'] as int?) ?? 1) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'course_name': courseName,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'reminder_minutes': reminderMinutes,
      'notification_enabled': notificationEnabled ? 1 : 0,
    };
  }

  Schedule copyWith({
    int? id,
    String? courseName,
    int? dayOfWeek,
    int? startMinutes,
    int? endMinutes,
    int? reminderMinutes,
    bool? notificationEnabled,
  }) {
    return Schedule(
      id: id ?? this.id,
      courseName: courseName ?? this.courseName,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
    );
  }

  /// Apakah jadwal ini beririsan waktu dengan [other] pada hari yang sama.
  bool overlaps(Schedule other) {
    if (dayOfWeek != other.dayOfWeek) return false;
    return startMinutes < other.endMinutes && other.startMinutes < endMinutes;
  }

  /// Status kelas untuk [now] (hanya bermakna jika hari ini = [dayOfWeek]).
  ClassStatus statusAt(DateTime now) {
    if (now.weekday != dayOfWeek) return ClassStatus.upcoming;
    final nowMinutes = now.hour * 60 + now.minute;
    if (nowMinutes >= endMinutes) return ClassStatus.finished;
    if (nowMinutes >= startMinutes) return ClassStatus.ongoing;
    return ClassStatus.upcoming;
  }

  /// Validasi input form. Mengembalikan pesan galat atau `null` bila valid.
  static String? validate({
    required String courseName,
    required int? startMinutes,
    required int? endMinutes,
  }) {
    if (courseName.trim().isEmpty) return 'Nama mata kuliah wajib diisi.';
    if (startMinutes == null) return 'Pilih jam mulai.';
    if (endMinutes == null) return 'Pilih jam selesai.';
    if (endMinutes <= startMinutes) {
      return 'Jam selesai harus lebih akhir daripada jam mulai.';
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Schedule &&
      other.id == id &&
      other.courseName == courseName &&
      other.dayOfWeek == dayOfWeek &&
      other.startMinutes == startMinutes &&
      other.endMinutes == endMinutes &&
      other.reminderMinutes == reminderMinutes &&
      other.notificationEnabled == notificationEnabled;

  @override
  int get hashCode => Object.hash(id, courseName, dayOfWeek, startMinutes,
      endMinutes, reminderMinutes, notificationEnabled);

  @override
  String toString() =>
      'Schedule($id, $courseName, ${dayName(dayOfWeek)} $timeRange)';
}

/// Informasi kelas berikutnya / yang sedang berlangsung untuk dashboard.
class NextClassInfo {
  const NextClassInfo({
    required this.schedule,
    required this.start,
    required this.end,
    required this.ongoing,
  });

  final Schedule schedule;
  final DateTime start;
  final DateTime end;
  final bool ongoing;

  /// Progres kelas yang sedang berlangsung (0..1).
  double progressAt(DateTime now) {
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 0;
    return (now.difference(start).inSeconds / total).clamp(0.0, 1.0);
  }

  static NextClassInfo? find(List<Schedule> schedules, DateTime now) {
    NextClassInfo? ongoing;
    NextClassInfo? upcoming;
    final today = DateTime(now.year, now.month, now.day);
    for (final s in schedules) {
      if (s.statusAt(now) == ClassStatus.ongoing) {
        final start = today.add(Duration(minutes: s.startMinutes));
        final end = today.add(Duration(minutes: s.endMinutes));
        if (ongoing == null || end.isBefore(ongoing.end)) {
          ongoing = NextClassInfo(
              schedule: s, start: start, end: end, ongoing: true);
        }
        continue;
      }
      final start = nextClassStart(now, s.dayOfWeek, s.startMinutes);
      if (upcoming == null || start.isBefore(upcoming.start)) {
        upcoming = NextClassInfo(
          schedule: s,
          start: start,
          end: start.add(s.duration),
          ongoing: false,
        );
      }
    }
    return ongoing ?? upcoming;
  }
}
