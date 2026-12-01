// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:kampusfound_mobile/core/api_client.dart';
import 'package:kampusfound_mobile/core/api_exception.dart';
import 'package:kampusfound_mobile/core/uuid.dart';
import 'package:kampusfound_mobile/data/kampusfound_repository.dart';
import 'package:kampusfound_mobile/data/models.dart';
import 'package:kampusfound_mobile/data/stores.dart';

/// Skrip Uji Integrasi Nyata Client <-> Backend KampusFound v0.4.0 (SWSL Pertemuan 12 Slide 31)
/// Menjalankan 16 skenario end-to-end langsung terhadap http://127.0.0.1:8000/api/v1
Future<void> main() async {
  const baseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8000/api/v1');
  print('=== UJI INTEGRASI NYATA KAMPUSFOUND (SWSL P12) ===');
  print('Target API: $baseUrl\n');

  int passed = 0;
  int failed = 0;

  Future<void> runCase(int no, String name, Future<String> Function() fn) async {
    try {
      final detail = await fn();
      passed++;
      print('[LULUS] #$no $name -> $detail');
    } catch (e) {
      failed++;
      print('[GAGAL] #$no $name -> $e');
    }
  }

  final apiMhs = ApiClient(baseUrl: baseUrl);
  final cacheMhs = MemoryKeyValueStore();
  final repoMhs = KampusFoundRepository(api: apiMhs, cache: cacheMhs);

  final apiMhs2 = ApiClient(baseUrl: baseUrl);
  final apiSatpam = ApiClient(baseUrl: baseUrl);

  int createdFoundId = 0;
  int createdClaimId = 0;
  final String runTag = DateTime.now().millisecondsSinceEpoch.toString().substring(7);

  // 1. Health Check
  await runCase(1, 'Health Check API v0.4.0', () async {
    final res = await apiMhs.get('/health');
    if (res.statusCode != 200) throw 'Expected 200, got ${res.statusCode}';
    return 'HTTP 200 (${res['data']['version']})';
  });

  // 2. Login gagal -> 401 UnauthorizedException
  await runCase(2, 'Login dengan sandi salah (HTTP 401)', () async {
    try {
      await apiMhs.post('/auth/login', body: {
        'email': 'filbert.wibowo@students.untidar.ac.id',
        'password': 'SandiSalahBanget999',
      });
      throw 'Seharusnya gagal 401';
    } on UnauthorizedException catch (e) {
      return 'UnauthorizedException: ${e.message}';
    }
  });

  // 3. Login Mahasiswa (Filbert), Mahasiswa 2 (Satrio), dan Satpam
  await runCase(3, 'Login Mahasiswa, Mahasiswa 2 & Satpam (HTTP 200 + Bearer Token)', () async {
    final r1 = await apiMhs.post('/auth/login', body: {
      'email': 'filbert.wibowo@students.untidar.ac.id',
      'password': 'KampusFound2026!',
      'device_name': 'uji_integrasi_dart',
    });
    apiMhs.setAuthToken(r1['data']['token'] as String);

    final r2 = await apiMhs2.post('/auth/login', body: {
      'email': 'satrio@students.untidar.ac.id',
      'password': 'KampusFound2026!',
      'device_name': 'uji_integrasi_dart',
    });
    apiMhs2.setAuthToken(r2['data']['token'] as String);

    final r3 = await apiSatpam.post('/auth/login', body: {
      'email': 'satpam@untidar.ac.id',
      'password': 'KampusFound2026!',
      'device_name': 'uji_integrasi_dart',
    });
    apiSatpam.setAuthToken(r3['data']['token'] as String);

    return '3 token aktif diperoleh (mahasiswa, mahasiswa2, satpam)';
  });

  // 4. Baca katalog barang temuan + simpan cache lokal
  await runCase(4, 'GET /found-items + simpan cache lokal', () async {
    final fetched = await repoMhs.getFoundItems(forceRefresh: true);
    if (fetched.fromCache || fetched.data.isEmpty) throw 'Katalog kosong atau bukan dari jaringan';
    return '${fetched.data.length} barang temuan dimuat dari server (fromCache=false)';
  });

  // 5. Simulasi Offline baca katalog -> fallback cache lokal
  await runCase(5, 'Mode Offline: GET /found-items jatuh ke cache lokal', () async {
    apiMhs.simulateOffline = true;
    final fetched = await repoMhs.getFoundItems(forceRefresh: true);
    apiMhs.simulateOffline = false;
    if (!fetched.fromCache || fetched.data.isEmpty) throw 'Gagal fallback ke cache';
    return 'fromCache=true, ${fetched.data.length} item tampil (${fetched.staleWarning})';
  });

  // 6. Buat barang temuan baru (+ Auto-Matching) dan verifikasi upload foto
  await runCase(6, 'POST /upload (foto PNG) + POST /found-items + Auto-Matching', () async {
    // 1x1 PNG minimal valid (>64 bytes padded comment)
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    final padded = <int>[...pngBytes, ...List.filled(32, 0)];
    final photoUrl = await repoMhs.uploadPhoto(filename: 'uji_$runTag.png', bytes: padded);
    final res = await apiSatpam.post('/found-items', body: {
      'title': 'Flashdisk Sandisk 64GB Hitam Uji $runTag',
      'description': 'Tertinggal di meja praktikum lab komputer SWSL lantai 4 FT-03.',
      'specific_spot': 'Lab Komputer Lantai 4 FT-03',
      'verification_question': 'Sebutkan nama folder tugas di dalam flashdisk.',
      'category_id': 3,
      'location_id': 2,
      'photo_url': photoUrl,
      'client_ref': 'found-uji-$runTag',
    });
    createdFoundId = (res['data']['id'] as num).toInt();
    final matches = res['data']['matches_found'];
    return 'HTTP 201 item #$createdFoundId, foto terunggah, auto-match=$matches';
  });

  // 7. Validasi gagal HTTP 422 pada POST /claims
  await runCase(7, 'POST /claims dengan payload tidak valid (HTTP 422)', () async {
    final out = await repoMhs.submitClaim(ClaimDraft(
      foundItemId: createdFoundId,
      verificationAnswer: 'ok',
      evidenceNote: 'a',
    ));
    if (out.isSuccess || out.fieldErrors.isEmpty) throw 'Seharusnya 422 dengan fieldErrors';
    return 'ValidationException fields=${out.fieldErrors.keys.join(", ")}';
  });

  // 8. Pengajuan klaim valid + Idempotensi client_ref (201 lalu 200)
  await runCase(8, 'POST /claims idempoten dengan client_ref sama (201 -> 200)', () async {
    final ref = generateUuidV4();
    final draft = ClaimDraft(
      foundItemId: createdFoundId,
      verificationAnswer: 'Folder tugas SWSL Kelompok 4 berisi laporan PDF',
      evidenceNote: 'Foto bukti kepemilikan dan isi direktori',
      clientRef: ref,
    );
    final first = await repoMhs.submitClaim(draft);
    final second = await repoMhs.submitClaim(draft);
    if (!first.isSuccess || first.alreadyRecorded) throw 'Pengiriman pertama harus 201 baru';
    if (!second.isSuccess || !second.alreadyRecorded) throw 'Replay kedua harus 200 alreadyRecorded';
    createdClaimId = first.claim!.id;
    return 'Kirim #1=201 (claim #$createdClaimId), Replay #2=200 alreadyRecorded=true (nol duplikasi)';
  });

  // 9. Konflik HTTP 409 saat klaim ganda aktif dengan client_ref berbeda
  await runCase(9, 'POST /claims duplikat aktif dengan client_ref berbeda (HTTP 409)', () async {
    final out = await repoMhs.submitClaim(ClaimDraft(
      foundItemId: createdFoundId,
      verificationAnswer: 'Jawaban duplikat untuk barang yang sama',
      evidenceNote: 'Bukti kedua',
      clientRef: generateUuidV4(),
    ));
    if (out.isSuccess) throw 'Seharusnya 409 Conflict';
    return 'ConflictException: ${out.message}';
  });

  // 10. OWASP API1 Object-Level Authorization: Mahasiswa 2 coba akses klaim milik Mahasiswa 1 -> 403
  await runCase(10, 'OWASP API1: Mahasiswa lain akses GET /claims/{id} (HTTP 403)', () async {
    try {
      await apiMhs2.get('/claims/$createdClaimId');
      throw 'Seharusnya ditolak 403';
    } on ForbiddenException catch (e) {
      return 'ForbiddenException: ${e.message}';
    }
  });

  // 11. RBAC: Mahasiswa coba verifikasi klaim -> 403 Forbidden
  await runCase(11, 'RBAC: Mahasiswa akses PATCH /claims/{id}/verify (HTTP 403)', () async {
    try {
      await apiMhs.patch('/claims/$createdClaimId/verify', body: {'status': 'approved', 'notes': 'coba'});
      throw 'Seharusnya ditolak 403';
    } on ForbiddenException catch (e) {
      return 'ForbiddenException: ${e.message}';
    }
  });

  // 12. Antrean Offline 2 draf (1 valid utk item baru + 1 konflik utk item handed_over #6) + sinkronisasi
  await runCase(12, 'Antrean Offline 2 draf + syncPendingDrafts (1 terkirim, 1 konflik lastError)', () async {
    // Buat item kedua agar draf #1 valid untuk Filbert
    final it2 = await apiSatpam.post('/found-items', body: {
      'title': 'Kunci Loker Perpustakaan Uji $runTag',
      'description': 'Ditemukan di meja sirkulasi Perpustakaan Pusat lantai 1.',
      'specific_spot': 'Meja Sirkulasi Lt 1',
      'verification_question': 'Sebutkan nomor loker pada gantungan.',
      'category_id': 2,
      'location_id': 3,
      'client_ref': 'found-sync-$runTag',
    });
    final secondItemId = (it2['data']['id'] as num).toInt();

    apiMhs.simulateOffline = true;
    final q1 = await repoMhs.submitClaim(ClaimDraft(
      foundItemId: secondItemId,
      itemTitle: 'Kunci Loker Perpustakaan',
      verificationAnswer: 'Nomor loker B-17 dengan gantungan merah',
      evidenceNote: 'Kartu anggota perpustakaan',
    ));
    final q2 = await repoMhs.submitClaim(ClaimDraft(
      foundItemId: 6, // seeded item with status='handed_over' -> triggers 409 conflict
      itemTitle: 'Pouch Sudah Diserahkan',
      verificationAnswer: 'Flashdisk Kingston 32GB',
      evidenceNote: 'Struk pembelian',
    ));
    if (!q1.isQueuedOffline || !q2.isQueuedOffline) throw 'Kedua draf harus masuk antrean offline';

    apiMhs.simulateOffline = false;
    final report = await repoMhs.syncPendingDrafts();
    final leftovers = await repoMhs.getPendingDrafts();
    if (report.sent != 1 || report.failed != 1 || leftovers.length != 1 || leftovers.first.lastError == null) {
      throw 'Expected sent=1, failed=1, remaining=1 with lastError; got sent=${report.sent}, failed=${report.failed}';
    }
    await repoMhs.discardDraft(leftovers.first.clientRef);
    return 'sent=${report.sent}, failed=${report.failed}, lastError="${leftovers.first.lastError}"';
  });

  // 13. Satpam verifikasi klaim (approved) + konfirmasi serah terima fisik
  await runCase(13, 'Satpam PATCH /claims/{id}/verify + POST /handovers/confirm', () async {
    final ver = await apiSatpam.patch('/claims/$createdClaimId/verify', body: {
      'status': 'approved',
      'verification_notes': 'Cocok dengan barang di Pos Keamanan FT',
    });
    if (ver['data']['status'] != 'approved') throw 'Status verifikasi gagal';
    final hand = await apiSatpam.post('/handovers/confirm', body: {
      'claim_id': createdClaimId,
      'recipient_name': 'Filbert Wibowo',
      'recipient_nim': '2440506049',
    });
    if (hand.statusCode != 200) throw 'Serah terima gagal';
    return 'Verifikasi=approved -> Serah terima tercatat (HTTP 200)';
  });

  // 14. Notifikasi Mahasiswa (cek auto-match / verifikasi / serah terima)
  await runCase(14, 'GET /notifications menampilkan notifikasi verifikasi & serah terima', () async {
    final notifs = await repoMhs.getNotifications();
    if (notifs.isEmpty) throw 'Daftar notifikasi kosong';
    return '${notifs.length} notifikasi tercatat (terbaru: "${notifs.first.title}")';
  });

  // 15. Pencabutan token di server -> panggilan berikutnya 401 & onUnauthorized terpanggil
  await runCase(15, 'Pencabutan token server -> HTTP 401 memicu callback onUnauthorized', () async {
    bool triggered = false;
    apiMhs2.onUnauthorized = () async {
      triggered = true;
      apiMhs2.clearAuthToken();
    };
    await apiMhs2.post('/testing/revoke-my-token', body: {});
    try {
      await apiMhs2.get('/auth/me');
      throw 'Seharusnya 401 setelah token dicabut';
    } on UnauthorizedException {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (!triggered || apiMhs2.hasToken) throw 'Callback onUnauthorized tidak dijalankan';
      return 'HTTP 401 diterima, onUnauthorized terpanggil, token lokal dibersihkan';
    }
  });

  // 16. Rate Limiting Login (5 gagal/60s -> percobaan ke-6 HTTP 429)
  await runCase(16, 'Rate Limiting POST /auth/login (5 gagal -> ke-6 HTTP 429)', () async {
    final rlEmail = 'ratelimit_$runTag@students.untidar.ac.id';
    final apiRl = ApiClient(baseUrl: baseUrl);
    for (int i = 0; i < 5; i++) {
      try {
        await apiRl.post('/auth/login', body: {'email': rlEmail, 'password': 'wrong'});
      } on UnauthorizedException {
        // expected
      }
    }
    try {
      await apiRl.post('/auth/login', body: {'email': rlEmail, 'password': 'wrong'});
      throw 'Percobaan ke-6 seharusnya 429';
    } on RateLimitException catch (e) {
      return 'RateLimitException (HTTP 429, Retry-After=${e.retryAfterSeconds}s)';
    }
  });

  print('\n==================================================');
  print('HASIL UJI INTEGRASI: $passed/${passed + failed} LULUS');
  print('==================================================');
  exit(failed == 0 ? 0 : 1);
}
