import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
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

  Future<void>? _initialization;
  Future<void> _queue = Future<void>.value();

  static const int _maxPendingNotifications = 60;
  static const int _horizonDays = 30;
  static const int _testId = 0;
  static const int _instantTestId = 2147483647;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static const NotificationDetails _details = NotificationDetails(
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
      presentBadge: false,
    ),
    android: AndroidNotificationDetails(
      'medicine_reminders',
      'Pengingat Minum Obat',
      channelDescription: 'Pengingat jadwal konsumsi obat',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<T> _serialized<T>(
    Future<T> Function() action,
  ) {
    final result = _queue.then((_) => action());

    _queue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );

    return result;
  }

  static const MethodChannel _alarmChannel =
      MethodChannel('reminder_obat/alarm');

  String? _testAlarmId;

  bool get alarmSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

// =====================================================
// ALARMKIT
// =====================================================

  Future<bool> requestAlarmPermission() async {
    if (!alarmSupported) return false;

    final granted = await _alarmChannel.invokeMethod<bool>(
      'requestPermission',
    );

    debugPrint('[AlarmKit] Permission: $granted');

    return granted ?? false;
  }

  Future<String> scheduleAlarm({
    required String title,
    required DateTime scheduledDate,
    bool repeating = false,
  }) async {
    if (!alarmSupported) {
      throw UnsupportedError(
        'Alarm hanya tersedia pada iOS yang mendukung AlarmKit.',
      );
    }

    if (!scheduledDate.isAfter(DateTime.now())) {
      throw ArgumentError(
        'Waktu alarm harus berada di masa depan.',
      );
    }

    final granted = await requestAlarmPermission();

    if (!granted) {
      throw StateError(
        'Izin alarm belum diberikan.',
      );
    }

    final alarmId = await _alarmChannel.invokeMethod<String>(
      'scheduleAlarm',
      {
        'title': title,
        'timestamp': scheduledDate.millisecondsSinceEpoch,
        'repeating': repeating,
      },
    );

    if (alarmId == null || alarmId.isEmpty) {
      throw StateError('Alarm gagal dijadwalkan.');
    }

    debugPrint('[AlarmKit] Alarm ID: $alarmId');
    debugPrint('[AlarmKit] Title: $title');
    debugPrint('[AlarmKit] Schedule: $scheduledDate');

    return alarmId;
  }

  Future<void> cancelAlarm(String id) async {
    if (!alarmSupported) return;

    await _alarmChannel.invokeMethod<bool>(
      'cancelAlarm',
      {
        'id': id,
      },
    );

    debugPrint('[AlarmKit] Cancelled: $id');
  }

  Future<List<String>> getPendingAlarms() async {
    if (!alarmSupported) return [];

    final alarms = await _alarmChannel.invokeListMethod<String>('getAlarms');

    return alarms ?? [];
  }

  // =====================================================
  // TEST ALARM
  // =====================================================

  Future<String> testAlarm() async {
    final pending = await getPendingAlarms();

    if (_testAlarmId != null && pending.contains(_testAlarmId)) {
      await cancelAlarm(_testAlarmId!);
    }

    final scheduledDate = DateTime.now().add(
      const Duration(seconds: 20),
    );

    _testAlarmId = await scheduleAlarm(
      title: 'Tes Alarm Minum Obat',
      scheduledDate: scheduledDate,
    );

    final alarms = await getPendingAlarms();

    debugPrint(
      '[AlarmKit] Total registered alarms: ${alarms.length}',
    );

    return _testAlarmId!;
  }

// =====================================================
// FULLSCREEN ALARM
// =====================================================

  Future<List<Map<String, String>>> getAlertingAlarms() async {
    if (!alarmSupported) return [];

    final alarms = await _alarmChannel.invokeListMethod<dynamic>(
      'getAlertingAlarms',
    );

    if (alarms == null) return [];

    return alarms
        .map(
          (alarm) => Map<String, String>.from(
            alarm as Map,
          ),
        )
        .toList();
  }

  Future<void> stopAlarm(String id) async {
    if (!alarmSupported) return;

    final success = await _alarmChannel.invokeMethod<bool>(
      'stopAlarm',
      {
        'id': id,
      },
    );

    if (success != true) {
      throw StateError('Alarm gagal dihentikan.');
    }

    debugPrint('[AlarmKit] Alarm stopped: $id');
  }

  Future<void> snoozeAlarm(String id) async {
    if (!alarmSupported) return;

    final success = await _alarmChannel.invokeMethod<bool>(
      'snoozeAlarm',
      {
        'id': id,
      },
    );

    if (success != true) {
      throw StateError('Alarm gagal ditunda.');
    }

    debugPrint('[AlarmKit] Alarm snoozed: $id');
  }

  // =====================================================
  // INITIALIZATION
  // =====================================================

  Future<void> initialize() async {
    if (!supported) return;

    try {
      await (_initialization ??= _initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(
      tz.getLocation(timezoneInfo.identifier),
    );

    const settings = InitializationSettings(
      android: AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      ),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        defaultPresentAlert: true,
        defaultPresentBanner: true,
        defaultPresentList: true,
        defaultPresentSound: true,
        defaultPresentBadge: false,
      ),
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint(
          '[Notification] Tapped: ${response.payload}',
        );
      },
    );

    debugPrint('[Notification] Initialized');
    debugPrint('[Notification] Timezone: ${tz.local.name}');
    debugPrint(
      '[Notification] Local time: ${tz.TZDateTime.now(tz.local)}',
    );
  }

  // =====================================================
  // PERMISSION
  // =====================================================

  Future<bool> requestPermission() async {
    if (!supported) return false;

    await initialize();

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint(
        '[Notification] iOS permission: $granted',
      );

      return granted ?? false;
    }

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      return await androidPlugin.requestNotificationsPermission() ?? false;
    }

    return false;
  }

  // =====================================================
  // IMMEDIATE NOTIFICATION TEST
  // =====================================================

  Future<void> showTestNotification() async {
    if (!await requestPermission()) {
      throw StateError('Izin notifikasi belum diberikan.');
    }

    await _serialized(() async {
      await _plugin.show(
        id: _instantTestId,
        title: 'Tes Notifikasi',
        body: 'Notifikasi langsung berhasil dikirim.',
        notificationDetails: _details,
        payload: 'test:instant',
      );

      debugPrint(
        '[Notification] Immediate test submitted',
      );
    });
  }

  // =====================================================
  // SCHEDULED NOTIFICATION TEST
  // =====================================================

  Future<int> testNotification() async {
    if (!await requestPermission()) {
      throw StateError('Izin notifikasi belum diberikan.');
    }

    return _serialized(() async {
      await _plugin.cancel(id: _testId);

      final scheduledDate =
          tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));

      await _plugin.zonedSchedule(
        id: _testId,
        title: 'Tes Notifikasi Terjadwal',
        body: 'Ini adalah tes pengingat setelah 10 detik.',
        scheduledDate: scheduledDate,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'test:scheduled',
      );

      final pending = await _plugin.pendingNotificationRequests();

      debugPrint(
        '[Notification] Test scheduled: $scheduledDate',
      );

      debugPrint(
        '[Notification] Pending count: ${pending.length}',
      );

      if (!pending.any((item) => item.id == _testId)) {
        throw StateError(
          'Jadwal tes tidak ditemukan pada sistem iOS.',
        );
      }

      return pending.where((item) => item.id != _testId).length;
    });
  }

  // =====================================================
  // SYNCHRONIZE MEDICINE REMINDERS
  // =====================================================

  Future<int> syncAllMedicineNotifications() {
    return _serialized(_sync);
  }

  Future<int> _sync() async {
    if (!supported) return 0;

    await initialize();

    final medicines = await DatabaseHelper.instance.getAllMedicines();

    final now = tz.TZDateTime.now(tz.local);

    final today = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
    );

    final horizonEnd = tz.TZDateTime(
      tz.local,
      today.year,
      today.month,
      today.day + _horizonDays,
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

      for (int index = 0; index < medicine.schedules.length; index++) {
        final schedule = medicine.schedules[index];

        final mode = index < medicine.reminderModes.length
            ? medicine.reminderModes[index]
            : 'Tepat waktu';

        final leadMinutes = _getLeadMinutes(mode);

        final canRepeat = medicine.ongoing && !startDay.isAfter(today);

        if (canRepeat) {
          var day = today;

          var reminderDate = tz.TZDateTime(
            tz.local,
            day.year,
            day.month,
            day.day,
            schedule.hour,
            schedule.minute,
          ).subtract(
            Duration(minutes: leadMinutes),
          );

          while (
              !reminderDate.isAfter(now) || reminderDate.isBefore(startDay)) {
            day = tz.TZDateTime(
              tz.local,
              day.year,
              day.month,
              day.day + 1,
            );

            reminderDate = tz.TZDateTime(
              tz.local,
              day.year,
              day.month,
              day.day,
              schedule.hour,
              schedule.minute,
            ).subtract(
              Duration(minutes: leadMinutes),
            );
          }

          jobs.add(
            _NotificationJob(
              medicine: medicine,
              scheduleIndex: index,
              scheduledDate: reminderDate,
              repeating: true,
            ),
          );

          continue;
        }

        for (var day = firstDay;
            !day.isAfter(lastDay);
            day = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day + 1,
        )) {
          final reminderDate = tz.TZDateTime(
            tz.local,
            day.year,
            day.month,
            day.day,
            schedule.hour,
            schedule.minute,
          ).subtract(
            Duration(minutes: leadMinutes),
          );

          if (reminderDate.isBefore(startDay)) continue;
          if (!reminderDate.isAfter(now)) continue;

          jobs.add(
            _NotificationJob(
              medicine: medicine,
              scheduleIndex: index,
              scheduledDate: reminderDate,
              repeating: false,
            ),
          );
        }
      }
    }

    jobs.sort(
      (a, b) => a.scheduledDate.compareTo(b.scheduledDate),
    );

    final selectedJobs = jobs.take(_maxPendingNotifications).toList();

    final desiredIds = selectedJobs.map(_notificationId).toSet();

    final existing = await _plugin.pendingNotificationRequests();

    // Hapus jadwal yang tidak diperlukan.
    // Jangan menghapus jadwal tes.

    for (final request in existing) {
      if (request.id != _testId &&
          request.id != _instantTestId &&
          !desiredIds.contains(request.id)) {
        await _plugin.cancel(id: request.id);
      }
    }

    int failedCount = 0;

    for (final job in selectedJobs) {
      if (!job.scheduledDate.isAfter(
        tz.TZDateTime.now(tz.local),
      )) {
        continue;
      }

      try {
        await _plugin.zonedSchedule(
          id: _notificationId(job),
          title: 'Pengingat Minum Obat',
          body: '${job.medicine.name} - '
              '${job.medicine.doseSummary}',
          scheduledDate: job.scheduledDate,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents:
              job.repeating ? DateTimeComponents.time : null,
          payload: 'medicine:${job.medicine.id}',
        );

        debugPrint(
          '[Notification] ${job.medicine.name} '
          '| ${job.scheduledDate} '
          '| repeating: ${job.repeating}',
        );
      } catch (error) {
        failedCount++;

        debugPrint(
          '[Notification] Scheduling failed: '
          '${job.medicine.name} - $error',
        );
      }
    }

    final pending = await _plugin.pendingNotificationRequests();

    final count = pending.where((item) => desiredIds.contains(item.id)).length;

    debugPrint(
      '[Notification] Sync complete: $count pending',
    );

    debugPrint(
      '[Notification] Failed schedules: $failedCount',
    );

    if (failedCount > 0) {
      throw StateError(
        '$failedCount jadwal gagal didaftarkan. '
        '$count jadwal masih terdaftar.',
      );
    }

    return count;
  }

  // =====================================================
  // CANCEL AND REFRESH
  // =====================================================

  Future<void> cancelAllNotifications() {
    return _serialized(() async {
      if (!supported) return;

      await initialize();
      await _plugin.cancelAll();

      debugPrint('[Notification] All reminders cancelled');
    });
  }

  Future<int> refreshNotifications() {
    return syncAllMedicineNotifications();
  }

  // =====================================================
  // DEBUGGING
  // =====================================================

  Future<void> printPendingNotifications() async {
    if (!supported) return;

    await initialize();

    final pending = await _plugin.pendingNotificationRequests();

    debugPrint(
      '[Notification] Total pending: ${pending.length}',
    );

    for (final item in pending) {
      debugPrint(
        '[Notification] ID: ${item.id} '
        '| Title: ${item.title} '
        '| Body: ${item.body}',
      );
    }
  }

  // =====================================================
  // HELPERS
  // =====================================================

  tz.TZDateTime _dateOnly(DateTime date) {
    return tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
    );
  }

  int _getLeadMinutes(String mode) {
    final match = RegExp(
      r'^(\d+)\s+menit sebelumnya$',
    ).firstMatch(mode);

    return int.tryParse(match?.group(1) ?? '') ?? 0;
  }

  int _notificationId(_NotificationJob job) {
    final date = job.scheduledDate;

    final suffix =
        job.repeating ? 'daily' : '${date.year}-${date.month}-${date.day}';

    final key = '${job.medicine.id}-${job.scheduleIndex}-$suffix';

    var hash = 0x811c9dc5;

    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    if (hash == 0 || hash == _instantTestId) {
      return 1;
    }

    return hash;
  }
}

class _NotificationJob {
  final MedicineModel medicine;
  final int scheduleIndex;
  final tz.TZDateTime scheduledDate;
  final bool repeating;

  const _NotificationJob({
    required this.medicine,
    required this.scheduleIndex,
    required this.scheduledDate,
    required this.repeating,
  });
}
