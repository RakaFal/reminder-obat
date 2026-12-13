import 'package:flutter/material.dart';
import 'dart:async';
import 'alarm_page.dart';
import 'tracker_page.dart';
import 'database/database_helper.dart';
import 'models/medicine_model.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }

  runApp(const ReminderObatApp());
}

const Color primaryBlue = Color(0xFF399BE8);
const Color lightBlue = Color(0xFFE7F8FD);
const Color darkText = Color(0xFF35464B);
const Color mutedText = Color(0xFF929B9E);

class ReminderObatApp extends StatefulWidget {
  const ReminderObatApp({super.key});

  @override
  State<ReminderObatApp> createState() => _ReminderObatAppState();
}

class _ReminderObatAppState extends State<ReminderObatApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  Timer? _alarmTimer;

  bool _checkingAlarm = false;
  bool _handlingAlarmAction = false;
  bool _appActive = true;

  String? _activeAlarmId;

  Route<void>? _alarmRoute;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _appActive =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

    _startAlarmMonitor();
  }

  void _startAlarmMonitor() {
    _alarmTimer?.cancel();

    if (!_appActive) return;

    if (!NotificationService.instance.alarmSupported) {
      return;
    }

    _alarmTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _checkAlarm(),
    );

    _checkAlarm();
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    _appActive = state == AppLifecycleState.resumed;

    if (_appActive) {
      _startAlarmMonitor();
    } else {
      _alarmTimer?.cancel();
    }
  }

  Future<void> _checkAlarm() async {
    if (!mounted || !_appActive || _checkingAlarm || _handlingAlarmAction) {
      return;
    }

    _checkingAlarm = true;

    try {
      final alarms = await NotificationService.instance.getAlertingAlarms();

      if (!mounted || !_appActive) return;

      // Tutup halaman jika alarm dihentikan
      // melalui antarmuka native iOS.
      if (_activeAlarmId != null) {
        final stillAlerting = alarms.any(
          (alarm) => alarm['id'] == _activeAlarmId,
        );

        if (!stillAlerting) {
          _closeAlarmPage();
        }

        return;
      }

      if (alarms.isEmpty) return;

      final alarm = alarms.first;
      final id = alarm['id'];

      if (id == null || id.isEmpty) return;

      _showAlarmPage(
        id: id,
        title: alarm['title'] ?? 'Pengingat Minum Obat',
      );
    } catch (error) {
      debugPrint('[AlarmKit] Monitor error: $error');

      // Hindari polling error terus-menerus.
      _alarmTimer?.cancel();
    } finally {
      _checkingAlarm = false;
    }
  }

  void _showAlarmPage({
    required String id,
    required String title,
  }) {
    if (_activeAlarmId != null) return;

    final navigator = _navigatorKey.currentState;

    if (navigator == null) return;

    _activeAlarmId = id;

    final route = MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => AlarmPage(
        title: title,
        onStop: () => _handleAlarmAction(
          id: id,
          snooze: false,
        ),
        onSnooze: () => _handleAlarmAction(
          id: id,
          snooze: true,
        ),
      ),
    );

    _alarmRoute = route;

    navigator.push<void>(route).whenComplete(() {
      if (_alarmRoute == route) {
        _alarmRoute = null;
        _activeAlarmId = null;
      }
    });

    debugPrint('[AlarmKit] Fullscreen opened: $id');
  }

  Future<void> _handleAlarmAction({
    required String id,
    required bool snooze,
  }) async {
    if (_handlingAlarmAction) return;

    _handlingAlarmAction = true;

    try {
      final service = NotificationService.instance;

      if (snooze) {
        await service.snoozeAlarm(id);
      } else {
        await service.stopAlarm(id);
      }

      if (mounted) {
        _closeAlarmPage();
      }
    } finally {
      _handlingAlarmAction = false;
    }
  }

  void _closeAlarmPage() {
    final route = _alarmRoute;

    _alarmRoute = null;
    _activeAlarmId = null;

    if (route != null && route.isActive) {
      _navigatorKey.currentState?.removeRoute(route);
    }

    debugPrint('[AlarmKit] Fullscreen closed');
  }

  @override
  void dispose() {
    _alarmTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Reminder Obat',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: lightBlue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          primary: primaryBlue,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class _TodayMedicineSchedule {
  const _TodayMedicineSchedule({
    required this.medicine,
    required this.scheduleId,
    required this.intakeRecordId,
    required this.scheduledAt,
    required this.time,
    required this.status,
  });

  final MedicineModel medicine;
  final int? scheduleId;
  final int? intakeRecordId;
  final DateTime scheduledAt;
  final String time;
  final String status;

  bool get isRecorded {
    return status != 'Belum dicatat';
  }

  bool get isFuture {
    return scheduledAt.isAfter(DateTime.now());
  }

  String get displayStatus {
    if (isRecorded) return status;

    return isFuture ? 'Terjadwal' : 'Belum dicatat';
  }

  String get dose => medicine.doseSummary;

  String get key => '${medicine.id}|$scheduledAt';
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int selectedIndex = 0;
  bool showNotification = true;

  bool _isSyncingNotifications = false;
  bool _loadingToday = true;
  bool _loadingTodayData = false;
  bool _recordingMedicine = false;

  String? _todayError;

  DateTime _today = DateUtils.dateOnly(DateTime.now());

  Timer? _homeRefreshTimer;

  List<_TodayMedicineSchedule> _todaySchedules = [];

  final Set<String> _dismissedBannerKeys = {};

  int get _recordedCount {
    return _todaySchedules
        .where(
          (schedule) => schedule.isRecorded,
        )
        .length;
  }

  List<_TodayMedicineSchedule> get _pendingSchedules {
    return _todaySchedules
        .where(
          (schedule) => !schedule.isRecorded,
        )
        .toList();
  }

  _TodayMedicineSchedule? get _dueSchedule {
    for (final schedule in _pendingSchedules) {
      if (!schedule.isFuture && !_dismissedBannerKeys.contains(schedule.key)) {
        return schedule;
      }
    }

    return null;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _syncNotifications();
    _loadTodaySchedules();

    _homeRefreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) {
        if (!mounted || _recordingMedicine) return;

        if (ModalRoute.of(context)?.isCurrent != true) {
          return;
        }

        _loadTodaySchedules();
      },
    );
  }

  Future<void> _syncNotifications() async {
    if (_isSyncingNotifications) return;

    _isSyncingNotifications = true;

    try {
      final count = await NotificationService.instance.refreshNotifications();

      debugPrint(
        'Notification sync completed: $count scheduled',
      );
    } catch (e) {
      debugPrint('Notification sync failed: $e');
    } finally {
      _isSyncingNotifications = false;
    }
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.resumed) {
      _syncNotifications();
      _loadTodaySchedules();
    }
  }

  @override
  void dispose() {
    _homeRefreshTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  Future<void> _loadTodaySchedules() async {
    if (_loadingTodayData) return;

    _loadingTodayData = true;

    try {
      final today = DateUtils.dateOnly(DateTime.now());
      final database = DatabaseHelper.instance;

      final medicines = await database.getAllMedicines();

      final records = await database.getIntakeRecords(
        startDate: today,
        endDate: today,
      );

      final recordsByKey = <String, Map<String, Object?>>{};

      for (final record in records) {
        final medicineId = record['medicine_id'];
        final time = record['scheduled_time'];

        if (medicineId is int && time is String) {
          recordsByKey.putIfAbsent(
            '$medicineId|$time',
            () => record,
          );
        }
      }

      final schedules = <_TodayMedicineSchedule>[];

      for (final medicine in medicines) {
        if (medicine.id == null) continue;

        if (medicine.startDate != null &&
            today.isBefore(
              DateUtils.dateOnly(medicine.startDate!),
            )) {
          continue;
        }

        if (!medicine.ongoing &&
            medicine.endDate != null &&
            today.isAfter(
              DateUtils.dateOnly(medicine.endDate!),
            )) {
          continue;
        }

        final scheduleRows = await database.getSchedulesForMedicine(
          medicine.id!,
        );

        for (int i = 0; i < medicine.schedules.length; i++) {
          final time = medicine.schedules[i];

          final formattedTime = '${time.hour.toString().padLeft(2, '0')}.'
              '${time.minute.toString().padLeft(2, '0')}';

          final scheduledAt = DateTime(
            today.year,
            today.month,
            today.day,
            time.hour,
            time.minute,
          );

          final record = recordsByKey['${medicine.id}|$formattedTime'];

          final scheduleId =
              i < scheduleRows.length ? scheduleRows[i]['id'] as int? : null;

          schedules.add(
            _TodayMedicineSchedule(
              medicine: medicine,
              scheduleId: scheduleId,
              intakeRecordId: record?['id'] as int?,
              scheduledAt: scheduledAt,
              time: formattedTime,
              status: record?['status'] as String? ?? 'Belum dicatat',
            ),
          );
        }
      }

      schedules.sort(
        (a, b) => a.scheduledAt.compareTo(b.scheduledAt),
      );

      if (!mounted) return;

      setState(() {
        if (!DateUtils.isSameDay(_today, today)) {
          _dismissedBannerKeys.clear();
          showNotification = true;
        }

        _today = today;
        _todaySchedules = schedules;
        _loadingToday = false;
        _todayError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingToday = false;
        _todayError = 'Gagal memuat jadwal obat.';
      });

      debugPrint('Home schedule error: $e');
    } finally {
      _loadingTodayData = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: selectedIndex == 0 ? _buildHome() : _buildPlaceholder(),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildHome() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFDFF5FF),
            Color(0xFFF0FCFF),
            Colors.white,
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showNotification &&
                !_loadingToday &&
                _todayError == null &&
                _dueSchedule != null)
              _buildNotification()
            else
              _buildHomeHeader(),
            const SizedBox(height: 18),
            _buildReminderCard(),
            const SizedBox(height: 20),
            _buildPromoBanner(),
            const SizedBox(height: 28),
            _buildSectionHeader(),
            const SizedBox(height: 14),
            _buildStepCard(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildHealthCard(
                    title: 'Tinggi dan Berat Badan',
                    icon: Icons.monitor_weight_outlined,
                    description: '',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildHealthCard(
                    title: 'Tekanan Darah',
                    icon: Icons.favorite_border,
                    description: '',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildHealthCard(
                    title: 'Gula Darah',
                    icon: Icons.water_drop_outlined,
                    description:
                        'Ikut cek kesehatan gratis dan ketahui kadar gula darah Anda.',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildHealthCard(
                    title: 'Kolesterol',
                    icon: Icons.bloodtype_outlined,
                    description:
                        'Ikut cek kesehatan gratis dan ketahui kadar kolesterol Anda.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildHealthCard(
                    title: 'Aktivitas Terakhir',
                    icon: Icons.directions_walk_outlined,
                    description:
                        'Sambungkan perangkat dan pantau aktivitas harian Anda.',
                  ),
                ),
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // HEADER BERANDA

  String _formatTodayDate(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${days[date.weekday - 1]}, '
        '${date.day} ${months[date.month - 1]}';
  }

  Widget _buildHomeHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            setState(() => selectedIndex = 2);
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: primaryBlue,
              size: 27,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Halo, Piersa!',
            style: TextStyle(
              color: darkText,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          _formatTodayDate(_today),
          style: const TextStyle(
            color: Color(0xFF647D87),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // BANNER PENGINGAT

  Widget _buildNotification() {
    final schedule = _dueSchedule;

    if (schedule == null) {
      return _buildHomeHeader();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: lightBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.medication_outlined,
              color: primaryBlue,
              size: 29,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: _recordingMedicine
                  ? null
                  : () => _recordTodayMedicine(schedule),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REMINDER OBAT',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Pengingat Minum Obat',
                    style: TextStyle(
                      color: darkText,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${schedule.medicine.name} pukul '
                    '${schedule.time}. Ketuk untuk mencatat.',
                    style: const TextStyle(
                      color: mutedText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                for (final item in _pendingSchedules) {
                  if (!item.isFuture) {
                    _dismissedBannerKeys.add(item.key);
                  }
                }
              });
            },
            icon: const Icon(
              Icons.close,
              size: 19,
            ),
            color: mutedText,
          ),
        ],
      ),
    );
  }

  // TINDAK LANJUT KESEHATAN

  Widget _buildReminderCard() {
    final total = _todaySchedules.length;
    final recorded = _recordedCount;

    final progress = total == 0 ? 0.0 : recorded / total;

    final pending = _pendingSchedules.take(3).toList();

    final allRecorded = total > 0 && recorded == total;

    const successColor = Color(0xFF27966A);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 18,
      ),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tindak Lanjut Kesehatan',
            style: TextStyle(
              color: darkText,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          if (_loadingToday)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(
                  color: primaryBlue,
                ),
              ),
            )
          else if (_todayError != null)
            Center(
              child: Column(
                children: [
                  Text(
                    _todayError!,
                    style: const TextStyle(
                      color: mutedText,
                      fontSize: 13,
                    ),
                  ),
                  TextButton(
                    onPressed: _loadTodaySchedules,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          else if (total == 0)
            _buildEmptyTodaySchedule()
          else ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Jadwal obat hari ini',
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '$recorded dari $total tercatat',
                  style: TextStyle(
                    color: allRecorded ? successColor : primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: lightBlue,
                valueColor: AlwaysStoppedAnimation<Color>(
                  allRecorded ? successColor : primaryBlue,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (allRecorded)
              _buildCompletedTodaySchedule()
            else
              ...pending.map(
                (schedule) => Column(
                  children: [
                    const Divider(
                      height: 1,
                      color: Color(0xFFEDF2F5),
                    ),
                    _buildTodayMedicineItem(schedule),
                  ],
                ),
              ),
            const Divider(
              height: 1,
              color: Color(0xFFEDF2F5),
            ),
            const SizedBox(height: 5),
            Center(
              child: TextButton(
                onPressed: _recordingMedicine ? null : _openTracker,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      allRecorded
                          ? 'Lihat Riwayat Hari Ini'
                          : 'Lihat Semua Jadwal',
                      style: const TextStyle(
                        color: primaryBlue,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      size: 17,
                      color: primaryBlue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ITEM JADWAL OBAT

  Widget _buildTodayMedicineItem(
    _TodayMedicineSchedule schedule,
  ) {
    final future = schedule.isFuture;

    final statusColor = future ? primaryBlue : const Color(0xFFC88429);

    final iconBackground = future ? lightBlue : const Color(0xFFFFF3E0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication_outlined,
              color: statusColor,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  schedule.medicine.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${schedule.time} · ${schedule.dose}',
                  style: const TextStyle(
                    color: mutedText,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  schedule.displayStatus,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (future)
            const Icon(
              Icons.access_time_rounded,
              color: mutedText,
              size: 21,
            )
          else
            ElevatedButton(
              onPressed: _recordingMedicine
                  ? null
                  : () => _recordTodayMedicine(schedule),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(62, 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'Catat',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // PENCATATAN KONSUMSI DARI BERANDA

  Future<void> _recordTodayMedicine(
    _TodayMedicineSchedule schedule,
  ) async {
    if (_recordingMedicine || schedule.isFuture || schedule.isRecorded) {
      return;
    }

    if (!DateUtils.isSameDay(
      schedule.scheduledAt,
      DateTime.now(),
    )) {
      await _loadTodaySchedules();
      return;
    }

    setState(() => _recordingMedicine = true);

    try {
      final saved = await recordMedicineIntake(
        context: context,
        medicineId: schedule.medicine.id!,
        scheduleId: schedule.scheduleId,
        intakeRecordId: schedule.intakeRecordId,
        name: schedule.medicine.name,
        time: schedule.time,
        scheduledDate: schedule.scheduledAt,
      );

      if (!mounted) return;

      if (saved) {
        await _loadTodaySchedules();
      }
    } finally {
      if (mounted) {
        setState(() => _recordingMedicine = false);
      }
    }
  }

  // KONDISI JADWAL KOSONG

  Widget _buildEmptyTodaySchedule() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 5),
          const Icon(
            Icons.medication_outlined,
            size: 52,
            color: Color(0xFF8D999D),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada jadwal obat',
            style: TextStyle(
              color: darkText,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tidak ada jadwal minum obat untuk hari ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          _blueAction(
            '+ Buat Pengingat Minum',
            _openTracker,
          ),
        ],
      ),
    );
  }

  // KONDISI SEMUA JADWAL TERCATAT

  Widget _buildCompletedTodaySchedule() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 16,
        ),
        child: Column(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF27966A),
              size: 48,
            ),
            SizedBox(height: 12),
            Text(
              'Semua jadwal telah dicatat!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: darkText,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Tidak ada jadwal lain yang perlu dicatat hari ini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: mutedText,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // NAVIGASI TRACKER

  Future<void> _openTracker() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TrackerPage(),
      ),
    );

    if (!mounted) return;

    await _loadTodaySchedules();
  }

  Widget _buildPromoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF4FC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Jaga Kesehatan Anda\nMulai dari Konsumsi Obat\nTepat Waktu',
              style: TextStyle(
                color: Color(0xFF365B6A),
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 92,
            height: 75,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              size: 48,
              color: primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Status Kesehatan Anda',
            style: TextStyle(
              color: darkText,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const Icon(
          Icons.grid_view_rounded,
          size: 19,
          color: primaryBlue,
        ),
        const SizedBox(width: 6),
        TextButton(
          onPressed: () {
            _showMessage('Pengaturan akan dibuat.');
          },
          child: const Text(
            'Atur',
            style: TextStyle(color: primaryBlue),
          ),
        ),
      ],
    );
  }

  Widget _buildStepCard() {
    return Container(
      width: double.infinity,
      height: 190,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Langkah Anda Hari Ini',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: darkText,
                ),
              ),
              Icon(
                Icons.arrow_forward,
                color: primaryBlue,
              ),
            ],
          ),
          const Spacer(),
          const Center(
            child: Text(
              'Pantau jadwal dan kepatuhan minum obat Anda',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: mutedText,
                fontSize: 13,
              ),
            ),
          ),
          const Spacer(),
          Center(
            child: _blueAction(
              '+ Cek Sekarang',
              () => _showMessage('Fitur aktivitas akan dibuat.'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard({
    required String title,
    required IconData icon,
    required String description,
  }) {
    return Container(
      height: 210,
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                color: primaryBlue,
                size: 20,
              ),
            ],
          ),
          const Spacer(),
          if (description.isNotEmpty)
            Text(
              description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: mutedText,
                fontSize: 12,
                height: 1.5,
              ),
            )
          else
            Center(
              child: Icon(
                icon,
                size: 35,
                color: const Color(0xFFD5EAF3),
              ),
            ),
          const Spacer(),
          Center(
            child: _blueAction(
              '+ Cek Sekarang',
              () => _showMessage('Menu $title akan dibuat.'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blueAction(String text, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: primaryBlue,
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      boxShadow: [
        BoxShadow(
          color: Colors.blueGrey.withValues(alpha: 0.07),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    final titles = ['Beranda', 'Fitur', 'Profil'];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFDFF5FF),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.construction_outlined,
              size: 55,
              color: primaryBlue,
            ),
            const SizedBox(height: 12),
            Text(
              titles[selectedIndex],
              style: const TextStyle(
                color: darkText,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Halaman sedang dalam pengembangan.',
              style: TextStyle(color: mutedText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final items = [
      (Icons.home_outlined, 'Beranda'),
      (Icons.apps_rounded, 'Fitur'),
      (Icons.person_outline, 'Profil'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: List.generate(items.length, (index) {
              final selected = selectedIndex == index;

              return Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      selectedIndex = index;
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[index].$1,
                        color: selected ? primaryBlue : mutedText,
                        size: 25,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[index].$2,
                        style: TextStyle(
                          color: selected ? primaryBlue : mutedText,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
