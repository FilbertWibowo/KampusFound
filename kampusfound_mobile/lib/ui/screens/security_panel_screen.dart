import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/catalog_controller.dart';
import '../../state/claim_controller.dart';
import '../../state/notification_controller.dart';
import '../../state/ui_state.dart';
import '../widgets/status_badge.dart';

class SecurityPanelScreen extends StatefulWidget {
  const SecurityPanelScreen({super.key});

  @override
  State<SecurityPanelScreen> createState() => _SecurityPanelScreenState();
}

class _SecurityPanelScreenState extends State<SecurityPanelScreen> {
  int _subTab = 0; // 0 = Verifikasi Klaim, 1 = Serah Terima

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClaimController>().loadSatpamClaims();
    });
  }

  Future<void> _runExpiryCheck() async {
    try {
      final repo = context.read<CatalogController>().repository;
      final count = await repo.runExpiryScheduler();
      if (!mounted) return;
      context.read<CatalogController>().fetchItems(forceRefresh: true);
      context.read<NotificationController>().load();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? '$count barang temuan (>30 hari) ditandai Kedaluwarsa.'
                : 'Tidak ada barang temuan yang melewati batas 30 hari.',
          ),
          backgroundColor: const Color(0xFF1E3A8A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menjalankan scheduler: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showVerifyDialog(ClaimModel claim) {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Verifikasi Klaim ${claim.ticketCode}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Barang: ${claim.itemTitle} (${claim.itemCode})', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Pemohon: ${claim.userName} (${claim.userNpm})'),
            const SizedBox(height: 8),
            Text('Jawaban Verifikasi:\n${claim.verificationAnswer}'),
            const SizedBox(height: 6),
            Text('Bukti Tambahan:\n${claim.ownershipProof}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan / Alasan Petugas',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: () async {
              await context.read<ClaimController>().verifyClaim(
                claimId: claim.id,
                status: 'rejected',
                notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : 'Bukti kepemilikan tidak cocok.',
              );
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Tolak'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669), foregroundColor: Colors.white),
            onPressed: () async {
              await context.read<ClaimController>().verifyClaim(
                claimId: claim.id,
                status: 'approved',
                notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : 'Bukti cocok. Silakan ambil barang di pos.',
              );
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
  }

  void _showHandoverDialog(ClaimModel claim) {
    final nameCtrl = TextEditingController(text: claim.userName);
    final nimCtrl = TextEditingController(text: claim.userNpm);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Catat Serah Terima ${claim.itemCode}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Penerima (sesuai KTM)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nimCtrl,
              decoration: const InputDecoration(labelText: 'NIM / NIP Penerima', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || nimCtrl.text.trim().isEmpty) return;
              await context.read<ClaimController>().confirmHandover(
                claimId: claim.id,
                recipientName: nameCtrl.text.trim(),
                recipientNim: nimCtrl.text.trim(),
              );
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Serah terima berhasil dicatat. Status barang: Diserahkan.'),
                    backgroundColor: Color(0xFF059669),
                  ),
                );
              }
            },
            child: const Text('Simpan Serah Terima'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final claimCtrl = context.watch<ClaimController>();
    final state = claimCtrl.satpamClaimsState;

    List<ClaimModel> allClaims = [];
    if (state is UiSuccess<List<ClaimModel>>) {
      allClaims = state.data;
    }

    final pendingClaims = allClaims.where((c) => c.status == 'pending').toList();
    final approvedClaims = allClaims.where((c) => c.status == 'approved').toList();
    final displayed = _subTab == 0 ? pendingClaims : approvedClaims;

    return RefreshIndicator(
      onRefresh: () => claimCtrl.loadSatpamClaims(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panel Petugas Keamanan',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Verifikasi klaim mahasiswa dan catat serah terima barang',
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _runExpiryCheck,
                icon: const Icon(Icons.schedule, size: 16),
                label: const Text('Cek Kedaluwarsa 30 Hari'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('Perlu Verifikasi (${pendingClaims.length})')),
                  selected: _subTab == 0,
                  onSelected: (_) => setState(() => _subTab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Center(child: Text('Siap Serah Terima (${approvedClaims.length})')),
                  selected: _subTab == 1,
                  onSelected: (_) => setState(() => _subTab = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (state is UiLoading<List<ClaimModel>>)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else if (displayed.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Center(
                child: Text(
                  _subTab == 0 ? 'Tidak ada klaim menunggu verifikasi.' : 'Tidak ada barang siap serah terima.',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            ...displayed.map((c) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${c.itemCode} • ${c.userName} (${c.userNpm})',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                          ),
                          StatusBadge(status: c.status, isCompact: true),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(c.itemTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('Jawaban: ${c.verificationAnswer}', style: const TextStyle(fontSize: 13)),
                      Text('Bukti: ${c.ownershipProof}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _subTab == 0
                            ? ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white),
                                onPressed: () => _showVerifyDialog(c),
                                child: const Text('Verifikasi Klaim'),
                              )
                            : ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF059669), foregroundColor: Colors.white),
                                onPressed: () => _showHandoverDialog(c),
                                icon: const Icon(Icons.handshake_outlined, size: 18),
                                label: const Text('Catat Serah Terima'),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
