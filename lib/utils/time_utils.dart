/// Utilitas waktu & hari untuk MyClass Reminder.
///
/// Konvensi hari mengikuti `DateTime.weekday`: Senin = 1 ... Minggu = 7.
library;

const List<String> kDayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> kDayShortNames = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

/// Pilihan waktu pengingat (menit sebelum kelas).
const List<int> kReminderOptions = [5, 10, 15, 30];

String dayName(int dayOfWeek) => kDayNames[dayOfWeek - 1];

String dayShortName(int dayOfWeek) => kDayShortNames[dayOfWeek - 1];

/// Mengubah teks `HH:mm` menjadi jumlah menit sejak tengah malam.
int parseHHmm(String value) {
  final parts = value.split(':');
  if (parts.length != 2) {
    throw FormatException('Format jam harus HH:mm', value);
  }
  final hour = int.parse(parts[0]);
  final minute = int.parse(parts[1]);
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
    throw FormatException('Jam tidak valid', value);
  }
  return hour * 60 + minute;
}

/// Mengubah menit sejak tengah malam menjadi teks `HH:mm`.
String formatMinutes(int minutes) {
  final h = (minutes ~/ 60).toString().padLeft(2, '0');
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Format durasi singkat, mis. `1 j 20 m`, `45 m`, `2 hr 3 j`.
String formatDuration(Duration duration) {
  var totalMinutes = duration.inMinutes;
  if (duration.inSeconds % 60 > 0) totalMinutes += 1; // bulatkan ke atas
  if (totalMinutes <= 0) return '0 m';
  final days = totalMinutes ~/ (60 * 24);
  final hours = (totalMinutes % (60 * 24)) ~/ 60;
  final minutes = totalMinutes % 60;
  if (days > 0) return hours > 0 ? '$days hr $hours j' : '$days hr';
  if (hours > 0) return minutes > 0 ? '$hours j $minutes m' : '$hours j';
  return '$minutes m';
}

/// Waktu mulai kelas berikutnya (setelah [now]) untuk hari & jam tertentu.
DateTime nextClassStart(DateTime now, int dayOfWeek, int startMinutes) {
  final diff = (dayOfWeek - now.weekday) % 7;
  var start = DateTime(
    now.year,
    now.month,
    now.day + diff,
    startMinutes ~/ 60,
    startMinutes % 60,
  );
  if (!start.isAfter(now)) {
    start = DateTime(
      start.year,
      start.month,
      start.day + 7,
      startMinutes ~/ 60,
      startMinutes % 60,
    );
  }
  return start;
}

/// Waktu notifikasi pengingat berikutnya.
///
/// Sistem menghitung tanggal terdekat dari hari yang dipilih, lalu mengurangi
/// jam mulai dengan waktu pengingat. Jika hasilnya sudah lewat, dipakai
/// minggu berikutnya. Pengurangan yang melewati tengah malam (mis. kelas
/// 00:10 dengan pengingat 15 menit) otomatis jatuh pada hari sebelumnya.
DateTime nextReminderTime(
  DateTime now,
  int dayOfWeek,
  int startMinutes,
  int reminderMinutes,
) {
  final h = startMinutes ~/ 60;
  final m = startMinutes % 60;
  final diff = (dayOfWeek - now.weekday) % 7;
  var start = DateTime(now.year, now.month, now.day + diff, h, m);
  var reminder = start.subtract(Duration(minutes: reminderMinutes));
  while (!reminder.isAfter(now)) {
    start = DateTime(start.year, start.month, start.day + 7, h, m);
    reminder = start.subtract(Duration(minutes: reminderMinutes));
  }
  return reminder;
}

String greetingFor(DateTime now) {
  final hour = now.hour;
  if (hour < 11) return 'Selamat pagi';
  if (hour < 15) return 'Selamat siang';
  if (hour < 18) return 'Selamat sore';
  return 'Selamat malam';
}

/// Label relatif untuk hari, mis. `Hari ini`, `Besok`, atau nama hari.
String relativeDayLabel(DateTime now, DateTime target) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(target.year, target.month, target.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Besok';
  return dayName(target.weekday);
}
