import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'models/medicine_model.dart';

const Color weeklyBlue = Color(0xFF399BE8);
const Color weeklyDark = Color(0xFF35464B);
const Color weeklyGrey = Color(0xFF929B9E);
const Color weeklyBorder = Color(0xFFE9EDF0);

class WeeklySummaryPage extends StatefulWidget {
  final List<MedicineModel> medicines;
  final DateTime weekStart;

  const WeeklySummaryPage({
    super.key,
    required this.medicines,
    required this.weekStart,
  });

  @override
  State<WeeklySummaryPage> createState() => _WeeklySummaryPageState();
}

class _WeeklySummaryPageState extends State<WeeklySummaryPage> {
  late DateTime currentWeekStart;

  // Catatan konsumsi dari SQLite.
  Map<String, Map<String, Object?>> intakeRecords = {};

// Riwayat kendala dari SQLite.
  List<Map<String, Object?>> barrierRecords = [];

  bool isLoadingRecords = true;
  String? recordsError;

  int _loadRequestId = 0;

  String selectedAction = 'Atur pengingat';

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

  static const List<(String, String)> actionOptions = [
    (
      'Atur pengingat',
      'Tinjau waktu pengingat. Jadwal minum obat tidak berubah.',
    ),
    (
      'Pertahankan jadwal',
      'Pengingat dan jadwal tetap seperti sekarang.',
    ),
    (
      'Pelajari tentang obat',
      'Buka informasi obat yang tersedia.',
    ),
    (
      'Cari informasi ketersediaan obat',
      'Baca arahan umum bila obat sulit didapat.',
    ),
  ];

  @override
  void initState() {
    super.initState();

    final date = DateUtils.dateOnly(widget.weekStart);

    currentWeekStart = date.subtract(
      Duration(days: date.weekday - 1),
    );

    _loadWeekRecords();
  }

  DateTime get weekEnd => currentWeekStart.add(const Duration(days: 6));

// FORMAT TANGGAL SQLITE
  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

// FORMAT JAM OBAT
  String _formatScheduleTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}.'
        '${time.minute.toString().padLeft(2, '0')}';
  }

// MEMUAT DATA DARI SQLITE
  Future<void> _loadWeekRecords() async {
    final requestId = ++_loadRequestId;

    // Simpan periode agar tidak berubah saat proses async berjalan.
    final startDate = currentWeekStart;
    final endDate = weekEnd;

    setState(() {
      isLoadingRecords = true;
      recordsError = null;
      intakeRecords = {};
      barrierRecords = [];
    });

    try {
      final records = await DatabaseHelper.instance.getIntakeRecords(
        startDate: startDate,
        endDate: endDate,
      );

      final barriers = await DatabaseHelper.instance.getBarrierRecords(
        startDate: startDate,
        endDate: endDate,
      );

      if (!mounted || requestId != _loadRequestId) return;

      final loadedRecords = <String, Map<String, Object?>>{};

      for (final record in records) {
        final medicineId = (record['medicine_id'] as num?)?.toInt();

        final date = record['scheduled_date'];
        final time = record['scheduled_time'];

        if (medicineId == null || date is! String || time is! String) {
          continue;
        }

        final key = '$date|$medicineId|$time';

        // Pertahankan catatan terbaru jika terdapat duplikasi.
        if (!loadedRecords.containsKey(key)) {
          loadedRecords[key] = record;
        }
      }

      setState(() {
        intakeRecords = loadedRecords;
        barrierRecords = barriers;
        isLoadingRecords = false;
      });
    } catch (e) {
      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        isLoadingRecords = false;
        recordsError = e.toString();
      });
    }
  }

// FORMAT PERIODE MINGGU
  String _formatWeek() {
    final start = currentWeekStart;
    final end = weekEnd;

    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} '
          '${months[start.month - 1]} ${start.year}';
    }

    if (start.year == end.year) {
      return '${start.day} ${months[start.month - 1]} – '
          '${end.day} ${months[end.month - 1]} ${end.year}';
    }

    return '${start.day} ${months[start.month - 1]} ${start.year} – '
        '${end.day} ${months[end.month - 1]} ${end.year}';
  }

  // PERIODE OBAT

  bool _isActiveOn(
    MedicineModel medicine,
    DateTime date,
  ) {
    final day = DateUtils.dateOnly(date);

    if (medicine.startDate != null) {
      final start = DateUtils.dateOnly(
        medicine.startDate!,
      );

      if (day.isBefore(start)) return false;
    }

    if (!medicine.ongoing && medicine.endDate != null) {
      final end = DateUtils.dateOnly(
        medicine.endDate!,
      );

      if (day.isAfter(end)) return false;
    }

    return true;
  }

  // PERHITUNGAN JADWAL

  Map<String, int> _calculateSummary() {
    final counts = <String, int>{
      'taken': 0,
      'notTaken': 0,
      'unavailable': 0,
      'unrecorded': 0,
    };

    final now = DateTime.now();

    for (int day = 0; day < 7; day++) {
      final date = currentWeekStart.add(
        Duration(days: day),
      );

      for (final medicine in widget.medicines) {
        if (medicine.id == null) continue;

        if (!_isActiveOn(medicine, date)) continue;

        for (final time in medicine.schedules) {
          final scheduledAt = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );

          // Jadwal mendatang tidak dihitung.
          if (scheduledAt.isAfter(now)) continue;

          final key = '${_dateKey(date)}|'
              '${medicine.id}|'
              '${_formatScheduleTime(time)}';

          final record = intakeRecords[key];

          final status = record?['status'] as String?;

          switch (status) {
            case 'Sudah diminum':
              counts['taken'] = counts['taken']! + 1;
              break;

            case 'Belum diminum':
              counts['notTaken'] = counts['notTaken']! + 1;
              break;

            case 'Tidak tersedia':
              counts['unavailable'] = counts['unavailable']! + 1;
              break;

            default:
              counts['unrecorded'] = counts['unrecorded']! + 1;
          }
        }
      }
    }

    return counts;
  }

  int _totalSchedules(Map<String, int> counts) {
    return counts.values.fold<int>(
      0,
      (total, value) => total + value,
    );
  }

  // NAVIGASI MINGGU

  void _changeWeek(int direction) {
    setState(() {
      currentWeekStart = currentWeekStart.add(
        Duration(days: direction * 7),
      );
    });

    _loadWeekRecords();
  }

  // HEADER PERIODE

  Widget _buildWeekHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () => _changeWeek(-1),
          icon: const Icon(Icons.chevron_left),
          color: weeklyDark,
        ),
        Expanded(
          child: Center(
            child: Text(
              _formatWeek(),
              style: const TextStyle(
                color: weeklyDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: () => _changeWeek(1),
          icon: const Icon(Icons.chevron_right),
          color: weeklyDark,
        ),
      ],
    );
  }

  // KARTU RINGKASAN

  Widget _buildSummaryCard(
    Map<String, int> counts,
  ) {
    final total = _totalSchedules(counts);

    final taken = counts['taken']!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: weeklyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$taken',
                style: const TextStyle(
                  color: weeklyDark,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                ' dari $total',
                style: const TextStyle(
                  color: weeklyGrey,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'jadwal tercatat sudah diminum',
            style: TextStyle(
              color: weeklyDark,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Berdasarkan catatan yang Anda laporkan',
            style: TextStyle(
              color: weeklyGrey,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 15),
          _buildProgressBar(counts, total),
          const SizedBox(height: 15),
          _buildCountGrid(counts),
        ],
      ),
    );
  }

  // PROGRESS BAR

  Widget _buildProgressBar(
    Map<String, int> counts,
    int total,
  ) {
    if (total == 0) {
      return Container(
        height: 10,
        decoration: BoxDecoration(
          color: const Color(0xFFECEFF1),
          borderRadius: BorderRadius.circular(20),
        ),
      );
    }

    final segments = <(int, Color)>[
      (counts['taken']!, Colors.green),
      (counts['notTaken']!, weeklyGrey),
      (counts['unavailable']!, Colors.orange),
      (counts['unrecorded']!, const Color(0xFFDCE1E5)),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: segments.where((item) => item.$1 > 0).map((item) {
          return Expanded(
            flex: item.$1,
            child: Container(
              height: 10,
              color: item.$2,
            ),
          );
        }).toList(),
      ),
    );
  }

  // JUMLAH STATUS

  Widget _buildCountGrid(
    Map<String, int> counts,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _countItem(
                Icons.check_circle_outline,
                Colors.green,
                'Sudah diminum',
                counts['taken']!,
              ),
            ),
            Expanded(
              child: _countItem(
                Icons.remove_circle_outline,
                weeklyGrey,
                'Belum diminum',
                counts['notTaken']!,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _countItem(
                Icons.warning_amber_outlined,
                Colors.orange,
                'Tidak tersedia',
                counts['unavailable']!,
              ),
            ),
            Expanded(
              child: _countItem(
                Icons.radio_button_unchecked,
                weeklyGrey,
                'Belum dicatat',
                counts['unrecorded']!,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatBarrierDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return '-';

    return '${date.day} ${months[date.month - 1]}';
  }

  Widget _countItem(
    IconData icon,
    Color color,
    String label,
    int count,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: weeklyDark,
              fontSize: 10,
            ),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            color: weeklyDark,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // INFORMASI RINGKASAN

  Widget _buildInformation(
    Map<String, int> counts,
  ) {
    final total = _totalSchedules(counts);

    String message;

    if (total == 0) {
      message = 'Belum ada jadwal yang perlu dilaporkan '
          'pada periode ini.';
    } else if (counts['unrecorded'] == 0) {
      message = 'Seluruh jadwal yang telah jatuh tempo '
          'sudah memiliki catatan.';
    } else {
      message = 'Masih ada ${counts['unrecorded']} jadwal '
          'yang belum dicatat.';
    }

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E9),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: Colors.orange,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: weeklyDark,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // KENDALA YANG DILAPORKAN

  Widget _buildBarrierCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: weeklyBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kendala yang Anda laporkan',
            style: TextStyle(
              color: weeklyDark,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (isLoadingRecords)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (recordsError != null)
            Text(
              'Gagal memuat kendala: $recordsError',
              style: const TextStyle(
                color: Colors.red,
                fontSize: 11,
              ),
            )
          else if (barrierRecords.isEmpty)
            const Text(
              'Belum ada kendala yang dilaporkan pada periode ini.',
              style: TextStyle(
                color: weeklyGrey,
                fontSize: 11,
                height: 1.5,
              ),
            )
          else
            ...barrierRecords.map((record) {
              final reason = record['reason']?.toString() ?? '-';

              final medicineName = record['medicine_name']?.toString() ?? '-';

              final date = _formatBarrierDate(record['barrier_date']);

              final time = record['scheduled_time']?.toString() ?? '';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E9),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reason,
                      style: const TextStyle(
                        color: weeklyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$medicineName · $date${time.isEmpty ? '' : ' · $time'}',
                      style: const TextStyle(
                        color: weeklyGrey,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // UCAPAN TERIMA KASIH

  Widget _buildThankYou() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F5F0),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.volunteer_activism_outlined,
            color: Color(0xFF138568),
            size: 26,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Terima kasih sudah mencatat perkembangan Anda.',
              style: TextStyle(
                color: weeklyDark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PILIHAN MINGGU DEPAN

  Widget _buildActionOptions() {
    return Column(
      children: actionOptions.map((option) {
        final selected = selectedAction == option.$1;

        return GestureDetector(
          onTap: () {
            setState(() {
              selectedAction = option.$1;
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFEAF3FF) : Colors.white,
              border: Border.all(
                color: selected ? weeklyBlue : weeklyBorder,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.$1,
                        style: const TextStyle(
                          color: weeklyDark,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        option.$2,
                        style: const TextStyle(
                          color: weeklyGrey,
                          fontSize: 10,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? weeklyBlue : weeklyGrey,
                  size: 21,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // SIMPAN PILIHAN

  void _saveChoice() {
    Navigator.pop(context, selectedAction);
  }

  @override
  Widget build(BuildContext context) {
    final counts = _calculateSummary();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: weeklyDark,
          ),
        ),
        title: const Text(
          'Ringkasan Mingguan',
          style: TextStyle(
            color: weeklyDark,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(15, 8, 15, 20),
          children: [
            _buildWeekHeader(),
            if (isLoadingRecords)
              const LinearProgressIndicator(
                minHeight: 2,
              ),
            if (recordsError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Gagal memuat data: $recordsError',
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                  ),
                ),
              ),
            const SizedBox(height: 15),
            _buildSummaryCard(counts),
            const SizedBox(height: 12),
            _buildInformation(counts),
            const SizedBox(height: 15),
            _buildBarrierCard(),
            const SizedBox(height: 14),
            _buildThankYou(),
            const SizedBox(height: 24),
            const Text(
              'Apa yang ingin Anda perbaiki minggu depan?',
              style: TextStyle(
                color: weeklyDark,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 13),
            _buildActionOptions(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: weeklyBorder),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 47,
                child: ElevatedButton(
                  onPressed: _saveChoice,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: weeklyBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Simpan Pilihan',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Lewati',
                  style: TextStyle(
                    color: weeklyBlue,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
