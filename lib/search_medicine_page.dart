import 'package:flutter/material.dart';
import 'add_medicine_detail_page.dart';
import 'models/medicine_model.dart';

const Color searchBlue = Color(0xFF399BE8);
const Color searchDark = Color(0xFF35464B);
const Color searchGrey = Color(0xFF929B9E);

class SearchMedicinePage extends StatefulWidget {
  const SearchMedicinePage({super.key});

  @override
  State<SearchMedicinePage> createState() => _SearchMedicinePageState();
}

class _SearchMedicinePageState extends State<SearchMedicinePage> {
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';

  // Katalog contoh untuk prototype.
  // Bukan rekomendasi penggunaan obat.
  final List<_MedicineCatalogItem> catalog = [
    _MedicineCatalogItem(
      name: 'Paracetamol',
      description: '500 mg · Tablet',
    ),
    _MedicineCatalogItem(
      name: 'Paracetamol',
      description: '120 mg/5 mL · Sirup',
    ),
    _MedicineCatalogItem(
      name: 'Ibuprofen',
      description: '200 mg · Tablet',
    ),
    _MedicineCatalogItem(
      name: 'Amoxicillin',
      description: '500 mg · Kapsul',
    ),
    _MedicineCatalogItem(
      name: 'Cetirizine',
      description: '10 mg · Tablet',
    ),
    _MedicineCatalogItem(
      name: 'Omeprazole',
      description: '20 mg · Kapsul',
    ),
    _MedicineCatalogItem(
      name: 'Vitamin C',
      description: '500 mg · Tablet',
    ),
  ];

  List<_MedicineCatalogItem> get searchResults {
    if (searchQuery.trim().length < 2) {
      return [];
    }

    return catalog.where((medicine) {
      return medicine.name
          .toLowerCase()
          .contains(searchQuery.trim().toLowerCase());
    }).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  15,
                  22,
                  15,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cari obat sesuai informasi pada kemasan atau resep.',
                      style: TextStyle(
                        color: searchDark,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ketik minimal 2 huruf. Katalog pada prototype ini berisi data contoh.',
                      style: TextStyle(
                        color: searchGrey,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (searchQuery.trim().length >= 2) _buildSearchResults(),
                    const SizedBox(height: 12),
                    _buildManualButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HEADER DAN KOLOM PENCARIAN

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        15,
        12,
        15,
        22,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFEBF1FF),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            constraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
            icon: const Icon(
              Icons.arrow_back,
              color: searchDark,
              size: 27,
            ),
          ),
          const SizedBox(height: 25),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Cari nama obat yang dikonsumsi',
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.3,
                    fontWeight: FontWeight.bold,
                    color: searchDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildMedicineIllustration(),
            ],
          ),
          const SizedBox(height: 25),
          Container(
            height: 49,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: const Color(0xFFD5DADD),
              ),
            ),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Coba ketik: paracetamol',
                hintStyle: const TextStyle(
                  color: searchGrey,
                  fontSize: 15,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {
                            searchQuery = '';
                          });
                        },
                        icon: const Icon(
                          Icons.close,
                          color: searchGrey,
                          size: 19,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ILUSTRASI OBAT

  Widget _buildMedicineIllustration() {
    return Container(
      width: 91,
      height: 105,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.medication_outlined,
            size: 63,
            color: searchBlue,
          ),
          Positioned(
            right: 0,
            bottom: 16,
            child: Container(
              width: 39,
              height: 39,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search,
                size: 35,
                color: searchBlue,
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 15,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFFFD85C),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 2,
            top: 22,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFFE84C91),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // HASIL PENCARIAN

  Widget _buildSearchResults() {
    final results = searchResults;

    if (results.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text(
          'Obat tidak ditemukan dalam katalog contoh. '
          'Silakan masukkan nama obat secara manual.',
          style: TextStyle(
            color: searchGrey,
            fontSize: 13,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hasil Pencarian',
          style: TextStyle(
            color: searchDark,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: const Color(0xFFE8EDF0),
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: List.generate(results.length, (index) {
              final medicine = results[index];

              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF5FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.medication_outlined,
                        color: searchBlue,
                      ),
                    ),
                    title: Text(
                      medicine.name,
                      style: const TextStyle(
                        color: searchDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      medicine.description,
                      style: const TextStyle(
                        color: searchGrey,
                        fontSize: 11,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: searchGrey,
                    ),
                    onTap: () async {
                      final result = await Navigator.push<MedicineModel>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddMedicineDetailPage(
                            initialName: medicine.name,
                            initialStrength: medicine.description,
                          ),
                        ),
                      );

                      if (result != null && mounted) {
                        Navigator.pop(context, result);
                      }
                    },
                  ),
                  if (index != results.length - 1)
                    const Divider(
                      height: 1,
                      indent: 60,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  // MASUKKAN OBAT SECARA MANUAL

  Widget _buildManualButton() {
    return SizedBox(
      width: double.infinity,
      height: 49,
      child: OutlinedButton.icon(
        onPressed: _manualEntry,
        icon: const Icon(
          Icons.edit_outlined,
          size: 20,
        ),
        label: const Text(
          'Masukkan Secara Manual',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: searchBlue,
          side: const BorderSide(
            color: searchBlue,
            width: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
          ),
        ),
      ),
    );
  }

  Future<void> _manualEntry() async {
    final result = await Navigator.push<MedicineModel>(
      context,
      MaterialPageRoute(
        builder: (context) => const AddMedicineDetailPage(),
      ),
    );

    if (result != null && mounted) {
      Navigator.pop(context, result);
    }
  }

  Future<void> _openAddMedicine([
    _MedicineCatalogItem? selected,
  ]) async {
    final result = await Navigator.push<MedicineModel>(
      context,
      MaterialPageRoute<MedicineModel>(
        builder: (context) => AddMedicineDetailPage(
          initialName: selected?.name ?? '',
          initialStrength: selected?.description ?? '',
        ),
      ),
    );

    if (result != null && mounted) {
      Navigator.pop<MedicineModel>(context, result);
    }
  }
} // PENUTUP _SearchMedicinePageState

// MODEL KATALOG OBAT
class _MedicineCatalogItem {
  const _MedicineCatalogItem({
    required this.name,
    required this.description,
  });

  final String name;
  final String description;
}
