import 'package:flutter/material.dart';
import 'models/medicine_model.dart';

const Color appBlue = Color(0xFF399BE8);
const Color appDark = Color(0xFF35464B);
const Color appGrey = Color(0xFF929B9E);

class AddMedicineDetailPage extends StatefulWidget {
  final String initialName;
  final String initialStrength;
  final MedicineModel? initialMedicine;

  const AddMedicineDetailPage({
    super.key,
    this.initialName = '',
    this.initialStrength = '',
    this.initialMedicine,
  });

  @override
  State<AddMedicineDetailPage> createState() => _AddMedicineDetailPageState();
}

class _AddMedicineDetailPageState extends State<AddMedicineDetailPage> {
  final nameController = TextEditingController();
  final strengthController = TextEditingController();

  @override
  void initState() {
    super.initState();

    final medicine = widget.initialMedicine;

    nameController.text = medicine?.name ?? widget.initialName;

    strengthController.text = medicine?.strength ?? widget.initialStrength;

    if (medicine != null) {
      doseQuantity = medicine.doseQuantity;
      doseUnit = medicine.doseUnit;

      startDate = medicine.startDate;
      endDate = medicine.endDate;
      ongoing = medicine.ongoing;

      frequency = medicine.frequency.clamp(1, 6).toInt();

      reminderEnabled = medicine.reminderEnabled;

      if (rules.contains(medicine.rule)) {
        selectedRule = medicine.rule;
        ruleController.clear();
      } else {
        selectedRule = 'Tulis sendiri';
        ruleController.text = medicine.rule;
      }

      schedules = List.generate(
        frequency,
        (index) => index < medicine.schedules.length
            ? medicine.schedules[index]
            : null,
      );

      reminderModes = List.generate(
        frequency,
        (index) => index < medicine.reminderModes.length
            ? medicine.reminderModes[index]
            : 'Tepat waktu',
      );
    }
  }

  String doseQuantity = '3';
  String doseUnit = 'semprotan';

  DateTime? startDate = DateUtils.dateOnly(DateTime.now());
  DateTime? endDate;
  bool ongoing = true;

  int frequency = 5;

  String? selectedRule = 'Tulis sendiri';
  final ruleController = TextEditingController(text: 'hmm');

  bool reminderEnabled = true;

  List<TimeOfDay?> schedules = List.filled(5, null);

  List<String> reminderModes = List.filled(
    5,
    'Tepat waktu',
  );

  final List<String> units = [
    'tablet',
    'kaplet',
    'kapsul',
    'ml',
    'sendok takar',
    'tetes',
    'sachet',
    'semprotan',
    'oles',
    'Lainnya',
  ];

  final List<String> rules = [
    'Sebelum makan',
    'Sesudah makan',
    'Bersamaan dengan makan',
    'Sesuai petunjuk tenaga kesehatan',
    'Tulis sendiri',
  ];

  final List<String> reminderOptions = [
    'Tepat waktu',
    '5 menit sebelumnya',
    '10 menit sebelumnya',
    '15 menit sebelumnya',
    '30 menit sebelumnya',
  ];

  @override
  void dispose() {
    nameController.dispose();
    strengthController.dispose();
    ruleController.dispose();
    super.dispose();
  }

  String formatDate(DateTime? date) {
    if (date == null) return 'Pilih tanggal';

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

  String get doseSummary => '$doseQuantity $doseUnit setiap kali minum';

  String get periodSummary {
    if (startDate == null) return 'Belum diatur';

    if (ongoing) {
      return 'Mulai ${formatDate(startDate)} · Berkelanjutan';
    }

    return 'Mulai ${formatDate(startDate)} · '
        'Sampai ${formatDate(endDate)}';
  }

  String get ruleSummary {
    if (selectedRule == 'Tulis sendiri') {
      return ruleController.text.trim().isEmpty
          ? 'Belum diisi'
          : ruleController.text.trim();
    }

    return selectedRule ?? 'Opsional';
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
            color: appDark,
          ),
        ),
        title: Text(
          widget.initialMedicine == null
              ? 'Tambah Detail Obat'
              : 'Ubah Detail Obat',
          style: TextStyle(
            color: appDark,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(15, 12, 15, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMedicineIdentity(),
              const SizedBox(height: 20),
              _buildInformation(),
              const SizedBox(height: 22),
              const Text(
                'Detail Obat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: appDark,
                ),
              ),
              const SizedBox(height: 10),
              _buildDetailOptions(),
              const SizedBox(height: 22),
              const Text(
                'Waktu Minum Obat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: appDark,
                ),
              ),
              const SizedBox(height: 10),
              _buildScheduleSection(),
              const SizedBox(height: 8),
              const Text(
                'Gunakan jam sesuai anjuran tenaga kesehatan.',
                style: TextStyle(
                  color: appGrey,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Pengingat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: appDark,
                ),
              ),
              const SizedBox(height: 10),
              _buildReminderSection(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 12),
          color: Colors.white,
          child: SizedBox(
            height: 49,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _continue,
              style: ElevatedButton.styleFrom(
                backgroundColor: appBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              child: const Text(
                'Lanjut',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // IDENTITAS OBAT

  Widget _buildMedicineIdentity() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _inputLabel('Nama obat'),
          TextField(
            controller: nameController,
            decoration: _inputDecoration(
              'Sesuai kemasan atau resep',
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tulis sesuai kemasan atau resep.',
            style: TextStyle(
              color: appGrey,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 17),
          _inputLabel('Kekuatan atau sediaan (opsional)'),
          TextField(
            controller: strengthController,
            decoration: _inputDecoration(
              'Contoh: 500 mg tablet',
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Isi hanya bila tercantum di kemasan atau resep.',
            style: TextStyle(
              color: appGrey,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputLabel(String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        value,
        style: const TextStyle(
          color: appDark,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: appGrey,
        fontSize: 13,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFFDCE1E5),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFFDCE1E5),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: appBlue,
        ),
      ),
    );
  }

  // INFORMASI

  Widget _buildInformation() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F3FF),
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline,
            color: appBlue,
            size: 19,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Isi sesuai resep atau anjuran tenaga kesehatan.',
              style: TextStyle(
                color: appDark,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // PILIHAN DETAIL OBAT

  Widget _buildDetailOptions() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _detailTile(
            Icons.medication_outlined,
            'Dosis',
            doseSummary,
            _openDose,
          ),
          _separator(),
          _detailTile(
            Icons.calendar_month_outlined,
            'Periode Minum Obat',
            periodSummary,
            _openPeriod,
          ),
          _separator(),
          _detailTile(
            Icons.repeat,
            'Berapa Kali Sehari',
            '$frequency kali sehari',
            _openFrequency,
          ),
          _separator(),
          _detailTile(
            Icons.restaurant,
            'Aturan Minum',
            ruleSummary,
            _openRule,
            optional: true,
          ),
        ],
      ),
    );
  }

  Widget _detailTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool optional = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: appBlue,
              size: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: appDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (optional) ...[
                        const SizedBox(width: 9),
                        const Text(
                          'Opsional',
                          style: TextStyle(
                            fontSize: 10,
                            color: appGrey,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: appGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: appGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _separator() {
    return const Divider(
      height: 1,
      color: Color(0xFFECEFF1),
    );
  }

  // BOTTOM SHEET DOSIS

  Future<void> _openDose() async {
    String selectedQuantity = doseQuantity;
    String selectedUnit = doseUnit;

    final result = await showModalBottomSheet<_DoseData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 15,
                  bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 15,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sheetHandle(),
                      const SizedBox(height: 17),
                      _sheetHeader(
                        'Dosis',
                        'Jumlah setiap kali minum, sesuai resep atau anjuran tenaga kesehatan.',
                      ),
                      const SizedBox(height: 15),
                      _inputLabel('Jumlah'),
                      TextFormField(
                        initialValue: selectedQuantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          updateSheet(() {
                            selectedQuantity = value;
                          });
                        },
                        decoration: _inputDecoration(
                          'Contoh: 1 atau 1/2',
                        ),
                      ),
                      const SizedBox(height: 17),
                      _inputLabel('Satuan'),
                      Wrap(
                        spacing: 9,
                        runSpacing: 9,
                        children: units.map((unit) {
                          final selected = selectedUnit == unit;

                          return ChoiceChip(
                            label: Text(unit),
                            selected: selected,
                            selectedColor: const Color(0xFFEAF4FF),
                            side: BorderSide(
                              color:
                                  selected ? appBlue : const Color(0xFFDCE1E5),
                            ),
                            onSelected: (_) {
                              updateSheet(() {
                                selectedUnit = unit;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'Aplikasi tidak menyarankan dosis. Bila ragu, tanyakan kepada dokter atau apoteker.',
                        style: TextStyle(
                          color: appGrey,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _sheetSaveButton(
                        enabled: selectedQuantity.trim().isNotEmpty,
                        onPressed: () {
                          Navigator.pop(
                            sheetContext,
                            _DoseData(
                              selectedQuantity.trim(),
                              selectedUnit,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      doseQuantity = result.quantity;
      doseUnit = result.unit;
    });
  }

  // BOTTOM SHEET PERIODE

  Future<void> _openPeriod() async {
    DateTime selectedStart = startDate ?? DateTime.now();
    DateTime? selectedEnd = endDate;
    bool selectedOngoing = ongoing;

    final result = await showModalBottomSheet<_PeriodData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 17),
                    _sheetHeader(
                      'Periode Minum Obat',
                      'Pilih sesuai instruksi pada resep atau dari tenaga kesehatan.',
                    ),
                    const SizedBox(height: 17),
                    _inputLabel('Tanggal mulai'),
                    _dateField(
                      formatDate(selectedStart),
                      () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedStart,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );

                        if (date != null) {
                          updateSheet(() {
                            selectedStart = date;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    _inputLabel('Lama penggunaan'),
                    _radioOption(
                      'Sampai tanggal tertentu',
                      selectedOngoing ? ' ' : 'Sampai tanggal tertentu',
                      (value) {
                        updateSheet(() {
                          selectedOngoing = false;
                        });
                      },
                    ),
                    if (!selectedOngoing) ...[
                      const SizedBox(height: 8),
                      _dateField(
                        selectedEnd == null
                            ? 'Pilih tanggal akhir'
                            : formatDate(selectedEnd),
                        () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: selectedEnd ?? selectedStart,
                            firstDate: selectedStart,
                            lastDate: DateTime(2100),
                          );

                          if (date != null) {
                            updateSheet(() {
                              selectedEnd = date;
                            });
                          }
                        },
                      ),
                    ],
                    const SizedBox(height: 8),
                    _radioOption(
                      'Berkelanjutan',
                      selectedOngoing ? 'Berkelanjutan' : '',
                      (value) {
                        updateSheet(() {
                          selectedOngoing = true;
                          selectedEnd = null;
                        });
                      },
                      subtitle:
                          'Pilih hanya jika tenaga kesehatan menganjurkan tanpa batas tanggal.',
                    ),
                    const SizedBox(height: 18),
                    _sheetSaveButton(
                      enabled: selectedOngoing || selectedEnd != null,
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                          _PeriodData(
                            selectedStart,
                            selectedOngoing,
                            selectedEnd,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        startDate = result.start;
        ongoing = result.ongoing;
        endDate = result.end;
      });
    }
  }

  Widget _dateField(String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFFDCE1E5),
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  color: appDark,
                  fontSize: 13,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 17,
              color: appGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _radioOption(
    String title,
    String selectedValue,
    ValueChanged<String> onChanged, {
    String? subtitle,
  }) {
    return InkWell(
      onTap: () => onChanged(title),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFFE9EDF0),
          ),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: appDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: appGrey,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              selectedValue == title
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selectedValue == title ? appBlue : const Color(0xFFD1D8DC),
            ),
          ],
        ),
      ),
    );
  }

  // BOTTOM SHEET FREKUENSI

  Future<void> _openFrequency() async {
    int selected = frequency;

    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 18),
                    _sheetHeader(
                      'Berapa Kali Sehari',
                      'Sesuai resep. Pilihan ini untuk mencatat jadwal, bukan saran dosis.',
                    ),
                    const SizedBox(height: 15),
                    ...List.generate(6, (index) {
                      final value = index + 1;

                      return _frequencyOption(
                        value,
                        selected == value,
                        () {
                          updateSheet(() {
                            selected = value;
                          });
                        },
                      );
                    }),
                    const SizedBox(height: 12),
                    _sheetSaveButton(
                      enabled: true,
                      onPressed: () {
                        Navigator.pop(sheetContext, selected);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        frequency = result;

        schedules = List.generate(
          frequency,
          (index) => index < schedules.length ? schedules[index] : null,
        );

        reminderModes = List.generate(
          frequency,
          (index) => index < reminderModes.length
              ? reminderModes[index]
              : 'Tepat waktu',
        );
      });
    }
  }

  Widget _frequencyOption(
    int value,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFFE9EDF0),
          ),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$value kali sehari',
                style: const TextStyle(
                  color: appDark,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? appBlue : const Color(0xFFD1D8DC),
            ),
          ],
        ),
      ),
    );
  }

  // BOTTOM SHEET ATURAN MINUM

  Future<void> _openRule() async {
    String selected = selectedRule ?? '';
    final controller = TextEditingController(
      text: ruleController.text,
    );

    final result = await showModalBottomSheet<_RuleData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, updateSheet) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 18,
                  right: 18,
                  top: 15,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 15,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sheetHandle(),
                    const SizedBox(height: 18),
                    _sheetHeader(
                      'Aturan Minum',
                      'Isi hanya jika tercantum di resep atau etiket. Aplikasi tidak mengisi aturan secara otomatis.',
                    ),
                    const SizedBox(height: 12),
                    ...rules.map((rule) {
                      return _ruleOption(
                        rule,
                        selected == rule,
                        () {
                          updateSheet(() {
                            selected = rule;
                          });
                        },
                      );
                    }),
                    if (selected == 'Tulis sendiri') ...[
                      const SizedBox(height: 12),
                      _inputLabel('Aturan minum sesuai resep'),
                      TextField(
                        controller: controller,
                        maxLength: 160,
                        maxLines: 3,
                        decoration: _inputDecoration(
                          'Tuliskan aturan minum',
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _sheetSaveButton(
                      enabled: selected.isNotEmpty &&
                          (selected != 'Tulis sendiri' ||
                              controller.text.trim().isNotEmpty),
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                          _RuleData(
                            selected,
                            controller.text.trim(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    controller.dispose();

    if (result != null) {
      setState(() {
        selectedRule = result.rule;
        ruleController.text = result.customText;
      });
    }
  }

  Widget _ruleOption(
    String title,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF4FF) : Colors.white,
          border: Border.all(
            color: selected ? appBlue : const Color(0xFFE9EDF0),
          ),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: appDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? appBlue : const Color(0xFFD1D8DC),
            ),
          ],
        ),
      ),
    );
  }

  // WAKTU MINUM OBAT

  Widget _buildScheduleSection() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: List.generate(frequency, (index) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: appBlue,
                      size: 19,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        'Jadwal ${index + 1}',
                        style: const TextStyle(
                          color: appDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _selectTime(index),
                      child: Container(
                        width: 95,
                        height: 43,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFFDCE1E5),
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          schedules[index]?.format(context) ?? '',
                          style: const TextStyle(
                            color: appDark,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (index != frequency - 1) _separator(),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _selectTime(int index) async {
    final result = await showTimePicker(
      context: context,
      initialTime: schedules[index] ?? TimeOfDay.now(),
    );

    if (result != null) {
      setState(() {
        schedules[index] = result;
      });
    }
  }

  // PENGINGAT

  Widget _buildReminderSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aktifkan pengingat',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: appDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Waktu pengingat terpisah dari jadwal minum obat.',
                      style: TextStyle(
                        fontSize: 11,
                        color: appGrey,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: reminderEnabled,
                activeTrackColor: appBlue,
                onChanged: (value) {
                  setState(() {
                    reminderEnabled = value;
                  });
                },
              ),
            ],
          ),
          if (reminderEnabled) ...[
            const Divider(height: 20),
            ...List.generate(frequency, (index) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Jadwal ${index + 1} · '
                        '${schedules[index]?.format(context) ?? '—'}',
                        style: const TextStyle(
                          color: appDark,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String>(
                        initialValue: reminderModes[index],
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFFDCE1E5),
                            ),
                          ),
                        ),
                        items: reminderOptions.map((option) {
                          return DropdownMenuItem(
                            value: option,
                            child: Text(
                              option,
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              reminderModes[index] = value;
                            });
                          }
                        },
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

  // KOMPONEN BOTTOM SHEET

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFD5DADD),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _sheetHeader(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: appDark,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: appGrey,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.close,
            color: appDark,
          ),
        ),
      ],
    );
  }

  Widget _sheetSaveButton({
    required bool enabled,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: appBlue,
          disabledBackgroundColor: const Color(0xFFE0E3E5),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
          ),
        ),
        child: const Text(
          'Simpan',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // KOMPONEN UMUM

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: const Color(0xFFE9EDF0),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.02),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  // LANJUT

  void _continue() {
    final name = nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama obat harus diisi.'),
        ),
      );
      return;
    }

    final selectedSchedules =
        schedules.take(frequency).whereType<TimeOfDay>().toList();

    if (selectedSchedules.length != frequency) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi seluruh jadwal minum obat.'),
        ),
      );
      return;
    }

    if (!ongoing && endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tanggal akhir penggunaan obat.'),
        ),
      );
      return;
    }

    final medicine = MedicineModel(
      id: widget.initialMedicine?.id,
      name: name,
      strength: strengthController.text.trim(),
      doseQuantity: doseQuantity,
      doseUnit: doseUnit,
      rule: ruleSummary,
      startDate: startDate,
      endDate: ongoing ? null : endDate,
      ongoing: ongoing,
      reminderEnabled: reminderEnabled,
      frequency: frequency,
      schedules: selectedSchedules,
      reminderModes: reminderModes.take(frequency).toList(),
    );

    Navigator.pop<MedicineModel>(
      context,
      medicine,
    );
  }
}

// MODEL DATA BOTTOM SHEET

class _DoseData {
  final String quantity;
  final String unit;

  const _DoseData(this.quantity, this.unit);
}

class _PeriodData {
  final DateTime start;
  final bool ongoing;
  final DateTime? end;

  const _PeriodData(
    this.start,
    this.ongoing,
    this.end,
  );
}

class _RuleData {
  final String rule;
  final String customText;

  const _RuleData(
    this.rule,
    this.customText,
  );
}
