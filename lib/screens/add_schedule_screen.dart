import 'package:flutter/material.dart';

import '../models/schedule.dart';
import '../state/schedule_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_utils.dart';
import '../widgets/schedule_detail_sheet.dart';

/// Route ke form tambah/edit jadwal.
Route<void> scheduleFormRoute({Schedule? schedule, int? initialDay}) {
  return MaterialPageRoute<void>(
    builder: (_) => AddScheduleScreen(
      schedule: schedule,
      initialDay: initialDay,
    ),
  );
}

Future<void> openScheduleForm(
  BuildContext context, {
  Schedule? schedule,
  int? initialDay,
}) {
  return Navigator.of(context).push(
    scheduleFormRoute(schedule: schedule, initialDay: initialDay),
  );
}

/// Form tambah / edit jadwal mata kuliah.
class AddScheduleScreen extends StatefulWidget {
  const AddScheduleScreen({super.key, this.schedule, this.initialDay});

  /// Jika diisi, form berada dalam mode edit.
  final Schedule? schedule;
  final int? initialDay;

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  late int _day;
  int? _start;
  int? _end;
  late int _reminder;
  late bool _notificationEnabled;
  bool _saving = false;
  bool _submitted = false;
  bool _initializedFromStore = false;

  bool get _isEdit => widget.schedule != null;

  @override
  void initState() {
    super.initState();
    final s = widget.schedule;
    _nameController = TextEditingController(text: s?.courseName ?? '');
    _nameController.addListener(() => setState(() {}));
    _day = s?.dayOfWeek ?? widget.initialDay ?? DateTime.now().weekday;
    _start = s?.startMinutes;
    _end = s?.endMinutes;
    _reminder = s?.reminderMinutes ?? 15;
    _notificationEnabled = s?.notificationEnabled ?? true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromStore && !_isEdit) {
      _reminder = AppScope.read(context).defaultReminder;
    }
    _initializedFromStore = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? get _timeError {
    if (!_submitted && (_start == null || _end == null)) return null;
    if (_start == null) return 'Pilih jam mulai.';
    if (_end == null) return 'Pilih jam selesai.';
    if (_end! <= _start!) {
      return 'Jam selesai harus lebih akhir daripada jam mulai.';
    }
    return null;
  }

  Schedule? get _draft {
    if (_start == null || _end == null) return null;
    return Schedule(
      id: widget.schedule?.id,
      courseName: _nameController.text.trim(),
      dayOfWeek: _day,
      startMinutes: _start!,
      endMinutes: _end!,
      reminderMinutes: _reminder,
      notificationEnabled: _notificationEnabled,
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final fallback = isStart
        ? 8 * 60
        : (_start != null ? (_start! + 100).clamp(0, 23 * 60 + 59) : 10 * 60);
    final initial = current ?? fallback;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
      helpText: isStart ? 'PILIH JAM MULAI' : 'PILIH JAM SELESAI',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      final minutes = picked.hour * 60 + picked.minute;
      if (isStart) {
        _start = minutes;
        // Bantu isi jam selesai otomatis (durasi default 100 menit / 2 SKS).
        if (_end == null || _end! <= minutes) {
          final suggested = minutes + 100;
          _end = suggested <= 23 * 60 + 59 ? suggested : null;
        }
      } else {
        _end = minutes;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final nameValid = _formKey.currentState?.validate() ?? false;
    final error = Schedule.validate(
      courseName: _nameController.text,
      startMinutes: _start,
      endMinutes: _end,
    );
    if (!nameValid || error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error ?? 'Periksa isian form.')));
      return;
    }

    final store = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final draft = _draft!;

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await store.update(draft);
      } else {
        await store.add(draft);
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEdit
                  ? 'Jadwal "${draft.courseName}" diperbarui'
                  : 'Jadwal "${draft.courseName}" ditambahkan',
            ),
          ),
        );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menyimpan jadwal: $e')),
      );
    }
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    final deleted = await confirmDeleteSchedule(context, widget.schedule!);
    if (deleted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final draft = _draft;
    final conflict = draft != null && _timeError == null
        ? store.findConflict(draft)
        : null;
    final previewName = _nameController.text.trim().isEmpty
        ? 'Nama mata kuliah'
        : _nameController.text.trim();
    final color = AppColors.forCourse(previewName);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Jadwal' : 'Tambah Jadwal'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Hapus jadwal',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _PreviewCard(
              name: previewName,
              color: color,
              day: _day,
              start: _start,
              end: _end,
            ),
            const SizedBox(height: 24),
            const _FieldLabel('Nama Mata Kuliah'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              maxLength: 60,
              decoration: const InputDecoration(
                hintText: 'Contoh: Pemrograman Web',
                prefixIcon: Icon(Icons.menu_book_rounded),
                counterText: '',
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama mata kuliah wajib diisi'
                  : null,
            ),
            const SizedBox(height: 22),
            const _FieldLabel('Hari'),
            _DaySelector(
              selected: _day,
              onChanged: (d) => setState(() => _day = d),
            ),
            const SizedBox(height: 22),
            const _FieldLabel('Waktu Kuliah'),
            Row(
              children: [
                Expanded(
                  child: _TimeTile(
                    label: 'Jam mulai',
                    value: _start,
                    icon: Icons.login_rounded,
                    hasError: _submitted && _start == null,
                    onTap: () => _pickTime(isStart: true),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(Icons.arrow_forward_rounded,
                      color: AppColors.textSecondary),
                ),
                Expanded(
                  child: _TimeTile(
                    label: 'Jam selesai',
                    value: _end,
                    icon: Icons.logout_rounded,
                    hasError: _timeError != null && _end != null ||
                        (_submitted && _end == null),
                    onTap: () => _pickTime(isStart: false),
                  ),
                ),
              ],
            ),
            if (_timeError != null)
              _InlineMessage(
                icon: Icons.error_outline_rounded,
                color: AppColors.danger,
                text: _timeError!,
              )
            else if (draft != null)
              _InlineMessage(
                icon: Icons.hourglass_bottom_rounded,
                color: AppColors.textSecondary,
                text: 'Durasi kelas ${formatDuration(draft.duration)}',
              ),
            if (conflict != null)
              _InlineMessage(
                icon: Icons.warning_amber_rounded,
                color: AppColors.warning,
                text: 'Bentrok dengan "${conflict.courseName}" '
                    '(${conflict.timeRange}). Jadwal tetap bisa disimpan.',
              ),
            const SizedBox(height: 22),
            const _FieldLabel('Ingatkan Saya'),
            Row(
              children: [
                for (final m in kReminderOptions) ...[
                  Expanded(
                    child: _ReminderOption(
                      minutes: m,
                      selected: _reminder == m,
                      onTap: () => setState(() => _reminder = m),
                    ),
                  ),
                  if (m != kReminderOptions.last) const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                secondary: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.notifications_active_rounded,
                      color: AppColors.primary),
                ),
                title: const Text(
                  'Aktifkan notifikasi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _notificationEnabled
                      ? 'Notifikasi $_reminder menit sebelum kelas'
                      : 'Tidak ada pengingat untuk jadwal ini',
                ),
                value: _notificationEnabled,
                onChanged: (v) => setState(() => _notificationEnabled = v),
              ),
            ),
            if (!store.notificationsEnabled)
              const _InlineMessage(
                icon: Icons.info_outline_rounded,
                color: AppColors.warning,
                text: 'Semua pengingat sedang dimatikan di Pengaturan.',
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Jadwal'),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.name,
    required this.color,
    required this.day,
    required this.start,
    required this.end,
  });

  final String name;
  final Color color;
  final int day;
  final int? start;
  final int? end;

  @override
  Widget build(BuildContext context) {
    final time = start == null
        ? '--:-- – --:--'
        : '${formatMinutes(start!)} – ${end == null ? '--:--' : formatMinutes(end!)}';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.school_rounded, color: color, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dayName(day)} · $time',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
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

class _DaySelector extends StatelessWidget {
  const _DaySelector({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var d = 1; d <= 7; d++) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: d == selected ? AppColors.headerGradient : null,
                  color: d == selected ? null : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: d == selected
                        ? Colors.transparent
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  dayShortName(d),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: d == selected
                        ? Colors.white
                        : (d >= 6 ? AppColors.danger : AppColors.textPrimary),
                  ),
                ),
              ),
            ),
          ),
          if (d < 7) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.hasError = false,
  });

  final String label;
  final int? value;
  final IconData icon;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasError ? AppColors.danger : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value == null ? '--:--' : formatMinutes(value!),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: value == null
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderOption extends StatelessWidget {
  const _ReminderOption({
    required this.minutes,
    required this.selected,
    required this.onTap,
  });

  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$minutes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            Text(
              'menit',
              style: TextStyle(
                fontSize: 11.5,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, color: color, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
