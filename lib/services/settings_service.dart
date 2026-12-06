import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan pengaturan sederhana (key-value) di perangkat.
class SettingsService {
  SettingsService({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _kNotificationsEnabled = 'notifications_enabled';
  static const _kDefaultReminder = 'default_reminder_minutes';
  static const _kPermissionPromptShown = 'permission_prompt_shown';

  Future<bool> getNotificationsEnabled() async =>
      await _prefs.getBool(_kNotificationsEnabled) ?? true;

  Future<void> setNotificationsEnabled(bool value) =>
      _prefs.setBool(_kNotificationsEnabled, value);

  Future<int> getDefaultReminder() async =>
      await _prefs.getInt(_kDefaultReminder) ?? 15;

  Future<void> setDefaultReminder(int minutes) =>
      _prefs.setInt(_kDefaultReminder, minutes);

  Future<bool> getPermissionPromptShown() async =>
      await _prefs.getBool(_kPermissionPromptShown) ?? false;

  Future<void> setPermissionPromptShown() =>
      _prefs.setBool(_kPermissionPromptShown, true);
}
