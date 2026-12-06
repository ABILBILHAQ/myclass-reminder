import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';

/// Pengaturan notifikasi, izin perangkat, dan data.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  NotificationPermissionStatus? _status;
  int? _pending;

  NotificationService get _notifications =>
      AppScope.read(context).notifications;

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
    final status = await _notifications.permissionStatus();
    final pending = await _notifications.pendingCount();
    if (!mounted) return;
    setState(() {
      _status = status;
      _pending = pending;
    });
  }

  Future<void> _afterPermissionChange() async {
    await AppScope.read(context).resync();
    await _refresh();
  }

  Future<void> _applyReminderToAll(int minutes) async {
    final store = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terapkan ke semua jadwal?'),
        content: Text(
          'Waktu pengingat semua jadwal akan diubah menjadi '
          '$minutes menit sebelum kelas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.applyReminderToAll(minutes);
    messenger.showSnackBar(
      SnackBar(content: Text('Semua pengingat diubah ke $minutes menit')),
    );
    await _refresh();
  }

  Future<void> _deleteAll() async {
    final store = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua jadwal?'),
        content: const Text(
          'Semua jadwal dan notifikasi terjadwal akan dihapus permanen dari '
          'perangkat ini. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.deleteAll();
    messenger.showSnackBar(
      const SnackBar(content: Text('Semua jadwal telah dihapus')),
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final status = _status;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          const Text(
            'Pengaturan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          const Text(
            'Atur pengingat dan izin notifikasi',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // ----------------------------------------------------------------
          const _GroupLabel('Notifikasi'),
          _Group(
            children: [
              SwitchListTile(
                secondary: const _TileIcon(
                  icon: Icons.notifications_active_rounded,
                  color: AppColors.primary,
                ),
                title: const Text('Aktifkan pengingat'),
                subtitle: Text(
                  store.notificationsEnabled
                      ? 'Notifikasi muncul sebelum kelas dimulai'
                      : 'Semua notifikasi dimatikan',
                ),
                value: store.notificationsEnabled,
                onChanged: (v) async {
                  await store.setNotificationsEnabled(v);
                  await _refresh();
                },
              ),
              const Divider(height: 1, indent: 72),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        _TileIcon(
                          icon: Icons.timer_outlined,
                          color: Color(0xFFF97316),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Waktu pengingat default',
                                style: TextStyle(fontSize: 16),
                              ),
                              Text(
                                'Dipakai saat menambah jadwal baru',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final m in kReminderOptions)
                          ChoiceChip(
                            label: Text('$m menit'),
                            selected: store.defaultReminder == m,
                            onSelected: (_) => store.setDefaultReminder(m),
                            selectedColor: AppColors.primarySoft,
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: store.defaultReminder == m
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                            side: BorderSide(
                              color: store.defaultReminder == m
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            showCheckmark: false,
                          ),
                      ],
                    ),
                    if (store.schedules.isNotEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              _applyReminderToAll(store.defaultReminder),
                          icon: const Icon(Icons.done_all_rounded, size: 18),
                          label: const Text('Terapkan ke semua jadwal'),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 72),
              ListTile(
                leading: const _TileIcon(
                  icon: Icons.send_rounded,
                  color: Color(0xFF14B8A6),
                ),
                title: const Text('Kirim notifikasi uji'),
                subtitle: const Text('Pastikan notifikasi tampil di perangkat'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  if (status != null && !status.notificationsAllowed) {
                    await _notifications.requestNotificationPermission();
                    await _refresh();
                  }
                  await _notifications.showTestNotification();
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Notifikasi uji dikirim')),
                  );
                },
              ),
              const Divider(height: 1, indent: 72),
              ListTile(
                leading: const _TileIcon(
                  icon: Icons.pending_actions_rounded,
                  color: Color(0xFF8B5CF6),
                ),
                title: const Text('Notifikasi terjadwal'),
                subtitle: const Text('Jumlah pengingat yang terdaftar di sistem'),
                trailing: Text(
                  _pending == null ? '-' : '$_pending',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                onTap: _refresh,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ----------------------------------------------------------------
          const _GroupLabel('Izin Perangkat'),
          _Group(
            children: [
              _PermissionTile(
                icon: Icons.notifications_rounded,
                title: 'Izin notifikasi',
                description: 'Wajib agar pengingat dapat tampil',
                granted: status?.notificationsAllowed,
                onRequest: () async {
                  await _notifications.requestNotificationPermission();
                  await _afterPermissionChange();
                },
              ),
              const Divider(height: 1, indent: 72),
              _PermissionTile(
                icon: Icons.alarm_rounded,
                title: 'Alarm & pengingat',
                description: 'Agar notifikasi muncul tepat waktu',
                granted: status?.exactAlarmsAllowed,
                onRequest: () async {
                  await _notifications.requestExactAlarmPermission();
                  await _afterPermissionChange();
                },
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(
              'Tips: matikan optimasi baterai untuk MyClass Reminder di '
              'pengaturan perangkat agar notifikasi tidak tertunda.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ----------------------------------------------------------------
          const _GroupLabel('Data'),
          _Group(
            children: [
              ListTile(
                leading: const _TileIcon(
                  icon: Icons.storage_rounded,
                  color: AppColors.primary,
                ),
                title: const Text('Penyimpanan lokal'),
                subtitle: Text(
                  '${store.schedules.length} jadwal tersimpan di SQLite '
                  'perangkat ini',
                ),
              ),
              const Divider(height: 1, indent: 72),
              ListTile(
                enabled: store.schedules.isNotEmpty,
                leading: const _TileIcon(
                  icon: Icons.delete_forever_rounded,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Hapus semua jadwal',
                  style: TextStyle(color: AppColors.danger),
                ),
                subtitle: const Text('Menghapus jadwal & notifikasi terkait'),
                onTap: _deleteAll,
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Center(
            child: Column(
              children: [
                Icon(Icons.school_rounded, color: AppColors.primary),
                SizedBox(height: 6),
                Text(
                  'MyClass Reminder v1.0.0',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'Tanpa login · Tanpa server · Data tetap di perangkatmu',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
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

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(children: children),
      ),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onRequest,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool? granted;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final isGranted = granted ?? false;
    final color = granted == null
        ? AppColors.textSecondary
        : (isGranted ? AppColors.success : AppColors.danger);
    return ListTile(
      leading: _TileIcon(icon: icon, color: color),
      title: Text(title),
      subtitle: Text(description),
      onTap: isGranted ? null : onRequest,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          granted == null
              ? 'Memeriksa…'
              : (isGranted ? 'Diizinkan' : 'Izinkan'),
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
