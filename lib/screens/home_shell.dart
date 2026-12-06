import 'package:flutter/material.dart';

import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import 'add_schedule_screen.dart';
import 'dashboard_screen.dart';
import 'reminders_screen.dart';
import 'settings_screen.dart';
import 'weekly_schedule_screen.dart';

/// Kerangka utama dengan bottom navigation + tombol tambah di tengah.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskPermission());
  }

  void _go(int index) => setState(() => _index = index);

  /// Pada pembukaan pertama, jelaskan lalu minta izin notifikasi.
  Future<void> _maybeAskPermission() async {
    final store = AppScope.read(context);
    final notifications = store.notifications;
    if (await store.settings.getPermissionPromptShown()) return;
    final status = await notifications.permissionStatus();
    await store.settings.setPermissionPromptShown();
    if (status.notificationsAllowed && status.exactAlarmsAllowed) return;
    if (!mounted) return;

    final allow = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      builder: (context) => const _PermissionIntroSheet(),
    );
    if (allow != true) return;

    if (!status.notificationsAllowed) {
      await notifications.requestNotificationPermission();
    }
    final updated = await notifications.permissionStatus();
    if (!updated.exactAlarmsAllowed) {
      await notifications.requestExactAlarmPermission();
    }
    await store.resync();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onOpenWeekly: () => _go(1),
        onOpenReminders: () => _go(2),
      ),
      const WeeklyScheduleScreen(),
      const RemindersScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.headerGradient,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton(
          tooltip: 'Tambah jadwal',
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => openScheduleForm(context),
          child: const Icon(Icons.add_rounded, size: 32),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: AppColors.surface,
        elevation: 12,
        shadowColor: Colors.black26,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Beranda',
              selected: _index == 0,
              onTap: () => _go(0),
            ),
            _NavItem(
              icon: Icons.calendar_month_outlined,
              activeIcon: Icons.calendar_month_rounded,
              label: 'Jadwal',
              selected: _index == 1,
              onTap: () => _go(1),
            ),
            const SizedBox(width: 72),
            _NavItem(
              icon: Icons.notifications_none_rounded,
              activeIcon: Icons.notifications_rounded,
              label: 'Pengingat',
              selected: _index == 2,
              onTap: () => _go(2),
            ),
            _NavItem(
              icon: Icons.settings_outlined,
              activeIcon: Icons.settings_rounded,
              label: 'Pengaturan',
              selected: _index == 3,
              onTap: () => _go(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppColors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(selected ? activeIcon : icon, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionIntroSheet extends StatelessWidget {
  const _PermissionIntroSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                gradient: AppColors.headerGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_active_rounded,
                  color: Colors.white, size: 42),
            ),
            const SizedBox(height: 20),
            const Text(
              'Jangan sampai telat kelas!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'MyClass Reminder memerlukan izin notifikasi dan alarm agar dapat '
              'mengingatkanmu sebelum kelas dimulai. Semua data tetap '
              'tersimpan di perangkatmu.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Izinkan Notifikasi'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Nanti saja'),
            ),
          ],
        ),
      ),
    );
  }
}
