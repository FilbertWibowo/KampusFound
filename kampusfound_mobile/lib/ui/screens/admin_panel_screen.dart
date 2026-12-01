import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/catalog_controller.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _subTab = 0; // 0 = Rekap Bulanan, 1 = Kategori, 2 = Lokasi
  MonthlyReportModel? _report;
  bool _loadingReport = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReport());
  }

  Future<void> _loadReport() async {
    setState(() => _loadingReport = true);
    try {
      final repo = context.read<CatalogController>().repository;
      final rep = await repo.getMonthlyReport();
      if (mounted) setState(() => _report = rep);
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingReport = false);
    }
  }

  void _showAddCategoryDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Kategori Barang'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nama Kategori', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().length < 2) return;
              final catalog = context.read<CatalogController>();
              await catalog.repository.createCategory(ctrl.text.trim());
              await catalog.fetchCategories();
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAddLocationDialog() {
    final buildingCtrl = TextEditingController();
    final postCtrl = TextEditingController(text: 'Pos Keamanan Utama');
    final picCtrl = TextEditingController(text: 'Petugas Jaga');
    String area = 'Tuguran';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Tambah Lokasi Kampus'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: area,
                decoration: const InputDecoration(labelText: 'Area Kampus', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Tuguran', child: Text('Tuguran')),
                  DropdownMenuItem(value: 'Sidotopo', child: Text('Sidotopo')),
                ],
                onChanged: (v) => setDState(() => area = v ?? 'Tuguran'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: buildingCtrl,
                decoration: const InputDecoration(labelText: 'Nama Gedung', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: postCtrl,
                decoration: const InputDecoration(labelText: 'Pos Keamanan', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: picCtrl,
                decoration: const InputDecoration(labelText: 'Nama Petugas PIC', border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (buildingCtrl.text.trim().length < 3) return;
                final catalog = context.read<CatalogController>();
                await catalog.repository.createLocation(
                  campusArea: area,
                  buildingName: buildingCtrl.text.trim(),
                  securityPostName: postCtrl.text.trim(),
                  picName: picCtrl.text.trim(),
                );
                await catalog.fetchLocations();
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogController>();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Panel Admin Kemahasiswaan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const Text(
          'Rekap bulanan serta pengelolaan kategori dan lokasi kampus',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 16),

        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: const Text('Rekap Bulanan'), selected: _subTab == 0, onSelected: (_) => setState(() => _subTab = 0)),
            ChoiceChip(label: Text('Kategori (${catalog.categories.length})'), selected: _subTab == 1, onSelected: (_) => setState(() => _subTab = 1)),
            ChoiceChip(label: Text('Lokasi (${catalog.locations.length})'), selected: _subTab == 2, onSelected: (_) => setState(() => _subTab = 2)),
          ],
        ),
        const SizedBox(height: 18),

        if (_subTab == 0) _buildMonthlyReport(),
        if (_subTab == 1) _buildCategories(catalog),
        if (_subTab == 2) _buildLocations(catalog),
      ],
    );
  }

  Widget _buildMonthlyReport() {
    if (_loadingReport) {
      return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()));
    }
    final r = _report;
    if (r == null) return const Text('Gagal memuat rekap bulanan.');

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _statCard('Total Barang Temuan', '${r.foundTotal}', const Color(0xFF1E3A8A)),
        _statCard('Tersedia di Pos', '${r.availableTotal}', const Color(0xFF059669)),
        _statCard('Sedang Diklaim', '${r.claimedTotal}', const Color(0xFFD97706)),
        _statCard('Sudah Diserahkan', '${r.handedOverTotal}', const Color(0xFF2563EB)),
        _statCard('Kedaluwarsa (>30 Hr)', '${r.expiredTotal}', const Color(0xFF64748B)),
        _statCard('Laporan Kehilangan', '${r.lostTotal}', const Color(0xFFDC2626)),
        _statCard('Klaim Pending', '${r.pendingClaims}', const Color(0xFFEA580C)),
      ],
    );
  }

  Widget _statCard(String title, String value, Color color) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ],
      ),
    );
  }

  Widget _buildCategories(CatalogController catalog) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ElevatedButton.icon(
          onPressed: _showAddCategoryDialog,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah Kategori'),
        ),
        const SizedBox(height: 12),
        ...catalog.categories.map((c) => Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Slug: ${c.slug}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                  onPressed: () async {
                    try {
                      await catalog.repository.deleteCategory(c.id);
                      await catalog.fetchCategories();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildLocations(CatalogController catalog) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ElevatedButton.icon(
          onPressed: _showAddLocationDialog,
          icon: const Icon(Icons.add_location_alt_outlined, size: 18),
          label: const Text('Tambah Lokasi Kampus'),
        ),
        const SizedBox(height: 12),
        ...catalog.locations.map((l) => Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                title: Text('${l.buildingName} (${l.campusArea})', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${l.securityPostName} • PIC: ${l.picName}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                  onPressed: () async {
                    try {
                      await catalog.repository.deleteLocation(l.id);
                      await catalog.fetchLocations();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                ),
              ),
            )),
      ],
    );
  }
}
