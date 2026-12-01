import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/catalog_controller.dart';
import '../widgets/state_view.dart';
import '../widgets/status_badge.dart';
import 'detail_item_screen.dart';

class ExploreScreen extends StatefulWidget {
  final Function(int, {bool initialIsLost}) onNavigate;

  const ExploreScreen({super.key, required this.onNavigate});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _debouncedQuery = '';
  bool _isLostTab = false;
  int? _selectedCategoryId;
  int? _selectedLocationId;
  String _selectedDateRange = 'all';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() => _debouncedQuery = value.trim().toLowerCase());
    });
  }

  bool _matchesDate(DateTime dt) {
    if (_selectedDateRange == 'all') return true;
    final diff = DateTime.now().difference(dt).inDays;
    if (_selectedDateRange == 'today') return diff <= 1;
    if (_selectedDateRange == '7d') return diff <= 7;
    if (_selectedDateRange == '30d') return diff <= 30;
    return true;
  }

  String _formatDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
  }

  Widget _buildPhotoBanner(String? photoUrl, {bool isLost = false}) {
    return Container(
      height: 165,
      width: double.infinity,
      color: isLost ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF),
      child: (photoUrl != null && photoUrl.isNotEmpty)
          ? Image.network(
              photoUrl,
              fit: BoxFit.cover,
              cacheWidth: 640,
              gaplessPlayback: true,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(child: CircularProgressIndicator(strokeWidth: 2));
              },
              errorBuilder: (_, _, _) => _photoPlaceholder(isLost),
            )
          : _photoPlaceholder(isLost),
    );
  }

  Widget _photoPlaceholder(bool isLost) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          isLost ? Icons.campaign_rounded : Icons.inventory_2_outlined,
          size: 40,
          color: isLost ? const Color(0xFFDC2626) : const Color(0xFF3B5BDB),
        ),
        const SizedBox(height: 6),
        Text(
          isLost ? 'Belum ada foto barang hilang' : 'Belum ada foto barang',
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogController>();
    final categories = catalog.categories;
    final locations = catalog.locations;

    final validCatId = categories.any((c) => c.id == _selectedCategoryId) ? _selectedCategoryId : null;
    final validLocId = locations.any((l) => l.id == _selectedLocationId) ? _selectedLocationId : null;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          catalog.fetchItems(forceRefresh: true),
          catalog.fetchLostItems(forceRefresh: true),
        ]);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'KampusFound — Lost & Found UNTIDAR',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Lihat foto barang temuan yang diamankan petugas atau laporkan barang hilang di kampus.',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => widget.onNavigate(1, initialIsLost: true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              icon: const Icon(Icons.campaign_outlined, size: 18),
                              label: const Text('Lapor Kehilangan'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => widget.onNavigate(1, initialIsLost: false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                              ),
                              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                              label: const Text('Lapor & Upload Foto Temuan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tab Switcher
                  Row(
                    children: [
                      Expanded(
                        child: _tabButton(
                          label: 'Barang Temuan (${catalog.foundItems.length})',
                          active: !_isLostTab,
                          color: const Color(0xFF1E3A8A),
                          onTap: () => setState(() => _isLostTab = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _tabButton(
                          label: 'Barang Hilang (${catalog.lostItems.length})',
                          active: _isLostTab,
                          color: const Color(0xFFDC2626),
                          onTap: () => setState(() => _isLostTab = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Search + Filters
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Cari nama barang, ciri fisik, atau gedung...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: _debouncedQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _debouncedQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            SizedBox(
                              width: 210,
                              child: DropdownButtonFormField<int?>(
                                initialValue: validCatId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Kategori',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<int?>(value: null, child: Text('Semua Kategori')),
                                  ...categories.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name))),
                                ],
                                onChanged: (v) => setState(() => _selectedCategoryId = v),
                              ),
                            ),
                            SizedBox(
                              width: 230,
                              child: DropdownButtonFormField<int?>(
                                initialValue: validLocId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Lokasi Gedung',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: [
                                  const DropdownMenuItem<int?>(value: null, child: Text('Semua Lokasi')),
                                  ...locations.map(
                                    (l) => DropdownMenuItem<int?>(
                                      value: l.id,
                                      child: Text('${l.buildingName} (${l.campusArea})', overflow: TextOverflow.ellipsis),
                                    ),
                                  ),
                                ],
                                onChanged: (v) => setState(() => _selectedLocationId = v),
                              ),
                            ),
                            SizedBox(
                              width: 170,
                              child: DropdownButtonFormField<String>(
                                initialValue: _selectedDateRange,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Tanggal',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('Semua Tanggal')),
                                  DropdownMenuItem(value: 'today', child: Text('Hari Ini')),
                                  DropdownMenuItem(value: '7d', child: Text('7 Hari Terakhir')),
                                  DropdownMenuItem(value: '30d', child: Text('30 Hari Terakhir')),
                                ],
                                onChanged: (v) => setState(() => _selectedDateRange = v ?? 'all'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverToBoxAdapter(
              child: !_isLostTab
                  ? StateView<List<FoundItem>>(
                      state: catalog.itemsState,
                      onRetry: () => catalog.fetchItems(forceRefresh: true),
                      emptyText: 'Belum ada barang temuan tercatat.',
                      builder: (items) => _buildFoundGrid(context, items),
                    )
                  : StateView<List<LostItem>>(
                      state: catalog.lostItemsState,
                      onRetry: () => catalog.fetchLostItems(forceRefresh: true),
                      emptyText: 'Belum ada laporan barang hilang.',
                      builder: (items) => _buildLostGrid(context, items),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool active,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? color : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? color : const Color(0xFFE2E8F0)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildFoundGrid(BuildContext context, List<FoundItem> allItems) {
    final q = _debouncedQuery;
    final filtered = allItems.where((it) {
      if (_selectedCategoryId != null && it.categoryId != _selectedCategoryId) return false;
      if (_selectedLocationId != null && it.locationId != _selectedLocationId) return false;
      if (!_matchesDate(it.foundAt)) return false;
      if (q.isNotEmpty) {
        return it.title.toLowerCase().contains(q) ||
            it.description.toLowerCase().contains(q) ||
            it.buildingName.toLowerCase().contains(q) ||
            it.itemCode.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: Text('Tidak ada barang temuan yang sesuai filter.')),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 680;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 2 : 1,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        mainAxisExtent: 345,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, idx) {
        final item = filtered[idx];
        return RepaintBoundary(
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DetailItemScreen(item: item)),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      _buildPhotoBanner(item.photoUrl, isLost: false),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.categoryName,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: StatusBadge(status: item.status, isCompact: true),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.35),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${item.buildingName} (${item.campusArea})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                                ),
                              ),
                              Text(_formatDate(item.foundAt), style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8))),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF059669)),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        item.securityPostName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF059669)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Text(
                                'Detail & Klaim →',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLostGrid(BuildContext context, List<LostItem> allItems) {
    final q = _debouncedQuery;
    final filtered = allItems.where((it) {
      if (_selectedCategoryId != null && it.categoryId != _selectedCategoryId) return false;
      if (_selectedLocationId != null && it.locationId != _selectedLocationId) return false;
      if (!_matchesDate(it.lostAt)) return false;
      if (q.isNotEmpty) {
        return it.title.toLowerCase().contains(q) ||
            it.description.toLowerCase().contains(q) ||
            it.buildingName.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: Text('Belum ada laporan barang hilang yang sesuai filter.')),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 680;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 2 : 1,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        mainAxisExtent: 345,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, idx) {
        final item = filtered[idx];
        return RepaintBoundary(
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _buildPhotoBanner(item.photoUrl, isLost: true),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.categoryName,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 10,
                      right: 10,
                      child: StatusBadge(status: 'searching', isCompact: true),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), height: 1.35),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${item.buildingName} • ${_formatDate(item.lostAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pelapor: ${item.reporterName}',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                            ),
                            TextButton(
                              onPressed: () => widget.onNavigate(1, initialIsLost: false),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Saya Menemukan!', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
