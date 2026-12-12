import 'package:flutter/material.dart';
import 'models/medicine_model.dart';

const Color reviewBlue = Color(0xFF399BE8);
const Color reviewDark = Color(0xFF35464B);
const Color reviewGrey = Color(0xFF929B9E);

class ScheduleReviewPage extends StatelessWidget {
  final MedicineModel medicine;

  const ScheduleReviewPage({
    super.key,
    required this.medicine,
  });

  String formatDate(DateTime? date) {
    if (date == null) return '-';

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

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}.'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  Widget infoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE9EDF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: reviewDark,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget infoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: reviewGrey,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                color: reviewDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: reviewDark,
          ),
        ),
        title: const Text(
          'Periksa Jadwal',
          style: TextStyle(
            color: reviewDark,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Periksa kembali informasi obat dan jadwal '
                'yang telah Anda masukkan.',
                style: TextStyle(
                  color: reviewGrey,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 17),
              infoCard('Informasi Obat', [
                infoRow('Nama obat', medicine.name),
                if (medicine.strength.isNotEmpty)
                  infoRow('Kekuatan / sediaan', medicine.strength),
              ]),
              infoCard('Detail Penggunaan', [
                infoRow('Dosis', medicine.doseSummary),
                infoRow(
                  'Periode',
                  medicine.ongoing
                      ? '${formatDate(medicine.startDate)} · Berkelanjutan'
                      : '${formatDate(medicine.startDate)} – '
                          '${formatDate(medicine.endDate)}',
                ),
                infoRow(
                  'Frekuensi',
                  '${medicine.frequency} kali sehari',
                ),
                infoRow('Aturan minum', medicine.rule),
              ]),
              infoCard('Jadwal Minum Obat', [
                ...medicine.schedules.asMap().entries.map((entry) {
                  final index = entry.key;
                  final time = entry.value;

                  return infoRow(
                    'Jadwal ${index + 1}',
                    formatTime(time),
                  );
                }),
              ]),
              infoCard('Pengingat', [
                infoRow(
                  'Status',
                  medicine.reminderEnabled ? 'Aktif' : 'Tidak aktif',
                ),
                if (medicine.reminderEnabled)
                  ...medicine.reminderModes.asMap().entries.map((entry) {
                    return infoRow(
                      'Pengingat ${entry.key + 1}',
                      entry.value,
                    );
                  }),
              ]),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5F3FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: reviewBlue,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pastikan seluruh informasi sesuai resep '
                        'atau anjuran tenaga kesehatan.',
                        style: TextStyle(
                          fontSize: 11,
                          color: reviewDark,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(15),
          color: Colors.white,
          child: SizedBox(
            height: 49,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context, medicine);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: reviewBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Simpan Pengingat',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
