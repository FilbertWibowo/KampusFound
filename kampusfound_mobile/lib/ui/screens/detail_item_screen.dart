import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/auth_controller.dart';
import '../../state/catalog_controller.dart';
import '../widgets/status_badge.dart';
import 'claim_form_dialog.dart';

class DetailItemScreen extends StatelessWidget {
  final FoundItem item;

  const DetailItemScreen({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final isStaff = user?.isStaff ?? false;
    final isHandedOver = item.status == 'handed_over';
    final isExpired = item.status == 'expired';
    final canClaim = !isStaff && !isHandedOver && !isExpired;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Text(item.itemCode, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: StatusBadge(status: item.status, isCompact: true)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Photo Card
                Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: (item.photoUrl != null && item.photoUrl!.isNotEmpty)
                      ? Image.network(
                          item.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.image_not_supported_outlined, size: 48, color: Color(0xFF94A3B8)),
                          ),
                        )
                      : const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inventory_2_outlined, size: 48, color: Color(0xFF3B5BDB)),
                              SizedBox(height: 8),
                              Text('Tidak ada foto terlampir', style: TextStyle(color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 16),

                // Main Info Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Chip(
                            backgroundColor: const Color(0xFFEFF6FF),
                            side: BorderSide.none,
                            label: Text(
                              item.categoryName,
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                            ),
                          ),
                          Chip(
                            backgroundColor: const Color(0xFFFFFBEB),
                            side: BorderSide.none,
                            label: Text(
                              'Kampus ${item.campusArea}',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFFB45309)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.title,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Dilaporkan oleh ${item.reporterName} • ${item.foundAt.toLocal().toString().split(".")[0]}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const Divider(height: 24),
                      const Text('Deskripsi & Ciri Fisik:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(item.description, style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155), height: 1.5)),
                      const SizedBox(height: 12),
                      Text(
                        'Titik Penemuan: ${item.specificSpot} (${item.buildingName})',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Pos Keamanan Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: Color(0xFF059669), size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Disimpan di Pos Keamanan:', style: TextStyle(fontSize: 11.5, color: Color(0xFF065F46))),
                            Text(
                              item.securityPostName,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF064E3B)),
                            ),
                            Text('Petugas PIC: ${item.picName}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF047857))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (item.verificationQuestion.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pertanyaan Verifikasi Kepemilikan:',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.verificationQuestion,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),

                // Action / Status Banner
                if (canClaim)
                  ElevatedButton.icon(
                    onPressed: () async {
                      await showDialog(
                        context: context,
                        builder: (_) => ClaimFormDialog(item: item),
                      );
                      if (context.mounted) {
                        context.read<CatalogController>().fetchItems(forceRefresh: true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.verified_outlined, size: 20),
                    label: const Text(
                      'Ini Barang Saya — Ajukan Klaim Kepemilikan',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                    ),
                  )
                else if (isHandedOver)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle, color: Color(0xFF059669)),
                        SizedBox(width: 8),
                        Text(
                          'Barang ini sudah diserahkan kepada pemiliknya.',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF065F46)),
                        ),
                      ],
                    ),
                  )
                else if (isExpired)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: const Center(
                      child: Text(
                        'Barang ini berstatus Kedaluwarsa (>30 hari tanpa klaim).',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
