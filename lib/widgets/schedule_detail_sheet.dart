import 'package:flutter/material.dart';

import '../models/schedule.dart';
import '../screens/add_schedule_screen.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

/// Menampilkan bottom sheet detail jadwal dengan aksi edit & hapus.
Future<void> showScheduleDetail(BuildContext context, Schedule schedule) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ScheduleDetailSheet(scheduleId: schedule.id!),
  );
}

/// Dialog konfirmasi hapus. Mengembalikan `true` jika jadwal dihapus.
Future<bool> confirmDeleteSchedule(
  BuildContext context,
  Schedule schedule,
) async {
  final store = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.danger, size: 28),
      ),
      title: const Text('Hapus jadwal?'),
      content: Text(
        '"${schedule.courseName}" (${dayName(schedule.dayOfWeek)}, '
        '${schedule.timeRange}) akan dihapus beserta pengingatnya.',
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            minimumSize: const Size(120, 44),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await store.delete(schedule);
  messenger.showSnackBar(
    SnackBar(content: Text('Jadwal "${schedule.courseName}" dihapus')),
  );
  return true;
}

class _ScheduleDetailSheet extends StatelessWidget {
  const _ScheduleDetailSheet({required this.scheduleId});

  final int scheduleId;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final matches = store.schedules.where((s) => s.id == scheduleId);
    if (matches.isEmpty) return const SizedBox(height: 120);
    final s = matches.first;
    final color = AppColors.forCourse(s.courseName);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(Icons.menu_book_rounded, color: color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.courseName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Setiap ${dayName(s.dayOfWeek)}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Hari',
                    value: dayName(s.dayOfWeek),
                  ),
                  _DetailRow(
                    icon: Icons.schedule_rounded,
                    label: 'Jam',
                    value: s.timeRange,
                  ),
                  _DetailRow(
                    icon: Icons.hourglass_bottom_rounded,
                    label: 'Durasi',
                    value: formatDuration(s.duration),
                  ),
                  _DetailRow(
                    icon: Icons.alarm_rounded,
                    label: 'Pengingat',
                    value: '${s.reminderMinutes} menit sebelum',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Notifikasi pengingat',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                store.notificationsEnabled
                    ? (s.notificationEnabled ? 'Aktif' : 'Nonaktif')
                    : 'Semua pengingat dimatikan di Pengaturan',
              ),
              value: s.notificationEnabled,
              onChanged: (v) => store.toggleNotification(s, v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      final deleted = await confirmDeleteSchedule(context, s);
                      if (deleted) navigator.pop();
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.push(scheduleFormRoute(schedule: s));
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
