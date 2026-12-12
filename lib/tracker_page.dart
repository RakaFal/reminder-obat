import 'package:flutter/material.dart';
import 'database/database_helper.dart';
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
  int selectedDay = 2;

  DateTime get _selectedCalendarDate {
    return DateTime(
      2026,
      11,
      int.parse(days[selectedDay].$2),
    );
  }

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

  final List<(String, String)> days = [
    ('Sen', '16'),
    ('Sel', '17'),
    ('Rab', '18'),
    ('Kam', '19'),
    ('Jum', '20'),
    ('Sab', '21'),
    ('Min', '22'),
  ];

  final List<_MedicineSchedule> schedules = [
    _MedicineSchedule(
      time: '01.04',
      name: 'hihu',
      dose: '500',
      detail: '3 semprotan · hmm',
    ),
    _MedicineSchedule(
      time: '03.12',
      name: 'hihu',
      dose: '500',
      detail: '3 semprotan · hmm',
    ),
    _MedicineSchedule(
      time: '04.03',
      name: 'hihu',
      dose: '500',
      detail: '3 semprotan · hmm',
    ),
    _MedicineSchedule(
      time: '05.12',
      name: 'hihu',
      dose: '500',
      detail: '3 semprotan · hmm',
    ),
    _MedicineSchedule(
      time: '08.00',
      name: 'Obat Contoh A',
      dose: '500 mg · Tablet',
      detail: '1 tablet · Sesudah makan',
    ),
    _MedicineSchedule(
      time: '12.00',
      name: 'Obat Contoh B',
      dose: '250 mg · Kapsul',
      detail: '1 kapsul · Sebelum makan',
    ),
    _MedicineSchedule(
      time: '20.00',
      name: 'Obat Contoh A',
      dose: '500 mg · Tablet',
      detail: '1 tablet · Sesudah makan',
      future: true,
    ),
    _MedicineSchedule(
      time: '21.00',
      name: 'Obat Contoh C',
      dose: 'Sirup',
      detail: '1 sendok takar · Sesuai petunjuk tenaga kesehatan',
      future: true,
    ),
    _MedicineSchedule(
      time: '21.54',
      name: 'hihu',
      dose: '500',
      detail: '3 semprotan · hmm',
      future: true,
    ),
  ];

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
                'Tanggal dipilih, ${days[selectedDay].$2} November 2026',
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () {
                _showMessage('Kalender bulan sebelumnya.');
              },
              icon: const Icon(Icons.chevron_left),
              color: trackerGrey,
            ),
            const Text(
              'November 2026',
              style: TextStyle(
                fontSize: 12,
                color: trackerDark,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              onPressed: () {
                _showMessage('Kalender bulan berikutnya.');
              },
              icon: const Icon(Icons.chevron_right),
              color: trackerGrey,
            ),
          ],
        ),
        Row(
          children: List.generate(days.length, (index) {
            final selected = selectedDay == index;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedDay = index;
                  });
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
                        days[index].$1,
                        style: TextStyle(
                          fontSize: 10,
                          color: selected ? Colors.white : trackerGrey,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        days[index].$2,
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
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (context) {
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
                  '${schedule.name} · ${schedule.time}',
                  style: const TextStyle(
                    color: trackerGrey,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 15),
                _recordOption(
                  context,
                  'Sudah diminum',
                  Icons.check_circle_outline,
                  Colors.green,
                ),
                _recordOption(
                  context,
                  'Belum diminum',
                  Icons.remove_circle_outline,
                  Colors.orange,
                ),
                _recordOption(
                  context,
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

    if (result == null || !mounted) return;

    String? selectedReason;

    if (result == 'Belum diminum') {
      selectedReason = await _chooseBarrierReason();

      if (selectedReason == null || !mounted) return;
    }

    if (result == 'Tidak tersedia') {
      selectedReason = 'Obat tidak tersedia atau sulit diperoleh';
    }

    setState(() {
      schedule.status = result;
      schedule.barrierReason = selectedReason;

      schedule.barrierDate =
          selectedReason == null ? null : _selectedCalendarDate;
    });
  }

  Future<String?> _chooseBarrierReason() async {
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

  void _openBarrierPattern() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BarrierPatternPage(
          reports: _buildBarrierReports(),
          referenceDate: _selectedCalendarDate,
        ),
      ),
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
    return ListTile(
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
              ListTile(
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

  void _openMedicineDetail(_MedicineItem medicine) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedicineDetailPage(
          medicine: medicine.data,
        ),
      ),
    );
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
      // Periksa obat yang sudah tersimpan di database.
      final storedMedicines = await DatabaseHelper.instance.getAllMedicines();

      final alreadyExists = storedMedicines.any(
        (medicine) => medicine.name.toLowerCase() == result.name.toLowerCase(),
      );

      if (alreadyExists) {
        _showMessage('Obat tersebut sudah ada dalam daftar.');
        return;
      }

      // Simpan obat beserta jadwal ke SQLite.
      final medicineId = await DatabaseHelper.instance.insertMedicine(result);

      // Tambahkan ID SQLite ke model.
      final savedMedicine = result.copyWith(id: medicineId);

      if (!mounted) return;

      // Perbarui tampilan Tracker.
      setState(() {
        medicines.add(
          _MedicineItem(
            name: savedMedicine.name,
            schedule: '${savedMedicine.doseSummary} · '
                '${savedMedicine.scheduleSummary}',
            data: savedMedicine,
          ),
        );

        for (final time in savedMedicine.schedules) {
          schedules.add(
            _MedicineSchedule(
              time: _formatMedicineTime(time),
              name: savedMedicine.name,
              dose: savedMedicine.strength.isEmpty
                  ? savedMedicine.doseSummary
                  : savedMedicine.strength,
              detail: '${savedMedicine.doseSummary} · '
                  '${savedMedicine.rule}',
            ),
          );
        }

        schedules.sort(
          (a, b) => _timeToMinutes(a.time).compareTo(
            _timeToMinutes(b.time),
          ),
        );
      });

      _showMessage('Obat berhasil disimpan.');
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
    required this.time,
    required this.name,
    required this.dose,
    required this.detail,
    this.future = false,
  });

  final String time;
  final String name;
  final String dose;
  final String detail;
  final bool future;

  String status = 'Belum dicatat';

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
