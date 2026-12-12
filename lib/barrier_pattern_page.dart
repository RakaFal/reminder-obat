import 'package:flutter/material.dart';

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
    required this.reports,
    required this.referenceDate,
  });

  final List<BarrierReport> reports;
  final DateTime referenceDate;

  @override
  State<BarrierPatternPage> createState() => _BarrierPatternPageState();
}

class _BarrierPatternPageState extends State<BarrierPatternPage> {
  int weeks = 4;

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

  DateTime get periodEnd => DateUtils.dateOnly(widget.referenceDate);

  DateTime get periodStart => periodEnd.subtract(
        Duration(days: weeks * 7 - 1),
      );

  String _formatDate(DateTime date) {
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _periodLabel() {
    final start = periodStart;
    final end = periodEnd;

    if (start.month == end.month && start.year == end.year) {
      return '${start.day}–${end.day} '
          '${months[end.month - 1]} ${end.year}';
    }

    return '${_formatDate(start)} – ${_formatDate(end)}';
  }

  // FILTER DATA SESUAI PERIODE

  List<BarrierReport> _filteredReports() {
    return widget.reports.where((report) {
      final date = DateUtils.dateOnly(report.date);

      return !date.isBefore(periodStart) && !date.isAfter(periodEnd);
    }).toList();
  }

  // PERHITUNGAN JUMLAH KENDALA

  Map<String, int> _counts() {
    final counts = <String, int>{
      for (final reason in reasons) reason: 0,
    };

    for (final report in _filteredReports()) {
      counts[report.reason] = (counts[report.reason] ?? 0) + 1;
    }

    return counts;
  }

  int _totalReports(Map<String, int> counts) {
    return counts.values.fold<int>(
      0,
      (total, value) => total + value,
    );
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
    return Row(
      children: [
        Expanded(
          child: _periodChip(
            '2 minggu terakhir',
            weeks == 2,
            () => setState(() => weeks = 2),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _periodChip(
            '4 minggu terakhir',
            weeks == 4,
            () => setState(() => weeks = 4),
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
          color: selected ? barrierPaleBlue : Colors.white,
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
                ? 'Dalam $weeks minggu terakhir, terdapat '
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

          final isUnavailable = entry.key.startsWith('Obat tidak tersedia');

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
        color: const Color(0xFFE8F4FF),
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
    final total = _totalReports(counts);
    final mostFrequent = _mostFrequentReason(counts);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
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
          Text(
            _periodLabel(),
            style: const TextStyle(
              color: barrierGrey,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 19),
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
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Kembali ke Tracker'),
            style: OutlinedButton.styleFrom(
              foregroundColor: barrierBlue,
              side: const BorderSide(color: barrierBlue),
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}
