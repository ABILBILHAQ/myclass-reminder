import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/empty_state.dart';
import '../widgets/next_class_card.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_detail_sheet.dart';
import 'add_schedule_screen.dart';

/// Beranda: tanggal hari ini, kelas berikutnya, ringkasan, jadwal hari ini.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenWeekly,
    required this.onOpenReminders,
  });

  final VoidCallback onOpenWeekly;
  final VoidCallback onOpenReminders;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    // Perbarui hitung mundur & status kelas secara berkala.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final today = store.forDay(_now.weekday);
    final next = NextClassInfo.find(store.schedules, _now);
    final topPadding = MediaQuery.paddingOf(context).top;
    final remainingToday =
        today.where((s) => s.statusAt(_now) != ClassStatus.finished).length;

    return RefreshIndicator(
      onRefresh: () async => setState(() => _now = DateTime.now()),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              Container(
                height: topPadding + 236,
                decoration: const BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(36),
                  ),
                ),
                child: const _HeaderDecoration(),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(
                      now: _now,
                      activeReminders: store.activeReminderCount,
                      onBellTap: widget.onOpenReminders,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_now),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      today.isEmpty
                          ? 'Hari ini bebas kuliah 🎉'
                          : remainingToday == 0
                              ? 'Semua kelas hari ini selesai 👏'
                              : 'Ada $remainingToday kelas menantimu hari ini',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (store.loading)
                      const _LoadingCard()
                    else
                      NextClassCard(
                        info: next,
                        now: _now,
                        globalNotificationsEnabled: store.notificationsEnabled,
                        onTap: next == null
                            ? null
                            : () => showScheduleDetail(context, next.schedule),
                        onAdd: () => openScheduleForm(context),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.today_rounded,
                        color: AppColors.primary,
                        value: '${today.length}',
                        label: 'Kelas hari ini',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.date_range_rounded,
                        color: const Color(0xFF14B8A6),
                        value: '${store.schedules.length}',
                        label: 'Per minggu',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.notifications_active_rounded,
                        color: const Color(0xFFF97316),
                        value: '${store.activeReminderCount}',
                        label: 'Pengingat',
                        onTap: widget.onOpenReminders,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                SectionHeader(
                  title: 'Jadwal Hari Ini',
                  subtitle: dayName(_now.weekday),
                  actionLabel: 'Lihat semua',
                  onAction: widget.onOpenWeekly,
                ),
                if (!store.loading && today.isEmpty)
                  EmptyState(
                    icon: Icons.beach_access_rounded,
                    title: 'Tidak ada kelas hari ini',
                    message: store.schedules.isEmpty
                        ? 'Mulai dengan menambahkan jadwal mata kuliahmu.'
                        : 'Nikmati waktu luangmu atau cek jadwal minggu ini.',
                    actionLabel: 'Tambah Jadwal',
                    onAction: () =>
                        openScheduleForm(context, initialDay: _now.weekday),
                  )
                else
                  for (final s in today)
                    ScheduleCard(
                      schedule: s,
                      status: s.statusAt(_now),
                      globalNotificationsEnabled: store.notificationsEnabled,
                      onTap: () => showScheduleDetail(context, s),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.activeReminders,
    required this.onBellTap,
  });

  final DateTime now;
  final int activeReminders;
  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          ),
          child: const Icon(Icons.school_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${greetingFor(now)} 👋',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13,
                ),
              ),
              const Text(
                'MyClass Reminder',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: Colors.white.withValues(alpha: 0.2),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onBellTap,
            child: SizedBox(
              width: 46,
              height: 46,
              child: Badge(
                isLabelVisible: activeReminders > 0,
                label: Text('$activeReminders'),
                backgroundColor: const Color(0xFFFF6B6B),
                offset: const Offset(4, -4),
                alignment: AlignmentDirectional.topEnd,
                child: const Center(
                  child: Icon(Icons.notifications_none_rounded,
                      color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lingkaran dekoratif transparan di header (gaya Dribbble).
class _HeaderDecoration extends StatelessWidget {
  const _HeaderDecoration();

  @override
  Widget build(BuildContext context) {
    Widget bubble(double size, double alpha) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: alpha),
          ),
        );
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: Stack(
        children: [
          Positioned(right: -60, top: -40, child: bubble(200, 0.08)),
          Positioned(right: 40, top: 70, child: bubble(70, 0.07)),
          Positioned(left: -40, bottom: -50, child: bubble(140, 0.06)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.softShadow,
      ),
      child: const CircularProgressIndicator(),
    );
  }
}
