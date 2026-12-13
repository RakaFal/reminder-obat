import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'models/medicine_model.dart';
import 'weekly_summary_page.dart';
import 'barrier_pattern_page.dart';

const Color historyBlue = Color(0xFF399BE8);
const Color historyDark = Color(0xFF35464B);
const Color historyGrey = Color(0xFF929B9E);
const Color historyGreen = Color(0xFF27865C);
const Color historyGreenBg = Color(0xFFE7F5ED);
const Color historyYellow = Color(0xFFFFD65A);
const Color historyYellowText = Color(0xFF967000);
const Color historyYellowBg = Color(0xFFFFF4D6);
const Color historyBlueBg = Color(0xFFE7F3FC);
const Color historyPageBg = Color(0xFFF8FAFC);

class MedicineHistoryPage extends StatefulWidget {
  final List<MedicineModel> medicines;
  final List<BarrierReport> reports;

  const MedicineHistoryPage({
    super.key,
    required this.medicines,
    this.reports = const [],
  });

  @override
  State<MedicineHistoryPage> createState() => _MedicineHistoryPageState();
}

class _MedicineHistoryPageState extends State<MedicineHistoryPage> {
  late DateTime selectedDate;
  late DateTime visibleMonth;

  bool calendarView = false;

  @override
  void initState() {
    super.initState();

    selectedDate = DateUtils.dateOnly(DateTime.now());

    visibleMonth = DateTime(
      selectedDate.year,
      selectedDate.month,
    );

    _loadIntakeRecords();
  }

  DateTime get weekStart {
    return selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );
  }

  DateTime get weekEnd {
    return weekStart.add(const Duration(days: 6));
  }

  DateTime get monthStart {
    return DateTime(visibleMonth.year, visibleMonth.month, 1);
  }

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

  static const List<String> weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  String formatDate(DateTime date) {
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String formatShortDate(DateTime date) {
    return '${date.day} ${months[date.month - 1]}';
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}.'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  List<Map<String, Object?>> intakeRecords = [];

  bool isLoadingRecords = true;
  String? recordsError;

  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadIntakeRecords() async {
    final startDate = calendarView ? monthStart : weekStart;

    final endDate = calendarView
        ? DateTime(
            visibleMonth.year,
            visibleMonth.month + 1,
            0,
          )
        : weekEnd;

    try {
      final records = await DatabaseHelper.instance.getIntakeRecords(
        startDate: startDate,
        endDate: endDate,
      );

      if (!mounted) return;

      setState(() {
        intakeRecords = records;
        isLoadingRecords = false;
        recordsError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingRecords = false;
        recordsError = e.toString();
      });
    }
  }

  bool _isActiveOn(MedicineModel medicine, DateTime date) {
    final day = DateUtils.dateOnly(date);

    if (medicine.startDate != null) {
      final start = DateUtils.dateOnly(medicine.startDate!);

      if (day.isBefore(start)) return false;
    }

    if (!medicine.ongoing && medicine.endDate != null) {
      final end = DateUtils.dateOnly(medicine.endDate!);

      if (day.isAfter(end)) return false;
    }

    return true;
  }

  List<_HistorySchedule> schedulesForDate(DateTime date) {
    final result = <_HistorySchedule>[];

    for (final medicine in widget.medicines) {
      if (!_isActiveOn(medicine, date)) continue;

      for (final time in medicine.schedules) {
        final scheduledDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        // Cari catatan konsumsi dari SQLite.
        Map<String, Object?>? savedRecord;

        for (final record in intakeRecords) {
          if (record['medicine_id'] == medicine.id &&
              record['scheduled_date'] == _dateKey(date) &&
              record['scheduled_time'] == formatTime(time)) {
            savedRecord = record;
            break;
          }
        }

        // Gunakan status database jika sudah dicatat.
        final status = savedRecord?['status'] as String? ??
            (scheduledDateTime.isAfter(DateTime.now())
                ? 'Terjadwal'
                : 'Belum dicatat');

        result.add(
          _HistorySchedule(
            date: date,
            time: time,
            medicineName: medicine.name,
            status: status,
          ),
        );
      }
    }

    result.sort((a, b) {
      final first = a.time.hour * 60 + a.time.minute;
      final second = b.time.hour * 60 + b.time.minute;

      return first.compareTo(second);
    });

    return result;
  }

  List<_HistorySchedule> schedulesBetween(
    DateTime start,
    DateTime end,
  ) {
    final result = <_HistorySchedule>[];

    for (DateTime date = DateUtils.dateOnly(start);
        !date.isAfter(DateUtils.dateOnly(end));
        date = date.add(const Duration(days: 1))) {
      result.addAll(schedulesForDate(date));
    }

    return result;
  }

  List<_HistorySchedule> get periodSchedules {
    if (calendarView) {
      final end = DateTime(
        visibleMonth.year,
        visibleMonth.month + 1,
        0,
      );

      return schedulesBetween(monthStart, end);
    }

    return schedulesBetween(weekStart, weekEnd);
  }

  List<_HistorySchedule> get dueSchedules {
    return periodSchedules.where((item) => item.status != 'Terjadwal').toList();
  }

  int get completed =>
      dueSchedules.where((item) => item.status == 'Sudah diminum').length;

  int get notTaken =>
      dueSchedules.where((item) => item.status == 'Belum diminum').length;

  int get unavailable =>
      dueSchedules.where((item) => item.status == 'Tidak tersedia').length;

  int get unrecorded =>
      dueSchedules.where((item) => item.status == 'Belum dicatat').length;

  int get scheduled =>
      periodSchedules.where((item) => item.status == 'Terjadwal').length;

  int get pendingTotal => dueSchedules.length - completed;

  void _changePeriod(int direction) {
    setState(() {
      isLoadingRecords = true;
      recordsError = null;

      if (calendarView) {
        visibleMonth = DateTime(
          visibleMonth.year,
          visibleMonth.month + direction,
        );

        selectedDate = DateTime(
          visibleMonth.year,
          visibleMonth.month,
          1,
        );
      } else {
        selectedDate = selectedDate.add(
          Duration(days: direction * 7),
        );

        visibleMonth = DateTime(
          selectedDate.year,
          selectedDate.month,
        );
      }
    });

    // Muat ulang catatan sesuai periode yang dipilih.
    _loadIntakeRecords();
  }

  void _selectView(bool calendar) {
    if (calendarView == calendar) return;

    setState(() {
      calendarView = calendar;

      visibleMonth = DateTime(
        selectedDate.year,
        selectedDate.month,
      );

      isLoadingRecords = true;
      recordsError = null;
    });

    // Muat ulang data sesuai tampilan yang dipilih.
    _loadIntakeRecords();
  }

  // HEADER PERIODE

  Widget _buildPeriodHeader() {
    final title = calendarView
        ? '${months[visibleMonth.month - 1]} ${visibleMonth.year}'
        : '${formatShortDate(weekStart)} – ${formatDate(weekEnd)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pantau catatan konsumsi obat berdasarkan minggu atau kalender.',
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: historyGrey,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _viewButton(
                'Mingguan',
                !calendarView,
                () => _selectView(false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _viewButton(
                'Kalender',
                calendarView,
                () => _selectView(true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _periodArrow(Icons.chevron_left, () => _changePeriod(-1)),
            Expanded(
              child: Center(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: historyDark,
                  ),
                ),
              ),
            ),
            _periodArrow(Icons.chevron_right, () => _changePeriod(1)),
          ],
        ),
      ],
    );
  }

  Widget _periodArrow(IconData icon, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
      icon: Icon(icon, size: 23, color: historyGrey),
    );
  }

  Widget _viewButton(String title, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: double.infinity,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? historyBlueBg : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? historyBlue : const Color(0xFFE5E9EC),
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 10,
            color: selected ? historyBlue : historyGrey,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // RINGKASAN PERIODE - mengikuti kartu Ringkasan Konsumsi pada Tracker.

  Widget _buildSummary() {
    final total = periodSchedules.length;
    final pending = pendingTotal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFF0F0F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Konsumsi',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: historyDark,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  Icons.check_circle,
                  'Sudah dikonsumsi',
                  completed,
                  historyGreen,
                  historyGreenBg,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _summaryItem(
                  Icons.remove_circle,
                  'Belum dikonsumsi',
                  pending,
                  historyYellowText,
                  historyYellowBg,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _summaryItem(
                  Icons.access_time,
                  'Dijadwalkan',
                  scheduled,
                  historyBlue,
                  historyBlueBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  if (total > 0 && completed > 0)
                    Expanded(
                        flex: completed, child: Container(color: historyGreen)),
                  if (total > 0 && pending > 0)
                    Expanded(
                        flex: pending, child: Container(color: historyYellow)),
                  if (total > 0 && scheduled > 0)
                    Expanded(
                        flex: scheduled, child: Container(color: historyBlue)),
                  if (total == 0)
                    Expanded(child: Container(color: const Color(0xFFE8ECEF))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '$total jadwal konsumsi',
            style: const TextStyle(
              fontSize: 12,
              color: historyGrey,
            ),
          ),
          if (unrecorded > 0 || unavailable > 0) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: historyBlueBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: historyBlue, size: 17),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      [
                        if (unrecorded > 0) '$unrecorded jadwal belum dicatat',
                        if (unavailable > 0)
                          '$unavailable jadwal obat tidak tersedia',
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: historyDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryItem(
    IconData icon,
    String label,
    int value,
    Color color,
    Color background,
  ) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 7),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 22,
              height: 1,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontSize: 9,
              height: 1.2,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // LEGENDA STATUS

  Widget _buildLegend() {
    return Wrap(
      spacing: 13,
      runSpacing: 9,
      children: [
        _legendItem(
          Icons.check_circle,
          'Sudah diminum',
          Colors.green,
        ),
        _legendItem(
          Icons.remove_circle,
          'Belum diminum',
          historyGrey,
        ),
        _legendItem(
          Icons.warning,
          'Obat tidak tersedia',
          Colors.orange,
        ),
        _legendItem(
          Icons.circle_outlined,
          'Belum dicatat',
          historyGrey,
        ),
      ],
    );
  }

  Widget _legendItem(
    IconData icon,
    String label,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: historyGrey,
          ),
        ),
      ],
    );
  }

  // RIWAYAT MINGGUAN

  Widget _buildWeeklyView() {
    final dates = List.generate(
      7,
      (index) => weekStart.add(Duration(days: index)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...dates.map((date) {
          final items = schedulesForDate(date);

          return _buildDaySection(date, items);
        }),
      ],
    );
  }

  Widget _buildDaySection(
    DateTime date,
    List<_HistorySchedule> items,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _dayHeading(date),
            style: const TextStyle(
              fontSize: 12,
              color: historyDark,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFF0F0F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.event_available_outlined,
                    size: 16,
                    color: historyGrey,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tidak ada jadwal obat.',
                      style: TextStyle(
                        fontSize: 11,
                        color: historyGrey,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFFF0F0F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: List.generate(items.length, (index) {
                  return Column(
                    children: [
                      _buildHistoryRow(items[index]),
                      if (index != items.length - 1)
                        const Divider(
                          height: 1,
                          indent: 12,
                          endIndent: 12,
                          color: Color(0xFFE9EDF0),
                        ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  String _dayHeading(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final tomorrow = today.add(const Duration(days: 1));

    if (DateUtils.isSameDay(date, today)) {
      return 'Hari ini - ${formatDate(date)}';
    }

    if (DateUtils.isSameDay(date, yesterday)) {
      return 'Kemarin - ${weekdays[date.weekday - 1]}, '
          '${formatDate(date)}';
    }

    if (DateUtils.isSameDay(date, tomorrow)) {
      return 'Besok - ${weekdays[date.weekday - 1]}, '
          '${formatDate(date)}';
    }

    return '${weekdays[date.weekday - 1]}, ${formatDate(date)}';
  }

  // BARIS RIWAYAT

  Widget _buildHistoryRow(_HistorySchedule item) {
    final color = _statusColor(item.status);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 9,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              formatTime(item.time),
              style: const TextStyle(
                fontSize: 11,
                color: historyDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              item.medicineName,
              style: const TextStyle(
                fontSize: 11,
                color: historyDark,
              ),
            ),
          ),
          const SizedBox(width: 5),
          _statusChip(item.status, color),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Sudah diminum':
        return historyGreen;
      case 'Belum diminum':
        return historyYellowText;
      case 'Tidak tersedia':
        return historyBlue;
      case 'Terjadwal':
        return historyBlue;
      default:
        return historyGrey;
    }
  }

  Widget _statusChip(String status, Color color) {
    final label = status == 'Terjadwal' ? 'Dijadwalkan' : status;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: (status == 'Belum diminum' ? historyYellow : color)
            .withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status == 'Sudah diminum'
                ? Icons.check_circle_outline
                : status == 'Belum diminum'
                    ? Icons.remove_circle_outline
                    : status == 'Tidak tersedia'
                        ? Icons.warning_amber_outlined
                        : status == 'Terjadwal'
                            ? Icons.access_time
                            : Icons.circle_outlined,
            size: 10,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // KALENDER BULANAN

  Widget _buildCalendarView() {
    final firstDay = monthStart;
    final offset = firstDay.weekday - 1;

    final dates = List.generate(
      42,
      (index) => firstDay.subtract(
        Duration(days: offset - index),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(10, 13, 10, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFF0F0F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: weekdays.map((day) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 10,
                          color: historyGrey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dates.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  final date = dates[index];

                  final sameMonth = date.month == visibleMonth.month &&
                      date.year == visibleMonth.year;

                  final selected = DateUtils.isSameDay(date, selectedDate);

                  final items = schedulesForDate(date);
                  final hasCompleted = items.any((item) =>
                      item.status == 'Sudah diminum' ||
                      item.status == 'Sudah dikonsumsi');
                  final hasPending = items.any((item) =>
                      item.status == 'Belum diminum' ||
                      item.status == 'Tidak tersedia' ||
                      item.status == 'Belum dicatat');
                  final hasScheduled =
                      items.any((item) => item.status == 'Terjadwal');
                  final indicatorColor = hasCompleted
                      ? historyGreen
                      : hasPending
                          ? historyYellowText
                          : hasScheduled
                              ? historyBlue
                              : historyGrey;

                  return GestureDetector(
                    onTap: sameMonth
                        ? () {
                            setState(() {
                              selectedDate = date;
                            });
                          }
                        : null,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: selected ? historyBlue : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: !sameMonth
                                  ? const Color(0xFFD5DADD)
                                  : selected
                                      ? Colors.white
                                      : historyDark,
                            ),
                          ),
                          const SizedBox(height: 5),
                          if (items.isNotEmpty)
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected ? Colors.white : indicatorColor,
                              ),
                            )
                          else
                            const SizedBox(height: 5),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        _buildLegend(),
        const SizedBox(height: 22),
        _buildDaySection(
          selectedDate,
          schedulesForDate(selectedDate),
        ),
      ],
    );
  }

  // MENU LANJUTAN

  // NAVIGASI HALAMAN LANJUTAN

  Future<void> _openWeeklySummary() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => WeeklySummaryPage(
          medicines: widget.medicines,
          weekStart: weekStart,
        ),
      ),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pilihan "$result" tersimpan pada sesi ini.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openBarrierPattern() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BarrierPatternPage(
          reports: widget.reports,
          referenceDate: selectedDate,
        ),
      ),
    );
  }

  Widget _buildRelatedMenu() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFE9EDF0),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 18),
          const Text(
            'Informasi Lainnya',
            style: TextStyle(
              color: historyDark,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _relatedItem(
            Icons.assignment_outlined,
            'Ringkasan Mingguan',
            'Refleksi dan rencana minggu depan',
            onTap: _openWeeklySummary,
          ),
          const Divider(height: 1, indent: 48),
          _relatedItem(
            Icons.bar_chart,
            'Pola Kendala',
            'Kendala yang Anda laporkan',
            onTap: _openBarrierPattern,
          ),
        ],
      ),
    );
  }

  Widget _relatedItem(
    IconData icon,
    String title,
    String subtitle, {
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: historyBlue,
        size: 19,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: historyDark,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: historyGrey,
          fontSize: 9,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 17,
        color: historyGrey,
      ),
      onTap: onTap,
    );
  }

  // TAMPILAN UTAMA

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE9EDF0),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.medication_outlined,
            size: 38,
            color: historyGrey,
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada riwayat obat',
            style: TextStyle(
              color: historyDark,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tambahkan obat melalui Tracker Minum Obat '
            'untuk melihat jadwal di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: historyGrey,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8F8FC),
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: historyDark,
          ),
        ),
        title: const Text(
          'Riwayat Konsumsi Obat',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: historyDark,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPeriodHeader(),
              if (isLoadingRecords)
                const LinearProgressIndicator(
                  minHeight: 2,
                ),
              if (recordsError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Gagal memuat riwayat: $recordsError',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 11,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              _buildSummary(),
              const SizedBox(height: 18),
              if (widget.medicines.isEmpty)
                _buildEmptyState()
              else if (calendarView)
                _buildCalendarView()
              else
                _buildWeeklyView(),
              const SizedBox(height: 15),
              _buildRelatedMenu(),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistorySchedule {
  final DateTime date;
  final TimeOfDay time;
  final String medicineName;
  final String status;

  const _HistorySchedule({
    required this.date,
    required this.time,
    required this.medicineName,
    required this.status,
  });
}
