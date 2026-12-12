import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/database_helper.dart';
import '../models/medicine_model.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const int _maxPendingNotifications = 60;
  static const int _horizonDays = 30;

  // =========================================================
  // INITIALIZATION
  // =========================================================

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(
      tz.getLocation(timezoneInfo.identifier),
    );

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        // Navigasi ke Detail Obat akan diintegrasikan berikutnya.
      },
    );

    _initialized = true;
  }

  // =========================================================
  // REQUEST PERMISSION
  // =========================================================

  Future<bool> requestPermission() async {
    await initialize();

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    if (iosPlugin != null) {
      return await iosPlugin.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      return await androidPlugin.requestNotificationsPermission() ?? false;
    }

    return false;
  }

  // =========================================================
  // SYNC ALL MEDICINE NOTIFICATIONS
  // =========================================================

  Future<int> syncAllMedicineNotifications() async {
    await initialize();

    // Hapus jadwal notifikasi lama sebelum membuat jadwal baru.
    await _plugin.cancelAll();

    final medicines = await DatabaseHelper.instance.getAllMedicines();

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final horizonEnd = today.add(
      const Duration(days: _horizonDays),
    );

    final jobs = <_NotificationJob>[];

    for (final medicine in medicines) {
      if (!medicine.reminderEnabled ||
          medicine.id == null ||
          medicine.schedules.isEmpty) {
        continue;
      }

      final startDay = _dateOnly(
        medicine.startDate ?? today,
      );

      final endDay = !medicine.ongoing && medicine.endDate != null
          ? _dateOnly(medicine.endDate!)
          : horizonEnd;

      final firstDay = startDay.isAfter(today) ? startDay : today;

      final lastDay = endDay.isBefore(horizonEnd) ? endDay : horizonEnd;

      if (firstDay.isAfter(lastDay)) continue;

      for (DateTime day = firstDay;
          !day.isAfter(lastDay);
          day = day.add(const Duration(days: 1))) {
        for (int index = 0; index < medicine.schedules.length; index++) {
          final schedule = medicine.schedules[index];

          final mode = index < medicine.reminderModes.length
              ? medicine.reminderModes[index]
              : 'Tepat waktu';

          final leadMinutes = _getLeadMinutes(mode);

          final scheduledDate = DateTime(
            day.year,
            day.month,
            day.day,
            schedule.hour,
            schedule.minute,
          );

          final reminderDate = scheduledDate.subtract(
            Duration(minutes: leadMinutes),
          );

          // Jangan mengirim pengingat sebelum tanggal mulai.
          if (reminderDate.isBefore(startDay)) continue;

          // Abaikan jadwal yang sudah lewat.
          if (!reminderDate.isAfter(now)) continue;

          jobs.add(
            _NotificationJob(
              medicine: medicine,
              scheduleIndex: index,
              scheduledDate: reminderDate,
            ),
          );
        }
      }
    }

    // Jadwalkan notifikasi yang paling dekat terlebih dahulu.
    jobs.sort(
      (a, b) => a.scheduledDate.compareTo(b.scheduledDate),
    );

    final selectedJobs = jobs.take(
      _maxPendingNotifications,
    );

    int scheduledCount = 0;

    for (final job in selectedJobs) {
      final medicine = job.medicine;

      await _plugin.zonedSchedule(
        id: _notificationId(
          medicine.id!,
          job.scheduleIndex,
          job.scheduledDate,
        ),
        title: 'Pengingat Minum Obat',
        body: '${medicine.name} · ${medicine.doseSummary}',
        scheduledDate: tz.TZDateTime.from(
          job.scheduledDate,
          tz.local,
        ),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_reminders',
            'Pengingat Minum Obat',
            channelDescription: 'Pengingat jadwal konsumsi obat',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'medicine:${medicine.id}',
      );

      scheduledCount++;
    }

    return scheduledCount;
  }

  // =========================================================
  // CANCEL AND REFRESH
  // =========================================================

  Future<void> cancelAllNotifications() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<int> refreshNotifications() async {
    return syncAllMedicineNotifications();
  }

  // =========================================================
  // HELPER
  // =========================================================

  DateTime _dateOnly(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    );
  }

  int _getLeadMinutes(String mode) {
    if (mode == 'Tepat waktu') return 0;

    final match = RegExp(
      r'^(\d+)\s+menit sebelumnya$',
    ).firstMatch(mode);

    return int.tryParse(match?.group(1) ?? '') ?? 0;
  }

  int _notificationId(
    int medicineId,
    int scheduleIndex,
    DateTime date,
  ) {
    final key = '$medicineId-$scheduleIndex-'
        '${date.year}-${date.month}-${date.day}';

    var hash = 0x811c9dc5;

    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    return hash == 0 ? 1 : hash;
  }
}

// =========================================================
// NOTIFICATION JOB
// =========================================================

class _NotificationJob {
  final MedicineModel medicine;
  final int scheduleIndex;
  final DateTime scheduledDate;

  const _NotificationJob({
    required this.medicine,
    required this.scheduleIndex,
    required this.scheduledDate,
  });
}
