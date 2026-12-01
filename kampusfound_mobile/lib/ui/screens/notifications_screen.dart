import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/notification_controller.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationController>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<NotificationController>();

    return RefreshIndicator(
      onRefresh: () => ctrl.load(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notifikasi & Pencocokan Otomatis',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  Text(
                    'Pemberitahuan kecocokan barang dan perubahan status klaim',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              if (ctrl.unreadCount > 0)
                TextButton.icon(
                  onPressed: () => ctrl.markAllRead(),
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text('Tandai Dibaca'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (ctrl.isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (ctrl.items.isEmpty)
            Container(
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.notifications_none_rounded, size: 48, color: Color(0xFF94A3B8)),
                  SizedBox(height: 10),
                  Text('Belum ada notifikasi', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text(
                    'Saat ada barang temuan yang cocok dengan laporan kehilangan Anda atau status klaim berubah, notifikasi akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else
            ...ctrl.items.map((n) {
              final isMatch = n.type == 'auto_match';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: n.isRead ? Colors.white : const Color(0xFFEFF6FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: n.isRead ? const Color(0xFFE2E8F0) : const Color(0xFF93C5FD)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: isMatch ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                        child: Icon(
                          isMatch ? Icons.auto_awesome_rounded : Icons.notifications_active_outlined,
                          color: isMatch ? const Color(0xFF059669) : const Color(0xFF1E3A8A),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    n.title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ),
                                if (n.matchScore != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF059669),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Cocok ${n.matchScore}%',
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(n.body, style: const TextStyle(fontSize: 13, color: Color(0xFF334155))),
                            const SizedBox(height: 6),
                            Text(
                              n.createdAt.toLocal().toString().split('.')[0],
                              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                            ),
                          ],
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
