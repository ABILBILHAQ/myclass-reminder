import 'package:flutter/material.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_detail_sheet.dart';
import 'add_schedule_screen.dart';

/// Jadwal Senin–Minggu, dikelompokkan per hari dan diurutkan per jam.
class WeeklyScheduleScreen extends StatefulWidget {
  const WeeklyScheduleScreen({super.key});

  @override
  State<WeeklyScheduleScreen> createState() => _WeeklyScheduleScreenState();
}

class _WeeklyScheduleScreenState extends State<WeeklyScheduleScreen> {
  /// `0` = semua hari, `1..7` = hari tertentu.
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final todayWeekday = DateTime.now().weekday;
    final days = _filter == 0 ? [1, 2, 3, 4, 5, 6, 7] : [_filter];
    final totalHours = store.weeklyDuration;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Jadwal Mingguan',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${store.schedules.length} kelas · '
                          '${formatDuration(totalHours)} per minggu',
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.calendar_month_rounded,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 86,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                children: [
                  _DayPill(
                    label: 'Semua',
                    sub: '${store.schedules.length}',
                    selected: _filter == 0,
                    onTap: () => setState(() => _filter = 0),
                  ),
                  for (var d = 1; d <= 7; d++)
                    _DayPill(
                      label: dayShortName(d),
                      sub: '${store.forDay(d).length}',
                      selected: _filter == d,
                      isToday: d == todayWeekday,
                      onTap: () => setState(() => _filter = d),
                    ),
                ],
              ),
            ),
          ),
          if (store.schedules.isEmpty && !store.loading)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
              sliver: SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'Jadwal masih kosong',
                  message:
                      'Tambahkan mata kuliah beserta hari dan jamnya untuk '
                      'mulai menerima pengingat.',
                  actionLabel: 'Tambah Jadwal',
                  onAction: () => openScheduleForm(context),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
              sliver: SliverList.list(
                children: [
                  for (final d in days)
                    _DaySection(
                      day: d,
                      isToday: d == todayWeekday,
                      schedules: store.forDay(d),
                      showEmpty: _filter != 0,
                      globalNotificationsEnabled: store.notificationsEnabled,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.label,
    required this.sub,
    required this.selected,
    required this.onTap,
    this.isToday = false,
  });

  final String label;
  final String sub;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 62,
          decoration: BoxDecoration(
            gradient: selected ? AppColors.headerGradient : null,
            color: selected ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isToday ? AppColors.primary : AppColors.border),
            ),
            boxShadow: selected ? AppColors.softShadow : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.25)
                      : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  sub,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.isToday,
    required this.schedules,
    required this.showEmpty,
    required this.globalNotificationsEnabled,
  });

  final int day;
  final bool isToday;
  final List<Schedule> schedules;
  final bool showEmpty;
  final bool globalNotificationsEnabled;

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty && !showEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Text(
                  dayName(day),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Hari ini',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  '${schedules.length} kelas',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                IconButton(
                  tooltip: 'Tambah jadwal ${dayName(day)}',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => openScheduleForm(context, initialDay: day),
                  icon: const Icon(Icons.add_circle_outline_rounded,
                      color: AppColors.primary, size: 22),
                ),
              ],
            ),
          ),
          if (schedules.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Icon(Icons.free_breakfast_rounded,
                      color: AppColors.textSecondary, size: 30),
                  SizedBox(height: 8),
                  Text(
                    'Tidak ada kelas',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
          else
            for (final s in schedules)
              ScheduleCard(
                schedule: s,
                globalNotificationsEnabled: globalNotificationsEnabled,
                onTap: () => showScheduleDetail(context, s),
              ),
        ],
      ),
    );
  }
}
