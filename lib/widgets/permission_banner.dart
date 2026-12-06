import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';

/// Banner peringatan bila izin notifikasi / alarm tepat waktu belum diberikan
/// atau pengingat dimatikan. Diperbarui otomatis saat aplikasi kembali aktif.
class PermissionBanner extends StatefulWidget {
  const PermissionBanner({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  State<PermissionBanner> createState() => _PermissionBannerState();
}

class _PermissionBannerState extends State<PermissionBanner>
    with WidgetsBindingObserver {
  NotificationPermissionStatus? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final status =
        await AppScope.read(context).notifications.permissionStatus();
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final status = _status;

    if (!store.notificationsEnabled) {
      return _Banner(
        color: AppColors.warning,
        icon: Icons.notifications_paused_rounded,
        title: 'Semua pengingat dimatikan',
        message: 'Aktifkan kembali agar notifikasi muncul sebelum kelas.',
        actionLabel: 'Aktifkan',
        onAction: () => store.setNotificationsEnabled(true),
      );
    }
    if (status == null) return const SizedBox.shrink();
    if (!status.notificationsAllowed) {
      return _Banner(
        color: AppColors.danger,
        icon: Icons.notifications_off_rounded,
        title: 'Izin notifikasi belum diberikan',
        message: 'Tanpa izin ini, pengingat kelas tidak akan tampil.',
        actionLabel: 'Izinkan',
        onAction: () async {
          await store.notifications.requestNotificationPermission();
          await _refresh();
          await store.resync();
        },
      );
    }
    if (!status.exactAlarmsAllowed) {
      return _Banner(
        color: AppColors.primary,
        icon: Icons.alarm_rounded,
        title: 'Aktifkan "Alarm & pengingat"',
        message: 'Agar notifikasi tepat waktu, izinkan alarm tepat waktu. '
            'Tanpa izin ini notifikasi bisa sedikit terlambat.',
        actionLabel: 'Buka',
        onAction: () async {
          await store.notifications.requestExactAlarmPermission();
          await _refresh();
          await store.resync();
        },
      );
    }
    return const SizedBox.shrink();
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.color,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: color,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
