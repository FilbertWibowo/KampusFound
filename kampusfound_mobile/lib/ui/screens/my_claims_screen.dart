import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/claim_controller.dart';
import '../widgets/state_view.dart';
import '../widgets/status_badge.dart';

class MyClaimsScreen extends StatefulWidget {
  const MyClaimsScreen({super.key});

  @override
  State<MyClaimsScreen> createState() => _MyClaimsScreenState();
}

class _MyClaimsScreenState extends State<MyClaimsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClaimController>().loadMyClaims();
    });
  }

  Future<void> _syncNow() async {
    final ctrl = context.read<ClaimController>();
    final report = await ctrl.syncOfflineDrafts();
    if (!mounted) return;
    final msg = report.offline
        ? 'Masih offline — ${report.remaining} klaim tetap aman di antrean lokal.'
        : 'Sinkronisasi selesai: ${report.sent} terkirim, ${report.failed} ditolak server, ${report.remaining} tersisa.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: report.offline
            ? const Color(0xFFD97706)
            : (report.failed > 0 ? const Color(0xFFDC2626) : const Color(0xFF059669)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final claimCtrl = context.watch<ClaimController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pendingDrafts = claimCtrl.pendingDrafts;

    return RefreshIndicator(
      onRefresh: () async {
        await claimCtrl.syncOfflineDrafts();
        await claimCtrl.loadMyClaims();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161B24) : Colors.white,
              border: Border(
                bottom: BorderSide(color: isDark ? const Color(0xFF262D3D) : const Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.assignment_outlined, color: Color(0xFF1E3A8A), size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Pengajuan Klaim Saya',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        'Pantau status verifikasi barang temuan dan antrean offline Anda',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Antrean Offline Section (SWSL P12 Slide 25 & 29)
          if (pendingDrafts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cloud_upload_outlined, color: Color(0xFFB45309), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Antrean Offline (${pendingDrafts.length} Klaim Menunggu Sinkronisasi)',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: claimCtrl.isSyncing ? null : _syncNow,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: claimCtrl.isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.sync_rounded, size: 16),
                          label: const Text('Sinkronkan', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...pendingDrafts.map((d) {
                      final hasErr = d.lastError != null && d.lastError!.isNotEmpty;
                      final shortRef = d.clientRef.length >= 8 ? d.clientRef.substring(0, 8) : d.clientRef;
                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: hasErr ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${d.itemCode.isNotEmpty ? d.itemCode : "Item #${d.foundItemId}"} — ${d.itemTitle.isNotEmpty ? d.itemTitle : "Pengajuan Klaim"}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => claimCtrl.discardDraft(d.clientRef),
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFFDC2626),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(Icons.delete_outline, size: 16),
                                  label: const Text('Buang', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                            Text(
                              'client_ref: $shortRef... • Jawaban: ${d.verificationAnswer}',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (hasErr) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, size: 15, color: Color(0xFFDC2626)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Ditolak server saat sinkronisasi: ${d.lastError}',
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFB91C1C)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

          // Claims List via StateView (SWSL P12 Slide 22)
          Padding(
            padding: const EdgeInsets.all(20),
            child: StateView<List<ClaimModel>>(
              state: claimCtrl.myClaimsState,
              onRetry: () => claimCtrl.loadMyClaims(),
              emptyText: 'Belum ada klaim yang diajukan.\nBuka Beranda untuk mencari dan mengajukan klaim barang temuan.',
              builder: (claims) => Column(
                children: claims.map((c) => _buildClaimCard(c)).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClaimCard(ClaimModel c) {
    final isApproved = c.status.toLowerCase() == 'approved' || c.status.toLowerCase() == 'disetujui';
    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${c.itemCode} • ${c.ticketCode}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                ),
                StatusBadge(status: c.status, isCompact: true),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              c.itemTitle,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Diajukan pada: ${c.createdAt.toLocal().toString().split(".")[0]}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
            const Divider(height: 16),
            Text(
              'Jawaban Verifikasi: ${c.verificationAnswer}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
            ),
            if (c.satpamNotes != null && c.satpamNotes!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Catatan Satpam: ${c.satpamNotes}',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                ),
              ),
            ],
            if (isApproved) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF059669)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Klaim disetujui! Silakan ambil barang di ${c.securityPostName} dengan membawa KTM.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF065F46)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
