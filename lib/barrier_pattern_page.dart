import 'package:flutter/material.dart';
import 'database/database_helper.dart';

const Color barrierBlue = Color(0xFF399BE8);
const Color barrierDark = Color(0xFF35464B);
const Color barrierGrey = Color(0xFF849094);
const Color barrierBorder = Color(0xFFE5EAED);
const Color barrierPaleBlue = Color(0xFFE8F4FF);
const Color barrierAmber = Color(0xFFD99A20);

class BarrierReport {
  const BarrierReport({
    required this.reason,
    required this.date,
    required this.medicineName,
    required this.time,
  });

  final String reason;
  final DateTime date;
  final String medicineName;
  final String time;
}

class BarrierPatternPage extends StatefulWidget {
  const BarrierPatternPage({
    super.key,
    required this.referenceDate,
    this.reports = const [],
  });

  final DateTime referenceDate;
  final List<BarrierReport> reports;

  @override
  State<BarrierPatternPage> createState() => _BarrierPatternPageState();
}

class _BarrierPatternPageState extends State<BarrierPatternPage> {
  bool isMonthly = false;
  late DateTime _periodAnchor;

  List<Map<String, Object?>> barrierRecords = [];

  bool isLoadingRecords = true;
  String? recordsError;

  int _loadRequestId = 0;

  static const List<String> reasons = [
    'Lupa',
    'Khawatir atau mengalami efek samping',
    'Merasa obat tidak diperlukan',
    'Kurang memahami cara minum obat',
    'Merasa sudah membaik',
    'Obat tidak tersedia atau sulit diperoleh',
    'Alasan lainnya',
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

  @override
  void initState() {
    super.initState();
    _periodAnchor = DateUtils.dateOnly(widget.referenceDate);
    _loadBarrierRecords();
  }

  DateTime get periodEnd {
    if (!isMonthly) return DateUtils.dateOnly(_periodAnchor);

    final isCurrentMonth = _periodAnchor.year == widget.referenceDate.year &&
        _periodAnchor.month == widget.referenceDate.month;

    if (isCurrentMonth) return DateUtils.dateOnly(widget.referenceDate);

    return DateTime(
      _periodAnchor.year,
      _periodAnchor.month + 1,
      0,
    );
  }

  bool get _canMoveForward {
    if (isMonthly) {
      final nextMonth = DateTime(_periodAnchor.year, _periodAnchor.month + 1);
      final currentMonth = DateTime(
        widget.referenceDate.year,
        widget.referenceDate.month,
      );
      return !nextMonth.isAfter(currentMonth);
    }

    return _periodAnchor.isBefore(DateUtils.dateOnly(widget.referenceDate));
  }

  void _shiftPeriod(int direction) {
    if (direction > 0 && !_canMoveForward) return;

    setState(() {
      if (isMonthly) {
        _periodAnchor = DateTime(
          _periodAnchor.year,
          _periodAnchor.month + direction,
          1,
        );
      } else {
        _periodAnchor = _periodAnchor.add(
          Duration(days: 14 * direction),
        );
        if (_periodAnchor.isAfter(widget.referenceDate)) {
          _periodAnchor = DateUtils.dateOnly(widget.referenceDate);
        }
      }
    });

    _loadBarrierRecords();
  }

  Future<void> _loadBarrierRecords() async {
    final requestId = ++_loadRequestId;

    final start = periodStart;
    final end = periodEnd;

    setState(() {
      isLoadingRecords = true;
      recordsError = null;
    });

    try {
      final records = await DatabaseHelper.instance.getBarrierRecords(
        startDate: start,
        endDate: end,
      );

      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        barrierRecords = records;
        isLoadingRecords = false;
      });
    } catch (e) {
      if (!mounted || requestId != _loadRequestId) return;

      setState(() {
        recordsError = e.toString();
        isLoadingRecords = false;
      });
    }
  }

  DateTime get periodStart {
    if (isMonthly) {
      return DateTime(periodEnd.year, periodEnd.month, 1);
    }

    return periodEnd.subtract(const Duration(days: 13));
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _periodLabel() {
    final start = periodStart;
    final end = periodEnd;

    if (isMonthly) {
      return '${months[end.month - 1]} ${end.year}';
    }

    return '${_formatDate(start)} – ${_formatDate(end)}';
  }

  String get _periodDescription =>
      isMonthly ? 'bulan ini' : '2 minggu terakhir';

  Map<String, int> _counts() {
    final counts = <String, int>{
      for (final reason in reasons) reason: 0,
    };

    for (final record in barrierRecords) {
      final reason = record['reason']?.toString();

      if (reason == null || reason.trim().isEmpty) {
        continue;
      }

      counts[reason] = (counts[reason] ?? 0) + 1;
    }

    return counts;
  }

  String? _mostFrequentReason(
    Map<String, int> counts,
  ) {
    if (counts.isEmpty) return null;

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sorted.first.value == 0) return null;

    return sorted.first.key;
  }

  // PILIHAN PERIODE

  Widget _periodSelector() {
    void changePeriod(bool monthly) {
      if (isMonthly == monthly) return;

      setState(() {
        isMonthly = monthly;
      });

      _loadBarrierRecords();
    }

    return Row(
      children: [
        Expanded(
          child: _periodChip(
            '2 Minggu Terakhir',
            !isMonthly,
            () => changePeriod(false),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _periodChip(
            'Per Bulan',
            isMonthly,
            () => changePeriod(true),
          ),
        ),
      ],
    );
  }

  Widget _periodChip(
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 7,
        ),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white,
          border: Border.all(
            color: selected ? barrierBlue : barrierBorder,
          ),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? barrierBlue : barrierDark,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  // KARTU RINGKASAN

  Widget _summaryCard(
    int total,
    String? mostFrequent,
  ) {
    final hasReports = total > 0;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: barrierBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasReports
                ? 'Kendala yang paling sering dilaporkan.'
                : 'Belum ada pola yang dapat disimpulkan.',
            style: const TextStyle(
              color: barrierDark,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hasReports
                ? 'Dalam $_periodDescription, terdapat '
                    '$total laporan kendala yang Anda pilih.'
                : 'Belum ada catatan kendala pada periode ini. '
                    'Catat alasan ketika Anda memilih belum minum obat.',
            style: const TextStyle(
              color: barrierGrey,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const Divider(height: 25),
          Text(
            hasReports
                ? 'Kendala terbanyak: $mostFrequent'
                : 'Belum ada jadwal yang dilaporkan memiliki kendala.',
            style: const TextStyle(
              color: barrierDark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          if (hasReports) ...[
            const SizedBox(height: 6),
            Text(
              'Pola ini dihitung dari kendala yang Anda '
              'laporkan sendiri.',
              style: const TextStyle(
                color: barrierGrey,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // GRAFIK KENDALA

  Widget _barrierChart(
    Map<String, int> counts,
  ) {
    final maxCount = counts.values.fold<int>(
      0,
      (a, b) => a > b ? a : b,
    );

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: barrierBorder),
      ),
      child: Column(
        children: counts.entries.map((entry) {
          final value = entry.value;

          final ratio = maxCount == 0 ? 0.0 : value / maxCount;

          final isUnavailable = entry.key.toLowerCase().contains(
                'tidak tersedia',
              );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          color: barrierDark,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$value kali',
                      style: const TextStyle(
                        color: barrierDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFF0F2F4),
                    color:
                        isUnavailable ? barrierAmber : const Color(0xFF83BDF2),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // KETERANGAN

  Widget _informationNote() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            color: barrierBlue,
            size: 19,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Pola dihitung hanya dari kendala yang Anda '
              'pilih sendiri. Jadwal yang belum dicatat '
              'tidak dianggap sebagai kendala. '
              'Ini bukan penilaian medis.',
              style: TextStyle(
                color: barrierDark,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts();
    int totalReports(Map<String, int> counts) {
      return counts.values.fold<int>(
        0,
        (total, count) => total + count,
      );
    }

    final total = totalReports(counts);
    final mostFrequent = _mostFrequentReason(counts);

    return Scaffold(
      backgroundColor: const Color(0xFFE8F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8F8FC),
        elevation: 0,
        surfaceTintColor: const Color(0xFFE8F8FC),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: barrierDark,
          ),
        ),
        title: const Text(
          'Pola Kendala',
          style: TextStyle(
            color: barrierDark,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 25),
        children: [
          _periodSelector(),
          const SizedBox(height: 17),
          Row(
            children: [
              IconButton(
                tooltip: 'Periode sebelumnya',
                visualDensity: VisualDensity.compact,
                onPressed: () => _shiftPeriod(-1),
                icon: const Icon(
                  Icons.chevron_left,
                  color: barrierGrey,
                  size: 27,
                ),
              ),
              Expanded(
                child: Text(
                  _periodLabel(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: barrierDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Periode berikutnya',
                visualDensity: VisualDensity.compact,
                onPressed: _canMoveForward ? () => _shiftPeriod(1) : null,
                icon: Icon(
                  Icons.chevron_right,
                  color: _canMoveForward ? barrierGrey : barrierBorder,
                  size: 27,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          if (isLoadingRecords)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: CircularProgressIndicator(),
              ),
            )
          else if (recordsError != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Gagal memuat data kendala: $recordsError',
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            )
          else ...[
            _summaryCard(total, mostFrequent),
            const SizedBox(height: 22),
            const Text(
              'Jumlah laporan per kendala',
              style: TextStyle(
                color: barrierDark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _barrierChart(counts),
            const SizedBox(height: 15),
            _informationNote(),
          ],
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali ke Tracker'),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: barrierBlue),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}
