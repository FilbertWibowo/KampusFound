import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models.dart';
import '../../state/claim_controller.dart';

class ClaimFormDialog extends StatefulWidget {
  final FoundItem item;

  const ClaimFormDialog({super.key, required this.item});

  @override
  State<ClaimFormDialog> createState() => _ClaimFormDialogState();
}

class _ClaimFormDialogState extends State<ClaimFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _answerController = TextEditingController();
  final _proofController = TextEditingController();
  final _contactController = TextEditingController();
  String? _serverGeneralError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClaimController>().clearFieldErrors();
    });
  }

  @override
  void dispose() {
    _answerController.dispose();
    _proofController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submitClaim() async {
    setState(() => _serverGeneralError = null);
    if (!_formKey.currentState!.validate()) return;

    final claimCtrl = context.read<ClaimController>();
    final draft = ClaimDraft(
      foundItemId: widget.item.id,
      itemTitle: widget.item.title,
      itemCode: widget.item.itemCode,
      verificationAnswer: _answerController.text.trim(),
      evidenceNote: _proofController.text.trim(),
      contactWhatsapp: _contactController.text.trim(),
    );

    final outcome = await claimCtrl.submitClaim(draft);
    if (!mounted) return;

    // On 422/409 validation or conflict error, keep dialog open and show per-field server errors (P12 Slide 29)
    if (!outcome.isSuccess) {
      setState(() => _serverGeneralError = outcome.message ?? 'Gagal mengajukan klaim.');
      return;
    }

    Navigator.pop(context);

    if (outcome.isQueuedOffline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koneksi offline: Klaim disimpan ke antrean lokal dan akan disinkronkan otomatis saat online.'),
          backgroundColor: Color(0xFFD97706),
          duration: Duration(seconds: 5),
        ),
      );
    } else if (outcome.alreadyRecorded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Klaim untuk ${widget.item.itemCode} sudah tercatat sebelumnya (idempoten).'),
          backgroundColor: const Color(0xFF1E3A8A),
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Klaim untuk ${widget.item.itemCode} berhasil diajukan! Menunggu verifikasi satpam.'),
          backgroundColor: const Color(0xFF059669),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimCtrl = context.watch<ClaimController>();
    final serverErrors = claimCtrl.fieldErrors;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.verified_user_rounded, color: Color(0xFF1E3A8A), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Formulir Klaim Kepemilikan',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                            ),
                            Text(
                              '${widget.item.itemCode} — ${widget.item.title}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),

                  if (_serverGeneralError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, size: 18, color: Color(0xFFDC2626)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _serverGeneralError!,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF991B1B)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  if (widget.item.verificationQuestion.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pertanyaan Verifikasi:',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.item.verificationQuestion,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  const Text(
                    'Jawaban Pertanyaan Verifikasi *',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _answerController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Jawab pertanyaan di atas sedetail mungkin...',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.all(12),
                      errorText: serverErrors['verification_answer'],
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 5) {
                        return 'Jawaban verifikasi minimal 5 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Bukti Kepemilikan Tambahan *',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _proofController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Misal: ciri fisik khusus, nomor stiker, isi dompet, atau foto dokumen pendukung...',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.all(12),
                      errorText: serverErrors['evidence_note'],
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 3) {
                        return 'Deskripsi bukti minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Nomor WhatsApp Aktif *',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: '081234567890',
                      prefixIcon: const Icon(Icons.phone_android_rounded, size: 18),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.all(12),
                      errorText: serverErrors['contact_whatsapp'],
                    ),
                    validator: (val) {
                      if (val == null || val.trim().length < 8) {
                        return 'Nomor WhatsApp valid diperlukan';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: claimCtrl.isSubmitting ? null : () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: claimCtrl.isSubmitting ? null : _submitClaim,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        child: claimCtrl.isSubmitting
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text('Kirim Pengajuan Klaim'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
