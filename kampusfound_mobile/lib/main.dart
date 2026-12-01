import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/api_client.dart';
import 'core/theme/app_theme.dart';
import 'data/kampusfound_repository.dart';
import 'platform/flutter_stores.dart';
import 'state/auth_controller.dart';
import 'state/catalog_controller.dart';
import 'state/claim_controller.dart';
import 'state/notification_controller.dart';
import 'ui/screens/admin_panel_screen.dart';
import 'ui/screens/create_report_screen.dart';
import 'ui/screens/explore_screen.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/my_claims_screen.dart';
import 'ui/screens/notifications_screen.dart';
import 'ui/screens/security_panel_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient();
  final tokenStore = FlutterSecureTokenStore();
  final cacheStore = SharedPrefsKeyValueStore();

  final repository = KampusFoundRepository(
    api: apiClient,
    cache: cacheStore,
  );

  final authController = AuthController(
    api: apiClient,
    tokenStore: tokenStore,
    cache: cacheStore,
  );

  final catalogController = CatalogController(repository: repository);
  final claimController = ClaimController(repository: repository);
  final notifController = NotificationController(repository: repository);

  await authController.initialize();
  if (authController.isAuthenticated) {
    catalogController.initialize();
    claimController.loadMyClaims();
    notifController.load();
  }

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: catalogController),
        ChangeNotifierProvider.value(value: claimController),
        ChangeNotifierProvider.value(value: notifController),
      ],
      child: const KampusFoundApp(),
    ),
  );
}

class KampusFoundApp extends StatelessWidget {
  const KampusFoundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KampusFound - Lost & Found Mahasiswa UNTIDAR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (auth.isAuthenticated) {
      return const KampusFoundShell();
    }
    return const LoginScreen();
  }
}

class KampusFoundShell extends StatefulWidget {
  const KampusFoundShell({super.key});

  @override
  State<KampusFoundShell> createState() => _KampusFoundShellState();
}

class _KampusFoundShellState extends State<KampusFoundShell> {
  int _index = 0;
  bool _initialIsLost = true;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Auto-sync offline queue whenever app resumes (SWSL P12 Slide 24)
    _lifecycle = AppLifecycleListener(onResume: _autoSyncPending);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CatalogController>().initialize();
      context.read<ClaimController>().loadMyClaims();
      context.read<NotificationController>().load();
      _autoSyncPending();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _autoSyncPending() async {
    if (!mounted) return;
    final claimCtrl = context.read<ClaimController>();
    await claimCtrl.updatePendingCount();
    if (claimCtrl.pendingDraftsCount > 0) {
      final report = await claimCtrl.syncOfflineDrafts();
      if (mounted && report.sent > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${report.sent} klaim dari antrean offline berhasil disinkronkan!'),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    }
  }

  Future<void> _toggleOfflineSimulation() async {
    final api = context.read<ApiClient>();
    setState(() {
      api.simulateOffline = !api.simulateOffline;
    });
    if (!api.simulateOffline) {
      await _autoSyncPending();
      if (mounted) {
        context.read<CatalogController>().fetchItems(forceRefresh: true);
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Simulasi Mode Offline aktif — membaca cache lokal & menyimpan klaim ke antrean offline.'),
          backgroundColor: Color(0xFFD97706),
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthController>();
    final pendingCount = context.read<ClaimController>().pendingDraftsCount;

    if (pendingCount > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Keluar dengan Antrean Offline?'),
          content: Text(
            'Masih ada $pendingCount pengajuan klaim di antrean offline yang belum terkirim ke server. '
            'Apakah Anda yakin ingin keluar sekarang?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Tetap Keluar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    await auth.logout();
  }

  void _navigate(int idx, {bool initialIsLost = true}) {
    setState(() {
      _index = idx;
      _initialIsLost = initialIsLost;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final notif = context.watch<NotificationController>();
    final claimCtrl = context.watch<ClaimController>();
    final api = context.read<ApiClient>();
    final user = auth.user;
    final role = user?.role ?? 'mahasiswa';
    final isWide = MediaQuery.of(context).size.width >= 840;

    final destinations = <(String, IconData, IconData, Widget)>[
      ('Cari Barang', Icons.search_outlined, Icons.search_rounded, ExploreScreen(onNavigate: _navigate)),
      (
        'Lapor',
        Icons.add_circle_outline,
        Icons.add_circle_rounded,
        CreateReportScreen(
          key: ValueKey(_initialIsLost),
          onNavigate: (i) => _navigate(i),
          initialIsLost: _initialIsLost,
        ),
      ),
      if (role == 'mahasiswa')
        ('Klaim Saya', Icons.assignment_outlined, Icons.assignment_rounded, const MyClaimsScreen()),
      if (role == 'satpam')
        ('Verifikasi', Icons.security_outlined, Icons.security_rounded, const SecurityPanelScreen()),
      if (role == 'admin')
        ('Admin', Icons.admin_panel_settings_outlined, Icons.admin_panel_settings_rounded, const AdminPanelScreen()),
      ('Notifikasi', Icons.notifications_outlined, Icons.notifications_rounded, const NotificationsScreen()),
    ];

    if (_index >= destinations.length) _index = 0;

    final roleLabel = role == 'satpam'
        ? 'Petugas Keamanan'
        : (role == 'admin' ? 'Admin Kemahasiswaan' : 'Mahasiswa');

    Widget buildNavIcon(String label, IconData icon) {
      if (label == 'Notifikasi' && notif.unreadCount > 0) {
        return Badge.count(count: notif.unreadCount, child: Icon(icon));
      }
      if (label == 'Klaim Saya' && claimCtrl.pendingDraftsCount > 0) {
        return Badge.count(
          count: claimCtrl.pendingDraftsCount,
          backgroundColor: const Color(0xFFD97706),
          child: Icon(icon),
        );
      }
      return Icon(icon);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo_untidar.png',
              width: 32,
              height: 32,
              errorBuilder: (_, _, _) => const Icon(Icons.school, color: Color(0xFF1E3A8A)),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KampusFound',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E3A8A)),
                ),
                Text(
                  'Lost & Found Universitas Tidar',
                  style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Offline mode simulation toggle (untuk uji mode pesawat & sinkronisasi P12)
          Tooltip(
            message: api.simulateOffline ? 'Matikan Simulasi Offline & Sinkronkan' : 'Aktifkan Simulasi Mode Offline',
            child: InkWell(
              onTap: _toggleOfflineSimulation,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: api.simulateOffline ? const Color(0xFFFEF3C7) : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: api.simulateOffline ? const Color(0xFFF59E0B) : const Color(0xFFA7F3D0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      api.simulateOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                      size: 15,
                      color: api.simulateOffline ? const Color(0xFFB45309) : const Color(0xFF059669),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      api.simulateOffline ? 'Offline' : 'Online',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: api.simulateOffline ? const Color(0xFFB45309) : const Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Chip(
                  backgroundColor: const Color(0xFFF1F5F9),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  label: Text(
                    '${user?.name ?? "Pengguna"} • $roleLabel',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF64748B)),
            onPressed: _confirmLogout,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: _index,
              onDestinationSelected: (i) => _navigate(i),
              labelType: NavigationRailLabelType.all,
              selectedIconTheme: const IconThemeData(color: Color(0xFF1E3A8A)),
              selectedLabelTextStyle: const TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold, fontSize: 12),
              destinations: destinations.map((d) {
                return NavigationRailDestination(
                  icon: buildNavIcon(d.$1, d.$2),
                  selectedIcon: buildNavIcon(d.$1, d.$3),
                  label: Text(d.$1),
                );
              }).toList(),
            ),
          if (isWide) const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: destinations[_index].$4,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              backgroundColor: Colors.white,
              selectedIndex: _index,
              onDestinationSelected: (i) => _navigate(i),
              destinations: destinations.map((d) {
                return NavigationDestination(
                  icon: buildNavIcon(d.$1, d.$2),
                  selectedIcon: buildNavIcon(d.$1, d.$3),
                  label: d.$1,
                );
              }).toList(),
            ),
    );
  }
}
