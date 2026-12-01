import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isCompact;

  const StatusBadge({
    super.key,
    required this.status,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;
    String label;

    switch (status.toLowerCase()) {
      case 'available':
      case 'diamankan':
      case 'tersedia':
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        icon = Icons.verified_user_rounded;
        label = 'Diamankan Satpam';
        break;
      case 'searching':
      case 'dicari':
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        icon = Icons.search_rounded;
        label = 'Sedang Dicari';
        break;
      case 'pending':
      case 'claimed':
      case 'klaim_diproses':
      case 'menunggu_verifikasi':
        bg = const Color(0xFFFFFBEB);
        fg = const Color(0xFFD97706);
        icon = Icons.hourglass_top_rounded;
        label = 'Verifikasi Klaim';
        break;
      case 'approved':
      case 'disetujui':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        icon = Icons.check_circle_rounded;
        label = 'Siap Diambil';
        break;
      case 'rejected':
      case 'ditolak':
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        icon = Icons.cancel_rounded;
        label = 'Ditolak';
        break;
      case 'handed_over':
      case 'diserahkan':
      case 'selesai':
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        icon = Icons.assignment_turned_in_rounded;
        label = 'Telah Diserahkan';
        break;
      case 'expired':
      case 'kedaluwarsa':
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF64748B);
        icon = Icons.history_toggle_off_rounded;
        label = 'Kedaluwarsa';
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF64748B);
        icon = Icons.info_outline_rounded;
        label = status;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 10,
        vertical: isCompact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isCompact ? 12 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: isCompact ? 11 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
