import 'package:flutter/material.dart';
import 'dart:async';
import 'alarm_page.dart';
import 'tracker_page.dart';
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

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _syncNotifications();
  }

  bool _isSyncingNotifications = false;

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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNotifications();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  int selectedIndex = 0;
  bool showNotification = true;
  bool _testingNotification = false;

  Future<void> _testNotification() async {
    if (_testingNotification) return;

    setState(() => _testingNotification = true);

    String message;

    try {
      final service = NotificationService.instance;

      // Notifikasi awal.
      await service.showTestNotification();

      // Alarm berbunyi 20 detik kemudian.
      final alarmId = await service.testAlarm();

      debugPrint('[AlarmKit] Test ID: $alarmId');

      message = 'Notifikasi dikirim. Alarm dijadwalkan dalam 20 detik.';
    } catch (error) {
      debugPrint('[AlarmKit] Test failed: $error');

      message = 'Tes alarm gagal: $error';
    }

    if (!mounted) return;

    setState(() => _testingNotification = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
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
            if (showNotification) ...[
              _buildNotification(),
              const SizedBox(height: 14),
            ],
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

  Widget _buildNotification() {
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REMINDER OBAT · Sekarang',
                  style: TextStyle(
                    color: mutedText,
                    fontSize: 11,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Pengingat Minum Obat',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Ada jadwal minum obat pukul 08.00. Ketuk untuk mencatat.',
                  style: TextStyle(
                    color: mutedText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Tes notifikasi',
            onPressed: _testingNotification ? null : _testNotification,
            icon: const Icon(
              Icons.notifications_active_outlined,
              size: 20,
            ),
            color: primaryBlue,
          ),
          IconButton(
            onPressed: () {
              setState(() => showNotification = false);
            },
            icon: const Icon(Icons.close, size: 19),
            color: mutedText,
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 18,
      ),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Tindak Lanjut Kesehatan',
              style: TextStyle(
                color: darkText,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Icon(
            Icons.medication_outlined,
            size: 52,
            color: Color(0xFF8D999D),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada pengingat minum obat yang aktif',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedText,
              fontSize: 13,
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

  void _openTracker() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TrackerPage(),
      ),
    );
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
