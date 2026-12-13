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
const Color trackerDark = Color(0xFF172126);
const Color trackerGrey = Color(0xFF626D75);
const Color trackerMuted = Color(0xFF78838C);

const Color trackerGreen = Color(0xFF27865C);
const Color trackerGreenBg = Color(0xFFE7F5ED);

const Color trackerYellow = Color(0xFFFFD65A);
const Color trackerYellowBg = Color(0xFFFFF4D6);

const Color trackerBlueBg = Color(0xFFE7F3FC);
const Color trackerDivider = Color(0xFFE2E8ED);

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key});

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  String _displayStatus(
    String? savedStatus,
    DateTime scheduledAt,
    DateTime now,
  ) {
    if (savedStatus == 'Sudah diminum' || savedStatus == 'Sudah dikonsumsi') {
      return 'Sudah dikonsumsi';
    }

    if (savedStatus == 'Belum diminum' ||
        savedStatus == 'Belum dikonsumsi' ||
        savedStatus == 'Tidak tersedia') {
      return 'Belum dikonsumsi';
    }

    if (scheduledAt.isAfter(now)) {
      return 'Dijadwalkan';
    }

    return 'Belum dikonsumsi';
  }

  String getDisplayStatus(
    String? savedStatus,
    DateTime scheduledDateTime,
  ) {
    if (savedStatus == 'Sudah diminum' || savedStatus == 'Sudah dikonsumsi') {
      return 'Sudah dikonsumsi';
    }

    if (savedStatus == 'Belum diminum' ||
        savedStatus == 'Tidak tersedia' ||
        savedStatus == 'Belum dikonsumsi') {
      return 'Belum dikonsumsi';
    }

    if (scheduledDateTime.isAfter(DateTime.now())) {
      return 'Dijadwalkan';
    }

    return 'Belum dikonsumsi';
  }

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
    final start = selectedDate.subtract(
      const Duration(days: 3),
    );

    return List.generate(
      7,
      (index) => start.add(Duration(days: index)),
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
      schedules.where((s) => s.status == 'Sudah dikonsumsi').length;

  int get notTaken =>
      schedules.where((s) => s.status == 'Belum dikonsumsi').length;

  int get scheduled => schedules.where((s) => s.status == 'Dijadwalkan').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8F8FC),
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
          'Tracker Konsumsi Obat',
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
                'Catat obat yang pernah dikonsumsi dan pantau jadwal konsumsi obat Anda.',
                style: TextStyle(
                  fontSize: 12,
                  color: trackerGrey,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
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
              const Text(
                'Informasi Lainnya',
                style: TextStyle(
                  color: trackerDark,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              _buildInformationMenu(),
              const SizedBox(height: 18),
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
                    backgroundColor: Colors.white,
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
          children: [
            Expanded(
              child: Text(
                '${months[selectedDate.month - 1]} ${selectedDate.year}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: trackerDark,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                final today = DateUtils.dateOnly(DateTime.now());

                setState(() {
                  selectedDate = today;
                  visibleMonth = DateTime(
                    today.year,
                    today.month,
                  );
                });

                _loadMedicines();
              },
              child: const Text(
                'Hari Ini',
                style: TextStyle(color: trackerDark),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  selectedDate = selectedDate.subtract(
                    const Duration(days: 7),
                  );
                });
                _loadMedicines();
              },
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  selectedDate = selectedDate.add(
                    const Duration(days: 7),
                  );
                });
                _loadMedicines();
              },
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: List.generate(7, (index) {
            final date = weekDays[index];

            final selected = DateUtils.isSameDay(
              selectedDate,
              date,
            );

            final isToday = DateUtils.isSameDay(
              DateTime.now(),
              date,
            );

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedDate = date;
                    visibleMonth = DateTime(
                      date.year,
                      date.month,
                    );
                  });

                  _loadMedicines();
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 2,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? trackerBlue : Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: isToday && !selected
                          ? trackerBlue
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        weekdays[date.weekday - 1],
                        style: TextStyle(
                          fontSize: 10,
                          color: selected ? Colors.white : trackerMuted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : trackerDark,
                        ),
                      ),
                      const SizedBox(height: 6),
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
    final total = schedules.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Konsumsi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: trackerDark,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  Icons.check_circle,
                  'Sudah dikonsumsi',
                  completed,
                  trackerGreen,
                ),
              ),
              Expanded(
                child: _summaryItem(
                  Icons.remove_circle,
                  'Belum dikonsumsi',
                  notTaken,
                  trackerYellow,
                ),
              ),
              Expanded(
                child: _summaryItem(
                  Icons.access_time,
                  'Dijadwalkan',
                  scheduled,
                  trackerBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                if (completed > 0)
                  Expanded(
                    flex: completed,
                    child: Container(
                      height: 7,
                      color: trackerGreen,
                    ),
                  ),
                if (notTaken > 0)
                  Expanded(
                    flex: notTaken,
                    child: Container(
                      height: 7,
                      color: const Color(0xFFEBC45D),
                    ),
                  ),
                if (scheduled > 0)
                  Expanded(
                    flex: scheduled,
                    child: Container(
                      height: 7,
                      color: trackerBlue,
                    ),
                  ),
                if (total == 0)
                  Expanded(
                    child: Container(
                      height: 7,
                      color: trackerDivider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '$total jadwal konsumsi',
            style: const TextStyle(
              fontSize: 11,
              color: trackerMuted,
            ),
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
    final background = color == trackerGreen
        ? trackerGreenBg
        : color == trackerYellow
            ? trackerYellowBg
            : trackerBlueBg;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 5),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              color: color == trackerYellow ? const Color(0xFF8A6500) : color,
            ),
          ),
        ],
      ),
    );
  }

  // DAFTAR JADWAL

  Widget _buildScheduleCard(_MedicineSchedule schedule) {
    final isRecorded = schedule.intakeRecordId != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: _decoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
            child: InkWell(
              onTap: schedule.future ? null : () => _recordSchedule(schedule),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        schedule.time,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: trackerDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _statusChip(schedule),
                      const Spacer(),
                      const Icon(
                        Icons.chevron_right,
                        size: 21,
                        color: trackerGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _medicinePillIcon(schedule.status),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              schedule.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: trackerDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              schedule.dose,
                              style: const TextStyle(
                                fontSize: 10,
                                color: trackerMuted,
                              ),
                            ),
                            const SizedBox(height: 3),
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
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(
            height: 1,
            color: trackerDivider,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 11,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    schedule.future
                        ? 'Dapat dicatat mulai pukul ${schedule.time}.'
                        : isRecorded
                            ? 'Konsumsi telah dicatat.'
                            : 'Sudah dikonsumsi atau belum?',
                    style: const TextStyle(
                      fontSize: 11,
                      color: trackerMuted,
                    ),
                  ),
                ),
                if (!schedule.future)
                  SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => _recordSchedule(schedule),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: trackerBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                        ),
                      ),
                      child: Text(
                        isRecorded ? 'Ubah' : 'Catat',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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
    final status = schedule.status;

    final color = status == 'Sudah dikonsumsi'
        ? trackerGreen
        : status == 'Belum dikonsumsi'
            ? trackerYellow
            : trackerBlue;

    final background = status == 'Sudah dikonsumsi'
        ? const Color(0xFFE7F5ED)
        : status == 'Belum dikonsumsi'
            ? const Color(0xFFFFF4D6)
            : const Color(0xFFE7F3FC);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == 'Sudah dikonsumsi'
                ? Icons.check_circle
                : status == 'Belum dikonsumsi'
                    ? Icons.remove_circle
                    : Icons.access_time,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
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
    // KONDISI 1: Catatan sudah pernah dibuat.
    if (schedule.intakeRecordId != null) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        builder: (sheetContext) {
          return _buildRecordedIntakeSheet(
            context: sheetContext,
            name: schedule.name,
            time: schedule.time,
            status: schedule.status,
            recordedAt: schedule.recordedAt ?? DateTime.now(),
            dosage: schedule.dose,
            preparation: schedule.detail,

            // Perbarui catatan
            onUpdate: () async {
              Navigator.pop(sheetContext);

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
            },

            // Riwayat akan dihubungkan ke navigasi halaman riwayat.
            onHistory: () {
              Navigator.pop(sheetContext);
            },
          );
        },
      );

      return;
    }

    // KONDISI 2: Belum pernah ada catatan.
    final saved = await recordMedicineIntake(
      context: context,
      medicineId: schedule.medicineId,
      scheduleId: schedule.scheduleId,
      intakeRecordId: null,
      name: schedule.name,
      time: schedule.time,
      scheduledDate: selectedDate,
      dosage: schedule.dose,
      preparation: schedule.detail,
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
            'Riwayat Konsumsi Obat',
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
                  leading: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: trackerBlueBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.medication_outlined,
                      color: trackerBlue,
                      size: 17,
                    ),
                  ),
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
              status: _displayStatus(
                record?['status'] as String?,
                scheduledDateTime,
                now,
              ),
              barrierReason: barrierReason,
              barrierDate: barrierReason == null ? null : selectedDay,
              recordedAt: record?['recorded_at'] != null
                  ? DateTime.tryParse(
                      record!['recorded_at'].toString(),
                    )
                  : null,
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
    this.recordedAt,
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

  final DateTime? recordedAt;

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

Widget _medicinePillIcon(String status) {
  final color = status == 'Sudah dikonsumsi'
      ? trackerGreen
      : status == 'Belum dikonsumsi'
          ? const Color(0xFF967000)
          : trackerBlue;
  final background = status == 'Sudah dikonsumsi'
      ? trackerGreenBg
      : status == 'Belum dikonsumsi'
          ? trackerYellowBg
          : trackerBlueBg;

  return Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(
      Icons.medication_outlined,
      size: 18,
      color: color,
    ),
  );
}

Future<bool> recordMedicineIntake({
  required BuildContext context,
  required int medicineId,
  required int? scheduleId,
  required int? intakeRecordId,
  required String name,
  required String time,
  required DateTime scheduledDate,
  String dosage = '',
  String preparation = '',
}) async {
  final result = await showModalBottomSheet<String>(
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
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D7DA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 5),

              // Header
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Catat Minum Obat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: trackerDark,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(
                      Icons.close,
                      size: 21,
                      color: trackerDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 5),

              // Informasi obat dengan ikon kapsul sesuai desain Tracker.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: trackerDivider),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _medicinePillIcon('Dijadwalkan'),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${DateUtils.isSameDay(scheduledDate, DateTime.now()) ? 'Hari ini' : '${scheduledDate.day}/${scheduledDate.month}/${scheduledDate.year}'} · $time',
                            style: const TextStyle(
                              fontSize: 12,
                              color: trackerGrey,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: trackerDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preparation.isNotEmpty
                                ? preparation
                                : 'Detail obat dan sediaan',
                            style: const TextStyle(
                              fontSize: 11,
                              color: trackerMuted,
                            ),
                          ),
                          if (dosage.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              dosage,
                              style: const TextStyle(
                                fontSize: 12,
                                color: trackerDark,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Pertanyaan
              const Text(
                'Apakah obat sudah diminum?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: trackerDark,
                ),
              ),

              const SizedBox(height: 8),

              // Pilihan status
              Row(
                children: [
                  Expanded(
                    child: _recordOption(
                      sheetContext,
                      'Sudah diminum',
                      Icons.check_circle_outline,
                      trackerGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _recordOption(
                      sheetContext,
                      'Belum diminum',
                      Icons.remove_circle_outline,
                      trackerGrey,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 7),

              // Keterangan
              const Text(
                'Jika belum diminum, Anda bisa memilih kendalanya pada langkah berikutnya.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  color: trackerMuted,
                ),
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

    if (context.mounted && selectedReason != null) {
      await _showBarrierSupportSheet(
        context: context,
        reason: selectedReason,
        medicineName: name,
        time: time,
        scheduledDate: scheduledDay,
        dosage: dosage,
        preparation: preparation,
      );
    } else if (context.mounted) {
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

Future<void> _showBarrierSupportSheet({
  required BuildContext context,
  required String reason,
  required String medicineName,
  required String time,
  required DateTime scheduledDate,
  required String dosage,
  required String preparation,
}) async {
  final support = _barrierSupportContent[reason];
  if (support == null || !context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D7DA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Dukungan untuk Anda',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: trackerDark,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close, size: 21, color: trackerDark),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              _supportMedicineCard(
                medicineName: medicineName,
                time: time,
                scheduledDate: scheduledDate,
                dosage: dosage,
                preparation: preparation,
              ),
              const SizedBox(height: 5),
              Text(
                support.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: trackerDark,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                support.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: trackerMuted,
                ),
              ),
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: trackerBlueBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: trackerBlue,
                      size: 19,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Belum dikonsumsi · $reason. Catatan tersimpan.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: trackerDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: trackerDivider),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    if (support.informationTitle != null) {
                      _showBarrierInformation(
                        context: context,
                        reason: reason,
                      );
                    } else if (reason == 'Lupa') {
                      _showReminderTimePicker(context);
                    } else {
                      _showIntakeMessage(
                          context, 'Catatan konsumsi tetap tersimpan.');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: trackerBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    support.actionLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(
                    support.secondaryLabel,
                    style: const TextStyle(
                      color: trackerBlue,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _supportMedicineCard({
  required String medicineName,
  required String time,
  required DateTime scheduledDate,
  required String dosage,
  required String preparation,
}) {
  final dateLabel = DateUtils.isSameDay(scheduledDate, DateTime.now())
      ? 'Hari ini'
      : '${scheduledDate.day}/${scheduledDate.month}/${scheduledDate.year}';

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: trackerDivider),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        _medicinePillIcon('Dijadwalkan'),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$dateLabel · $time',
                style: const TextStyle(fontSize: 12, color: trackerGrey),
              ),
              const SizedBox(height: 3),
              Text(
                medicineName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: trackerDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                preparation.isNotEmpty
                    ? preparation
                    : 'Detail obat dan sediaan',
                style: const TextStyle(fontSize: 11, color: trackerMuted),
              ),
              if (dosage.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  dosage,
                  style: const TextStyle(fontSize: 12, color: trackerDark),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _BarrierSupportContent {
  const _BarrierSupportContent({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.secondaryLabel,
    this.informationTitle,
    this.informationBody,
  });

  final String title;
  final String description;
  final String actionLabel;
  final String secondaryLabel;
  final String? informationTitle;
  final String? informationBody;
}

const Map<String, _BarrierSupportContent> _barrierSupportContent = {
  'Lupa': _BarrierSupportContent(
    title: 'Sesuaikan pengingat dengan rutinitas',
    description: 'Atur waktu notifikasi tanpa mengubah jadwal minum obat.',
    actionLabel: 'Atur Pengingat',
    secondaryLabel: 'Nanti saja',
  ),
  'Khawatir atau mengalami efek samping': _BarrierSupportContent(
    title: 'Bicarakan kekhawatiran tentang efek samping',
    description:
        'Kenali informasi obat dan catat hal yang ingin Anda konsultasikan dengan tenaga kesehatan.',
    actionLabel: 'Lihat Informasi Efek Samping',
    secondaryLabel: 'Nanti saja',
    informationTitle: 'Membicarakan efek samping',
    informationBody:
        'Jika mengalami keluhan setelah menggunakan obat, catat gejala, kapan mulai dirasakan, dan sampaikan kepada dokter atau apoteker. Jangan menghentikan atau mengubah dosis obat tanpa berkonsultasi, kecuali jika mengalami tanda reaksi berat yang memerlukan pertolongan medis segera.',
  ),
  'Merasa obat tidak diperlukan': _BarrierSupportContent(
    title: 'Kenali tujuan pengobatan',
    description:
        'Memahami tujuan obat dapat membantu Anda berdiskusi tentang manfaat pengobatan.',
    actionLabel: 'Pelajari Lebih Lanjut',
    secondaryLabel: 'Nanti saja',
    informationTitle: 'Memahami tujuan pengobatan',
    informationBody:
        'Setiap obat memiliki tujuan penggunaan yang berbeda. Tanyakan kepada dokter atau apoteker mengenai manfaat, lama penggunaan, dan risiko jika obat dihentikan. Jangan menghentikan pengobatan yang diresepkan tanpa berkonsultasi.',
  ),
  'Kurang memahami cara minum obat': _BarrierSupportContent(
    title: 'Temukan petunjuk penggunaan obat',
    description:
        'Periksa kembali aturan pakai, dosis, dan waktu penggunaan obat.',
    actionLabel: 'Lihat Informasi Obat',
    secondaryLabel: 'Nanti saja',
    informationTitle: 'Membaca petunjuk obat',
    informationBody:
        'Periksa nama obat, dosis, frekuensi, waktu penggunaan, dan petunjuk sebelum atau sesudah makan pada etiket atau kemasan. Jika ada bagian yang belum jelas, mintalah penjelasan dokter atau apoteker sebelum menggunakan obat.',
  ),
  'Merasa sudah membaik': _BarrierSupportContent(
    title: 'Diskusikan saat Anda merasa membaik',
    description:
        'Kondisi yang membaik belum tentu berarti pengobatan sudah boleh dihentikan.',
    actionLabel: 'Pelajari Lebih Lanjut',
    secondaryLabel: 'Nanti saja',
    informationTitle: 'Merasa lebih baik saat menjalani pengobatan',
    informationBody:
        'Tetap ikuti aturan penggunaan obat sesuai anjuran. Beberapa pengobatan perlu diselesaikan meskipun gejala sudah berkurang. Diskusikan dengan dokter atau apoteker sebelum menghentikan atau mengubah dosis.',
  ),
  'Obat tidak tersedia atau sulit diperoleh': _BarrierSupportContent(
    title: 'Cari bantuan untuk memperoleh obat',
    description:
        'Jika obat sulit diperoleh, tenaga kesehatan atau fasilitas pelayanan kesehatan dapat membantu menjelaskan pilihan yang sesuai.',
    actionLabel: 'Lihat Informasi Akses Obat',
    secondaryLabel: 'Nanti saja',
    informationTitle: 'Mencari informasi akses obat',
    informationBody:
        'Hubungi fasilitas kesehatan, apotek, atau tenaga kesehatan yang memberikan resep untuk menanyakan ketersediaan obat dan alternatif yang sesuai. Jangan mengganti jenis atau dosis obat sendiri.',
  ),
  'Alasan lainnya': _BarrierSupportContent(
    title: 'Terima kasih sudah mencatat',
    description:
        'Catatan ini membantu Anda memantau konsumsi obat dan mengenali kendala selama pengobatan.',
    actionLabel: 'Selesai',
    secondaryLabel: 'Tutup',
  ),
};

Future<void> _showBarrierInformation({
  required BuildContext context,
  required String reason,
}) async {
  final support = _barrierSupportContent[reason];
  if (support == null || support.informationTitle == null || !context.mounted)
    return;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D7DA),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Informasi Pengobatan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: trackerDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close, color: trackerDark),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              support.informationTitle!,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: trackerDark,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: trackerBlueBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                support.informationBody!,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: trackerDark,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(sheetContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: trackerBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                child: const Text('Kembali ke Tracker'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showReminderTimePicker(BuildContext context) async {
  if (!context.mounted) return;
  final selectedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.now(),
    helpText: 'Pilih waktu pengingat',
    cancelText: 'Batal',
    confirmText: 'Pilih',
  );
  if (!context.mounted || selectedTime == null) return;

  // TODO: Hubungkan selectedTime ke penyimpanan preferensi dan
  // NotificationService tanpa mengubah jadwal konsumsi obat.
  _showIntakeMessage(
    context,
    'Waktu pengingat ${selectedTime.format(context)} dipilih. Pengaturan notifikasi perlu dihubungkan ke layanan pengingat.',
  );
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
                'Apa yang membuat Anda belum mengonsumsi obat?',
                style: TextStyle(
                  color: trackerDark,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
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
  String label,
  IconData icon,
  Color color,
) {
  return InkWell(
    onTap: () => Navigator.pop(context, label),
    borderRadius: BorderRadius.circular(15),
    child: Container(
      height: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFD1D7DA),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 30,
            color: color,
          ),
          const SizedBox(height: 9),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: trackerDark,
            ),
          ),
        ],
      ),
    ),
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

Widget _buildRecordedIntakeSheet({
  required BuildContext context,
  required String name,
  required String time,
  required String status,
  required DateTime recordedAt,
  required String dosage,
  required String preparation,
  required VoidCallback onUpdate,
  required VoidCallback onHistory,
}) {
  final isTaken = status == 'Sudah diminum' || status == 'Sudah dikonsumsi';

  final statusColor = isTaken ? trackerGreen : trackerYellow;

  final statusBackground = isTaken ? trackerGreenBg : trackerYellowBg;

  return SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D7DA),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          const SizedBox(height: 5),

          // Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Catat Minum Obat',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: trackerDark,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.close,
                  size: 21,
                  color: trackerDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          // Informasi obat: ikon, nama, sediaan, dan dosis.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: trackerDivider),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _medicinePillIcon(
                    isTaken ? 'Sudah dikonsumsi' : 'Belum dikonsumsi'),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DateUtils.isSameDay(recordedAt, DateTime.now()) ? 'Hari ini' : '${recordedAt.day}/${recordedAt.month}/${recordedAt.year}'} · $time',
                        style: const TextStyle(
                          fontSize: 12,
                          color: trackerGrey,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: trackerDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        preparation,
                        style: const TextStyle(
                          fontSize: 11,
                          color: trackerMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dosage,
                        style: const TextStyle(
                          fontSize: 12,
                          color: trackerDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Status konsumsi
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status saat ini',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: trackerDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isTaken
                          ? Icons.check_circle_outline
                          : Icons.remove_circle_outline,
                      size: 15,
                      color: statusColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isTaken ? 'Sudah dikonsumsi' : 'Belum dikonsumsi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 5),

          // Waktu pelaporan
          Text(
            'Dilaporkan ${recordedAt.day} ${_monthName(recordedAt.month)}, '
            '${recordedAt.hour.toString().padLeft(2, '0')}.'
            '${recordedAt.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontSize: 12,
              color: trackerMuted,
            ),
          ),

          const SizedBox(height: 12),

          const Divider(
            height: 1,
            color: trackerDivider,
          ),

          const SizedBox(height: 12),

          // Perbarui catatan
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: onUpdate,
              style: OutlinedButton.styleFrom(
                foregroundColor: trackerBlue,
                side: const BorderSide(
                  color: trackerBlue,
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                padding: EdgeInsets.zero,
              ),
              child: const Text(
                'Perbarui Catatan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          const SizedBox(height: 5),

          // Lihat riwayat
          Center(
            child: TextButton.icon(
              onPressed: onHistory,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(
                Icons.history,
                size: 19,
                color: trackerBlue,
              ),
              label: const Text(
                'Lihat Riwayat',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: trackerBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String _monthName(int month) {
  const months = [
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

  return months[month - 1];
}
