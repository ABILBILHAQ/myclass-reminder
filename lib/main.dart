import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'state/schedule_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('id_ID');
  Intl.defaultLocale = 'id_ID';

  try {
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Inisialisasi notifikasi gagal: $e');
  }

  final store = ScheduleStore();
  runApp(MyClassReminderApp(store: store));
  await store.load();
}

class MyClassReminderApp extends StatelessWidget {
  const MyClassReminderApp({super.key, required this.store});

  final ScheduleStore store;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      child: MaterialApp(
        title: 'MyClass Reminder',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeShell(),
      ),
    );
  }
}
