import 'package:flutter/material.dart';
import 'models/medicine_model.dart';
import 'add_medicine_detail_page.dart';
import 'database/database_helper.dart';
import 'services/notification_service.dart';

const Color detailBlue = Color(0xFF399BE8);
const Color detailDark = Color(0xFF35464B);
const Color detailGrey = Color(0xFF929B9E);

class MedicineDetailPage extends StatefulWidget {
  final MedicineModel medicine;

  const MedicineDetailPage({
    super.key,
    required this.medicine,
  });

  @override
  State<MedicineDetailPage> createState() => _MedicineDetailPageState();
}

class _MedicineDetailPageState extends State<MedicineDetailPage> {
  late MedicineModel medicine;

  @override
  void initState() {
    super.initState();
    medicine = widget.medicine;
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}.'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Belum diatur';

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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String get _periodText {
    if (medicine.startDate == null) {
      return 'Belum diatur';
    }

    if (medicine.ongoing) {
      return 'Mulai ${_formatDate(medicine.startDate)} · '
          'berkelanjutan';
    }

    return 'Mulai ${_formatDate(medicine.startDate)} · '
        'sampai ${_formatDate(medicine.endDate)}';
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: detailDark,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _informationCard({
    required IconData icon,
    required String title,
    required Widget content,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE9EDF0),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: detailBlue,
            size: 23,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: detailGrey,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                content,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mainInformationCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF0),
        ),
      ),
      child: Column(
        children: [
          _informationCard(
            icon: Icons.medication_outlined,
            title: 'Dosis',
            content: Text(
              '${medicine.doseQuantity} '
              '${medicine.doseUnit} setiap kali minum',
              style: const TextStyle(
                color: detailDark,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _informationCard(
            icon: Icons.restaurant_outlined,
            title: 'Aturan Minum',
            content: Text(
              medicine.rule,
              style: const TextStyle(
                color: detailDark,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _informationCard(
            icon: Icons.access_time,
            title: 'Waktu Minum Obat · '
                '${medicine.frequency} kali sehari',
            content: Wrap(
              spacing: 7,
              runSpacing: 8,
              children: medicine.schedules.map((time) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatTime(time),
                    style: const TextStyle(
                      color: detailDark,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          _informationCard(
            icon: Icons.calendar_month_outlined,
            title: 'Periode Minum Obat',
            content: Text(
              _periodText,
              style: const TextStyle(
                color: detailDark,
                fontSize: 15,
                fontWeight: FontWeight.bold,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF0),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.notifications_none,
                  color: detailBlue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.reminderEnabled
                          ? 'Pengingat aktif'
                          : 'Pengingat tidak aktif',
                      style: const TextStyle(
                        color: detailDark,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Hanya notifikasi. Tidak mengubah jadwal '
                      'minum obat.',
                      style: TextStyle(
                        color: detailGrey,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (medicine.reminderEnabled) ...[
            const Divider(height: 24),
            ...List.generate(medicine.schedules.length, (index) {
              final time = medicine.schedules[index];

              final reminderMode = index < medicine.reminderModes.length
                  ? medicine.reminderModes[index]
                  : 'Tepat waktu';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Jadwal ${_formatTime(time)}',
                        style: const TextStyle(
                          color: detailDark,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${_formatTime(time)} · '
                      '${reminderMode.toLowerCase()}',
                      style: const TextStyle(
                        color: detailGrey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _historyCard() {
    final recentSchedules = medicine.schedules.reversed.toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE9EDF0),
        ),
      ),
      child: recentSchedules.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Belum ada jadwal minum obat.',
                style: TextStyle(
                  color: detailGrey,
                  fontSize: 12,
                ),
              ),
            )
          : Column(
              children: List.generate(
                recentSchedules.length,
                (index) {
                  final time = recentSchedules[index];

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Hari ini · ${_formatTime(time)}',
                                style: const TextStyle(
                                  color: detailDark,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFDCE1E5),
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.circle_outlined,
                                    color: detailGrey,
                                    size: 12,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    'Belum dicatat',
                                    style: TextStyle(
                                      color: detailGrey,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (index != recentSchedules.length - 1)
                        const Divider(
                          height: 1,
                          color: Color(0xFFE9EDF0),
                        ),
                    ],
                  );
                },
              ),
            ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature akan dihubungkan pada tahap berikutnya.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editMedicine() async {
    if (medicine.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID obat tidak ditemukan.'),
        ),
      );
      return;
    }

    final result = await Navigator.push<MedicineModel>(
      context,
      MaterialPageRoute(
        builder: (context) => AddMedicineDetailPage(
          initialMedicine: medicine,
        ),
      ),
    );

    if (result == null || !mounted) return;

    try {
      // 1. Update data obat di SQLite.
      final success = await DatabaseHelper.instance.updateMedicine(result);

      if (!mounted) return;

      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Obat gagal diperbarui.'),
          ),
        );
        return;
      }

      // 2. Perbarui jadwal notifikasi.
      try {
        final count = await NotificationService.instance.refreshNotifications();

        debugPrint(
          'Notification sync completed: $count scheduled',
        );
      } catch (notificationError) {
        debugPrint(
          'Notification update failed: $notificationError',
        );
      }

      if (!mounted) return;

      // 3. Kembali ke Tracker dan refresh datanya.
      Navigator.pop(context, 'updated');
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui obat: $e'),
        ),
      );
    }
  }

  Future<void> _deleteMedicine() async {
    final id = medicine.id;

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID obat tidak ditemukan.'),
        ),
      );
      return;
    }

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Obat?'),
          content: Text(
            'Obat ${medicine.name} akan dihapus '
            'beserta seluruh jadwal dan riwayat konsumsi '
            'serta kendala yang terkait. '
            'Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmation != true || !mounted) return;

    try {
      // 1. Hapus obat dari SQLite.
      final deleted = await DatabaseHelper.instance.deleteMedicine(id);

      if (!mounted) return;

      if (deleted == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Obat tidak ditemukan.'),
          ),
        );
        return;
      }

      // 2. Sinkronisasi ulang notifikasi.
      bool notificationSyncSuccess = true;

      try {
        final count = await NotificationService.instance.refreshNotifications();

        debugPrint(
          'Notification sync completed: $count scheduled',
        );
      } catch (e) {
        notificationSyncSuccess = false;
        debugPrint('Notification sync failed: $e');
      }

      if (!mounted) return;

      // 3. Kembali ke Tracker.
      Navigator.pop(
        context,
        notificationSyncSuccess ? 'deleted' : 'deleted_sync_failed',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus obat: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: detailDark,
          ),
        ),
        title: const Text(
          'Detail Obat',
          style: TextStyle(
            color: detailDark,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                medicine.name,
                style: const TextStyle(
                  color: detailDark,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  if (medicine.strength.isNotEmpty)
                    _tag(medicine.strength, false),
                  _tag('Tersimpan', true),
                ],
              ),
              const SizedBox(height: 35),
              _sectionTitle('Informasi yang Anda simpan'),
              _mainInformationCard(),
              const SizedBox(height: 35),
              _sectionTitle('Pengingat'),
              _reminderCard(),
              const SizedBox(height: 35),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Riwayat Singkat',
                      style: TextStyle(
                        color: detailDark,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      _showComingSoon(context, 'Riwayat Minum Obat');
                    },
                    child: const Text(
                      'Lihat Riwayat',
                      style: TextStyle(
                        color: detailBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _historyCard(),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 12, 15, 15),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(
                color: Color(0xFFE9EDF0),
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ubah detail hanya bila ada anjuran baru '
                'dari tenaga kesehatan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: detailGrey,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _editMedicine,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: detailBlue,
                          side: const BorderSide(
                            color: detailBlue,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Ubah Detail',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          _showComingSoon(
                            context,
                            'Atur Pengingat',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: detailBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Atur Pengingat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _deleteMedicine,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                label: const Text(
                  'Hapus Obat',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String text, bool filled) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFFF0F3F5) : Colors.white,
        border: filled ? null : Border.all(color: const Color(0xFFE9EDF0)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: detailGrey,
          fontSize: 12,
        ),
      ),
    );
  }
}
