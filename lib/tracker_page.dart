import 'dart:async';
import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'services/notification_service.dart';
import 'search_medicine_page.dart';
import 'models/medicine_model.dart';
import 'medicine_detail_page.dart';
import 'medicine_history_page.dart';
import 'weekly_summary_page.dart';
import 'barrier_pattern_page.dart';

const Color trackerBlue = Color(0xFF399BE8);
const Color trackerDark = Color(0xFF35464B);
const Color trackerGrey = Color(0xFF929B9E);

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key});

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  late DateTime selectedDate;
  late DateTime visibleMonth;

  Timer? _refreshTimer;
  DateTime? _lastRefreshMinute;

  @override
  void initState() {
    super.initState();

    selectedDate = DateUtils.dateOnly(DateTime.now());

    visibleMonth = DateTime(
      selectedDate.year,
      selectedDate.month,
    );

    _loadMedicines();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted) return;

        final now = DateTime.now();

        final currentMinute = DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          now.minute,
        );

        if (_lastRefreshMinute != currentMinute) {
          _lastRefreshMinute = currentMinute;
          _loadMedicines();
        }
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  List<DateTime> get weekDays {
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );

    return List.generate(
      7,
      (index) => monday.add(Duration(days: index)),
    );
  }

  static const List<String> weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  List<BarrierReport> _buildBarrierReports() {
    return schedules
        .where(
          (schedule) =>
              schedule.barrierReason != null && schedule.barrierDate != null,
        )
        .map(
          (schedule) => BarrierReport(
            reason: schedule.barrierReason!,
            date: schedule.barrierDate!,
            medicineName: schedule.name,
            time: schedule.time,
          ),
        )
        .toList();
  }

  final List<(String, String)> days = [];

  final List<_MedicineSchedule> schedules = [];

  final List<_MedicineItem> medicines = [];

  List<_MedicineSchedule> get dueSchedules =>
      schedules.where((item) => !item.future).toList();

  int get completed =>
      dueSchedules.where((item) => item.status == 'Sudah diminum').length;

  int get notTaken =>
      dueSchedules.where((item) => item.status == 'Belum diminum').length;

  int get unavailable =>
      dueSchedules.where((item) => item.status == 'Tidak tersedia').length;

  int get unrecorded =>
      dueSchedules.where((item) => item.status == 'Belum dicatat').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: trackerDark,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Tracker Minum Obat',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: trackerDark,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _addMedicine,
            icon: const Icon(
              Icons.add,
              color: trackerDark,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Catat obat yang pernah Anda konsumsi dan buat pengingat.',
                style: TextStyle(
                  fontSize: 12,
                  color: trackerGrey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Tanggal dipilih, ${selectedDate.day} '
                '${months[selectedDate.month - 1]} '
                '${selectedDate.year}',
                style: const TextStyle(
                  color: trackerDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              _buildCalendar(),
              const SizedBox(height: 16),
              _buildSummary(),
              const SizedBox(height: 22),
              const Text(
                'Jadwal Hari Ini',
                style: TextStyle(
                  color: trackerDark,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ...schedules.map(_buildScheduleCard),
              const SizedBox(height: 18),
              _buildInformationMenu(),
              const SizedBox(height: 22),
              const Text(
                'Obat Saya',
                style: TextStyle(
                  color: trackerDark,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              _buildMedicineList(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addMedicine,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Obat'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: trackerBlue,
                    side: const BorderSide(color: trackerBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // KALENDER

  Widget _buildCalendar() {
    return Column(
      children: [
        Row(
          children: List.generate(weekDays.length, (index) {
            final date = weekDays[index];

            final selected = DateUtils.isSameDay(
              selectedDate,
              date,
            );

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedDate = date;
                    visibleMonth = DateTime(date.year, date.month);
                  });
                  _loadMedicines();
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: selected ? trackerBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    children: [
                      Text(
                        weekdays[date.weekday - 1],
                        style: TextStyle(
                          fontSize: 10,
                          color: selected ? Colors.white : trackerGrey,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : trackerDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        Icons.circle,
                        size: 4,
                        color: selected ? Colors.white : trackerBlue,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // RINGKASAN KONSUMSI

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$completed',
                style: const TextStyle(
                  fontSize: 22,
                  color: trackerDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                ' dari ${dueSchedules.length}',
                style: const TextStyle(
                  fontSize: 14,
                  color: trackerGrey,
                ),
              ),
            ],
          ),
          const Text(
            'jadwal tercatat sudah diminum',
            style: TextStyle(
              fontSize: 11,
              color: trackerDark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '$unrecorded jadwal belum dicatat.',
            style: const TextStyle(
              fontSize: 10,
              color: trackerGrey,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 15,
            runSpacing: 9,
            children: [
              _summaryItem(
                Icons.check_circle_outline,
                'Sudah diminum',
                completed,
                Colors.green,
              ),
              _summaryItem(
                Icons.remove_circle_outline,
                'Belum diminum',
                notTaken,
                trackerGrey,
              ),
              _summaryItem(
                Icons.warning_amber_outlined,
                'Tidak tersedia',
                unavailable,
                Colors.orange,
              ),
              _summaryItem(
                Icons.circle_outlined,
                'Belum dicatat',
                unrecorded,
                trackerGrey,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    IconData icon,
    String label,
    int value,
    Color color,
  ) {
    return SizedBox(
      width: 135,
      child: Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                color: trackerDark,
              ),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 10,
              color: trackerDark,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // DAFTAR JADWAL

  Widget _buildScheduleCard(_MedicineSchedule schedule) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 11, 11, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      schedule.time,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: trackerDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _statusChip(schedule),
                    const Spacer(),
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: trackerGrey,
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  schedule.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: trackerDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  schedule.dose,
                  style: const TextStyle(
                    fontSize: 10,
                    color: trackerGrey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  schedule.detail,
                  style: const TextStyle(
                    fontSize: 10,
                    color: trackerDark,
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            color: Color(0xFFEEEEEE),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            child: schedule.future
                ? Text(
                    'Dapat dicatat mulai pukul ${schedule.time}.',
                    style: const TextStyle(
                      fontSize: 10,
                      color: trackerGrey,
                    ),
                  )
                : Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Sudah atau belum diminum?',
                          style: TextStyle(
                            fontSize: 10,
                            color: trackerGrey,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 34,
                        child: ElevatedButton(
                          onPressed: () => _recordSchedule(schedule),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: trackerBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                            ),
                          ),
                          child: Text(
                            schedule.status == 'Belum dicatat'
                                ? 'Catat'
                                : 'Ubah',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(_MedicineSchedule schedule) {
    final isFuture = schedule.future;

    final color = isFuture
        ? trackerBlue
        : schedule.status == 'Sudah diminum'
            ? Colors.green
            : schedule.status == 'Belum diminum'
                ? Colors.orange
                : trackerGrey;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            isFuture ? Icons.access_time : Icons.circle_outlined,
            size: 10,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isFuture ? 'Terjadwal' : schedule.status,
            style: TextStyle(
              fontSize: 9,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // PENCATATAN KONSUMSI

  Future<void> _recordSchedule(
    _MedicineSchedule schedule,
  ) async {
    final saved = await recordMedicineIntake(
      context: context,
      medicineId: schedule.medicineId,
      scheduleId: schedule.scheduleId,
      intakeRecordId: schedule.intakeRecordId,
      name: schedule.name,
      time: schedule.time,
      scheduledDate: selectedDate,
    );

    if (!mounted || !saved) return;

    await _loadMedicines();
  }

  void _openBarrierPattern() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BarrierPatternPage(
          referenceDate: selectedDate,
        ),
      ),
    );
  }

  // INFORMASI DAN RIWAYAT

  Widget _buildInformationMenu() {
    return Container(
      decoration: _decoration(),
      child: Column(
        children: [
          _menuItem(
            Icons.history,
            'Riwayat Minum Obat',
            'Lihat catatan per minggu atau kalender',
            onTap: _openMedicineHistory,
          ),
          const Divider(height: 1, indent: 50),
          _menuItem(
            Icons.assignment_outlined,
            'Ringkasan Mingguan',
            'Refleksi dan rencana minggu depan',
            onTap: _openWeeklySummary,
          ),
          const Divider(height: 1, indent: 50),
          _menuItem(
            Icons.bar_chart,
            'Pola Kendala',
            'Kendala yang Anda laporkan',
            onTap: _openBarrierPattern,
          ),
        ],
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: trackerBlue,
            size: 19,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: trackerDark,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 9,
            color: trackerGrey,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          size: 18,
          color: trackerGrey,
        ),
        onTap: onTap ??
            () {
              _showMessage('$title akan dikembangkan.');
            },
      ),
    );
  }

  // DAFTAR OBAT

  Widget _buildMedicineList() {
    return Container(
      decoration: _decoration(),
      child: Column(
        children: List.generate(medicines.length, (index) {
          final medicine = medicines[index];

          return Column(
            children: [
              Material(
                color: Colors.transparent,
                child: ListTile(
                  dense: true,
                  title: Text(
                    medicine.name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: trackerDark,
                    ),
                  ),
                  subtitle: Text(
                    medicine.schedule,
                    style: const TextStyle(
                      fontSize: 10,
                      color: trackerGrey,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: trackerGrey,
                  ),
                  onTap: () => _openMedicineDetail(medicine),
                ),
              ),
              if (index != medicines.length - 1)
                const Divider(
                  height: 1,
                  indent: 12,
                ),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _openMedicineDetail(
    _MedicineItem medicine,
  ) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => MedicineDetailPage(
          medicine: medicine.data,
        ),
      ),
    );

    if (!mounted || result == null) return;

    await _loadMedicines();

    if (!mounted) return;

    if (result == 'deleted') {
      _showMessage(
        'Obat dan riwayat terkait berhasil dihapus.',
      );
    } else if (result == 'deleted_sync_failed') {
      _showMessage(
        'Obat terhapus, tetapi sinkronisasi notifikasi gagal.',
      );
    } else if (result == 'updated') {
      _showMessage(
        'Detail obat berhasil diperbarui.',
      );
    }
  }

  void _openMedicineHistory() {
    final historyMedicines = medicines
        .map((medicine) => medicine.data)
        .whereType<MedicineModel>()
        .toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedicineHistoryPage(
          medicines: historyMedicines,
          reports: _buildBarrierReports(),
        ),
      ),
    );
  }

  Future<void> _loadMedicines() async {
    try {
      final storedMedicines = await DatabaseHelper.instance.getAllMedicines();

      final selectedDay = DateUtils.dateOnly(selectedDate);

      final intakeRecords = await DatabaseHelper.instance.getIntakeRecords(
        startDate: selectedDay,
        endDate: selectedDay,
      );

      if (!mounted) return;

      final recordsByKey = <String, Map<String, Object?>>{};

      for (final record in intakeRecords) {
        final medicineId = record['medicine_id'];
        final time = record['scheduled_time'];

        if (medicineId is int && time is String) {
          recordsByKey['$medicineId|$time'] = record;
        }
      }

      final now = DateTime.now();

      final loadedMedicines = <_MedicineItem>[];
      final loadedSchedules = <_MedicineSchedule>[];

      for (final medicine in storedMedicines) {
        loadedMedicines.add(
          _MedicineItem(
            name: medicine.name,
            schedule: '${medicine.doseSummary} · ${medicine.scheduleSummary}',
            data: medicine,
          ),
        );

        if (medicine.id == null) continue;

        if (medicine.startDate != null &&
            selectedDay.isBefore(
              DateUtils.dateOnly(medicine.startDate!),
            )) {
          continue;
        }

        if (!medicine.ongoing &&
            medicine.endDate != null &&
            selectedDay.isAfter(
              DateUtils.dateOnly(medicine.endDate!),
            )) {
          continue;
        }

        final scheduleRows =
            await DatabaseHelper.instance.getSchedulesForMedicine(
          medicine.id!,
        );

        for (int i = 0; i < medicine.schedules.length; i++) {
          final time = medicine.schedules[i];

          final scheduleId =
              i < scheduleRows.length ? scheduleRows[i]['id'] as int? : null;

          final formattedTime = _formatMedicineTime(time);

          final scheduledDateTime = DateTime(
            selectedDay.year,
            selectedDay.month,
            selectedDay.day,
            time.hour,
            time.minute,
          );

          final record = recordsByKey['${medicine.id}|$formattedTime'];

          final barrierReason = record?['barrier_reason'] as String?;

          loadedSchedules.add(
            _MedicineSchedule(
              medicineId: medicine.id!,
              scheduleId: scheduleId,
              intakeRecordId: record?['id'] as int?,
              time: formattedTime,
              name: medicine.name,
              dose: medicine.strength.isEmpty
                  ? medicine.doseSummary
                  : medicine.strength,
              detail: '${medicine.doseSummary} · ${medicine.rule}',
              future: scheduledDateTime.isAfter(now),
              status: record?['status'] as String? ?? 'Belum dicatat',
              barrierReason: barrierReason,
              barrierDate: barrierReason == null ? null : selectedDay,
            ),
          );
        }
      }

      loadedSchedules.sort(
        (a, b) => _timeToMinutes(a.time).compareTo(_timeToMinutes(b.time)),
      );

      if (!mounted) return;

      setState(() {
        medicines
          ..clear()
          ..addAll(loadedMedicines);

        schedules
          ..clear()
          ..addAll(loadedSchedules);
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal memuat data obat: $e');
    }
  }

  // TAMBAH OBAT

  Future<void> _addMedicine() async {
    final result = await Navigator.push<MedicineModel>(
      context,
      MaterialPageRoute<MedicineModel>(
        builder: (context) => const SearchMedicinePage(),
      ),
    );

    if (result == null || !mounted) return;

    try {
      final storedMedicines = await DatabaseHelper.instance.getAllMedicines();

      if (!mounted) return;

      final alreadyExists = storedMedicines.any(
        (medicine) => medicine.name.toLowerCase() == result.name.toLowerCase(),
      );

      if (alreadyExists) {
        _showMessage('Obat tersebut sudah ada dalam daftar.');
        return;
      }

      // 1. Simpan obat ke SQLite.
      await DatabaseHelper.instance.insertMedicine(result);

      if (!mounted) return;

      // 2. Perbarui tampilan Tracker.
      await _loadMedicines();

      if (!mounted) return;

      // 3. Atur izin dan sinkronisasi notifikasi.
      bool permissionGranted = true;

      try {
        if (result.reminderEnabled) {
          permissionGranted =
              await NotificationService.instance.requestPermission();
        }

        await NotificationService.instance.refreshNotifications();
      } catch (e) {
        debugPrint('Notification sync failed: $e');

        _showMessage(
          'Obat tersimpan, tetapi pengingat gagal dijadwalkan.',
        );
        return;
      }

      if (!mounted) return;

      if (result.reminderEnabled && !permissionGranted) {
        _showMessage(
          'Obat tersimpan. Aktifkan izin notifikasi di Pengaturan iPhone.',
        );
      } else {
        _showMessage('Obat dan pengingat berhasil disimpan.');
      }
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal menyimpan obat: $e');
    }
  }

  String _formatMedicineTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}.'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  int _timeToMinutes(String value) {
    final parts = value.split('.');
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    return hour * 60 + minute;
  }

  Future<void> _openWeeklySummary() async {
    final summaryMedicines = medicines
        .map((medicine) => medicine.data)
        .whereType<MedicineModel>()
        .toList();

    final today = DateUtils.dateOnly(DateTime.now());

    final monday = today.subtract(
      Duration(days: today.weekday - 1),
    );

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => WeeklySummaryPage(
          medicines: summaryMedicines,
          weekStart: monday,
        ),
      ),
    );

    if (result != null && mounted) {
      _showMessage(
        'Pilihan "$result" tersimpan pada sesi ini.',
      );
    }
  }

  // KOMPONEN UMUM

  BoxDecoration _decoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(
        color: const Color(0xFFF0F0F0),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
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

class _MedicineSchedule {
  _MedicineSchedule({
    required this.medicineId,
    required this.scheduleId,
    required this.time,
    required this.name,
    required this.dose,
    required this.detail,
    this.intakeRecordId,
    this.future = false,
    this.status = 'Belum dicatat',
    this.barrierReason,
    this.barrierDate,
  });

  final int medicineId;
  final int? scheduleId;
  final int? intakeRecordId;

  final String time;
  final String name;
  final String dose;
  final String detail;
  final bool future;

  String status;
  String? barrierReason;
  DateTime? barrierDate;
}

class _MedicineItem {
  _MedicineItem({
    required this.name,
    required this.schedule,
    required this.data,
  });

  final String name;
  final String schedule;
  final MedicineModel data;
}

Future<bool> recordMedicineIntake({
  required BuildContext context,
  required int medicineId,
  required int? scheduleId,
  required int? intakeRecordId,
  required String name,
  required String time,
  required DateTime scheduledDate,
}) async {
  final result = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Catat Konsumsi Obat',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: trackerDark,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '$name · $time',
                style: const TextStyle(
                  color: trackerGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 15),
              _recordOption(
                sheetContext,
                'Sudah diminum',
                Icons.check_circle_outline,
                Colors.green,
              ),
              _recordOption(
                sheetContext,
                'Belum diminum',
                Icons.remove_circle_outline,
                Colors.orange,
              ),
              _recordOption(
                sheetContext,
                'Tidak tersedia',
                Icons.warning_amber_outlined,
                Colors.red,
              ),
            ],
          ),
        ),
      );
    },
  );

  if (result == null || !context.mounted) {
    return false;
  }

  String? selectedReason;

  if (result == 'Belum diminum') {
    selectedReason = await _chooseBarrierReason(context);

    if (!context.mounted || selectedReason == null) {
      return false;
    }
  }

  if (result == 'Tidak tersedia') {
    selectedReason = 'Obat tidak tersedia atau sulit diperoleh';
  }

  try {
    final database = DatabaseHelper.instance;
    final now = DateTime.now();
    final scheduledDay = DateUtils.dateOnly(scheduledDate);
    final takenAt = result == 'Sudah diminum' ? now : null;

    if (intakeRecordId == null) {
      await database.insertIntakeRecord(
        medicineId: medicineId,
        scheduleId: scheduleId,
        scheduledDate: scheduledDay,
        scheduledTime: time,
        status: result,
        recordedAt: now,
        takenAt: takenAt,
        barrierReason: selectedReason,
      );
    } else {
      final updated = await database.updateIntakeRecord(
        id: intakeRecordId,
        medicineId: medicineId,
        scheduleId: scheduleId,
        scheduledDate: scheduledDay,
        scheduledTime: time,
        status: result,
        recordedAt: now,
        takenAt: takenAt,
        barrierReason: selectedReason,
      );

      if (!updated) {
        await database.insertIntakeRecord(
          medicineId: medicineId,
          scheduleId: scheduleId,
          scheduledDate: scheduledDay,
          scheduledTime: time,
          status: result,
          recordedAt: now,
          takenAt: takenAt,
          barrierReason: selectedReason,
        );
      }
    }

    if (context.mounted) {
      _showIntakeMessage(
        context,
        'Catatan konsumsi berhasil disimpan.',
      );
    }

    return true;
  } catch (e) {
    if (context.mounted) {
      _showIntakeMessage(
        context,
        'Gagal menyimpan catatan: $e',
      );
    }

    return false;
  }
}

Future<String?> _chooseBarrierReason(
  BuildContext context,
) async {
  const reasons = [
    'Lupa',
    'Khawatir atau mengalami efek samping',
    'Merasa obat tidak diperlukan',
    'Kurang memahami cara minum obat',
    'Merasa sudah membaik',
    'Obat tidak tersedia atau sulit diperoleh',
    'Alasan lainnya',
  ];

  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Apa kendalanya?',
                style: TextStyle(
                  color: trackerDark,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...reasons.map(
                (reason) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    reason,
                    style: const TextStyle(
                      color: trackerDark,
                      fontSize: 13,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: trackerGrey,
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext, reason);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _recordOption(
  BuildContext context,
  String value,
  IconData icon,
  Color color,
) {
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(
      icon,
      color: color,
    ),
    title: Text(
      value,
      style: const TextStyle(
        fontSize: 14,
        color: trackerDark,
      ),
    ),
    onTap: () {
      Navigator.pop(context, value);
    },
  );
}

void _showIntakeMessage(
  BuildContext context,
  String message,
) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
