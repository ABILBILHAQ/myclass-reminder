import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/permission_banner.dart';
import '../widgets/schedule_detail_sheet.dart';

/// Daftar pengingat berikutnya (7 hari ke depan) beserta sakelar per jadwal.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final items = [
      for (final s in store.schedules)
        (
          schedule: s,
          at: nextReminderTime(now, s.dayOfWeek, s.startMinutes,
              s.reminderMinutes),
        ),
    ]..sort((a, b) => a.at.compareTo(b.at));

    final active = items
        .where((i) => store.notificationsEnabled && i.schedule.notificationEnabled)
        .toList();
    final nextActive = active.isEmpty ? null : active.first;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          const Text(
            'Pengingat',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            '${store.activeReminderCount} dari ${store.schedules.length} '
            'jadwal memiliki pengingat aktif',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          const PermissionBanner(),
          if (nextActive != null)
            _NextReminderHero(
              schedule: nextActive.schedule,
              at: nextActive.at,
              now: now,
            ),
          const SizedBox(height: 22),
          const Text(
            'Jadwal Pengingat',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Belum ada pengingat',
              message: 'Pengingat dibuat otomatis saat kamu menambah jadwal.',
            )
          else
            for (final item in items)
              _ReminderTile(
                schedule: item.schedule,
                at: item.at,
                now: now,
                globalEnabled: store.notificationsEnabled,
                onChanged: (v) => store.toggleNotification(item.schedule, v),
                onTap: () => showScheduleDetail(context, item.schedule),
              ),
        ],
      ),
    );
  }
}

class _NextReminderHero extends StatelessWidget {
  const _NextReminderHero({
    required this.schedule,
    required this.at,
    required this.now,
  });

  final Schedule schedule;
  final DateTime at;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.alarm_on_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifikasi berikutnya · ${formatDuration(at.difference(now))} lagi',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  schedule.courseName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${relativeDayLabel(now, at)}, pukul '
                  '${DateFormat.Hm().format(at)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({
    required this.schedule,
    required this.at,
    required this.now,
    required this.globalEnabled,
    required this.onChanged,
    required this.onTap,
  });

  final Schedule schedule;
  final DateTime at;
  final DateTime now;
  final bool globalEnabled;
  final ValueChanged<bool> onChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final on = globalEnabled && schedule.notificationEnabled;
    final color = AppColors.forCourse(schedule.courseName);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.softShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: on
                        ? color.withValues(alpha: 0.12)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        dayShortName(at.weekday),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: on ? color : AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        DateFormat.Hm().format(at),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: on ? color : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.courseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: on
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${schedule.reminderMinutes} menit sebelum kelas '
                        '${dayName(schedule.dayOfWeek)} ${schedule.startTime}',
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: schedule.notificationEnabled,
                  onChanged: globalEnabled ? onChanged : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
