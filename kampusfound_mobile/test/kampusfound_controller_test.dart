import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kampusfound_mobile/core/api_client.dart';
import 'package:kampusfound_mobile/core/api_exception.dart';
import 'package:kampusfound_mobile/data/kampusfound_repository.dart';
import 'package:kampusfound_mobile/data/models.dart';
import 'package:kampusfound_mobile/data/stores.dart';
import 'package:kampusfound_mobile/state/auth_controller.dart';
import 'package:kampusfound_mobile/state/catalog_controller.dart';
import 'package:kampusfound_mobile/state/claim_controller.dart';
import 'package:kampusfound_mobile/state/ui_state.dart';

Map<String, dynamic> _sampleFoundItemJson(int id) => {
      'id': id,
      'item_code': 'LF-TG2-08$id',
      'user_id': 5,
      'reporter_name': 'Bpk. Hendra (Satpam Pos)',
      'category_id': 1,
      'category_name': 'KTM & Dokumen',
      'category_slug': 'ktm-dokumen',
      'location_id': 2,
      'campus_area': 'Tuguran',
      'building_name': 'Gedung Fakultas Teknik 3 (FT-03)',
      'security_post_name': 'Pos Keamanan FT Tuguran',
      'pic_name': 'Bpk. Slamet',
      'title': 'Dompet Kulit Hitam #$id',
      'description': 'Ditemukan di ruang kuliah lantai 4.',
      'specific_spot': 'Ruang 3.4.4',
      'verification_question': 'Sebutkan kartu bank di dalam dompet.',
      'custody_status': 'pos_satpam',
      'status': 'available',
      'photo_url': 'http://127.0.0.1:8000/api/v1/photo?file=sample_dompet.png',
      'found_at': '2026-11-26T10:00:00+07:00',
    };

Map<String, dynamic> _sampleClaimJson(int id, {String? clientRef}) => {
      'id': id,
      'ticket_code': '#CLM-UNTIDAR-2026-09$id',
      'client_ref': clientRef ?? 'ref-$id',
      'found_item_id': 1,
      'claimant_id': 1,
      'item_title': 'Dompet Kulit Hitam #1',
      'item_code': 'LF-TG2-081',
      'claimant_name': 'Filbert Wibowo',
      'claimant_nim': '2440506049',
      'security_post_name': 'Pos Keamanan FT Tuguran',
      'building_name': 'Gedung Fakultas Teknik 3 (FT-03)',
      'campus_area': 'Tuguran',
      'verification_answer': 'Kartu ATM BNI dan stiker himpunan',
      'evidence_note': 'Foto KTM asli',
      'status': 'pending',
      'created_at': '2026-11-26T12:00:00+07:00',
    };

void main() {
  group('KampusFound Client State & Offline Tests (SWSL P12)', () {
    test('1. CatalogController transisi UiIdle -> UiLoading -> UiSuccess', () async {
      final mockHttp = MockClient((req) async {
        expect(req.url.path, endsWith('/found-items'));
        return http.Response(
          jsonEncode({'status': true, 'message': 'OK', 'data': [_sampleFoundItemJson(1)]}),
          200,
        );
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = CatalogController(repository: repo);

      final states = <Type>[ctrl.itemsState.runtimeType];
      ctrl.addListener(() => states.add(ctrl.itemsState.runtimeType));

      await ctrl.fetchItems(forceRefresh: true);

      expect(states, [UiIdle<List<FoundItem>>, UiLoading<List<FoundItem>>, UiSuccess<List<FoundItem>>]);
      final success = ctrl.itemsState as UiSuccess<List<FoundItem>>;
      expect(success.data.length, 1);
      expect(success.fromCache, isFalse);
    });

    test('2. CatalogController fallback ke cache lokal saat offline (fromCache: true)', () async {
      bool failNetwork = false;
      final mockHttp = MockClient((req) async {
        if (failNetwork) throw http.ClientException('Offline');
        return http.Response(
          jsonEncode({'status': true, 'message': 'OK', 'data': [_sampleFoundItemJson(1)]}),
          200,
        );
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = CatalogController(repository: repo);

      // Online fetch first to populate cache
      await ctrl.fetchItems(forceRefresh: true);
      expect((ctrl.itemsState as UiSuccess<List<FoundItem>>).fromCache, isFalse);

      // Go offline & force refresh -> must fall back to local cache
      failNetwork = true;
      await ctrl.fetchItems(forceRefresh: true);
      expect(ctrl.itemsState, isA<UiSuccess<List<FoundItem>>>());
      final cachedState = ctrl.itemsState as UiSuccess<List<FoundItem>>;
      expect(cachedState.fromCache, isTrue);
      expect(cachedState.data.length, 1);
    });

    test('3. ClaimController mengantrekan draf dengan client_ref UUID v4 saat offline', () async {
      final mockHttp = MockClient((req) async => throw http.ClientException('No network'));
      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = ClaimController(repository: repo);

      final outcome = await ctrl.submitClaim(ClaimDraft(
        foundItemId: 1,
        itemCode: 'LF-TG2-081',
        itemTitle: 'Dompet Kulit Hitam #1',
        verificationAnswer: 'Kartu ATM BNI warna oranye',
        evidenceNote: 'Foto KTM',
      ));

      expect(outcome.isSuccess, isTrue);
      expect(outcome.isQueuedOffline, isTrue);
      expect(ctrl.pendingDraftsCount, 1);
      expect(ctrl.pendingDrafts.first.clientRef.length, greaterThanOrEqualTo(32));
    });

    test('4. ClaimController.syncOfflineDrafts() mengirim antrean lalu mengosongkan queue', () async {
      bool offline = true;
      final mockHttp = MockClient((req) async {
        if (offline) throw http.ClientException('Offline');
        if (req.url.path.endsWith('/claims') && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({'status': true, 'message': 'Created', 'data': _sampleClaimJson(10, clientRef: body['client_ref'] as String?)}),
            201,
          );
        }
        return http.Response(jsonEncode({'status': true, 'message': 'OK', 'data': [_sampleClaimJson(10)]}), 200);
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = ClaimController(repository: repo);

      await ctrl.submitClaim(ClaimDraft(
        foundItemId: 1,
        verificationAnswer: 'Kartu ATM BNI',
        evidenceNote: 'Foto KTM',
      ));
      expect(ctrl.pendingDraftsCount, 1);

      offline = false;
      final report = await ctrl.syncOfflineDrafts();
      expect(report.sent, 1);
      expect(report.failed, 0);
      expect(report.remaining, 0);
      expect(ctrl.pendingDraftsCount, 0);
    });

    test('5. Idempotensi client_ref: replay HTTP 200 menghasilkan alreadyRecorded == true', () async {
      final seenRefs = <String>{};
      final mockHttp = MockClient((req) async {
        if (req.url.path.endsWith('/claims') && req.method == 'POST') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final ref = body['client_ref'] as String;
          final already = !seenRefs.add(ref);
          return http.Response(
            jsonEncode({
              'status': true,
              'message': already ? 'Pengajuan klaim sudah tercatat' : 'Pengajuan klaim berhasil dikirim',
              'data': _sampleClaimJson(11, clientRef: ref),
            }),
            already ? 200 : 201,
          );
        }
        return http.Response(jsonEncode({'status': true, 'message': 'OK', 'data': []}), 200);
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());

      const fixedRef = '550e8400-e29b-41d4-a716-446655440099';
      final draft = ClaimDraft(
        foundItemId: 1,
        verificationAnswer: 'Ciri khusus stiker merah',
        evidenceNote: 'Nota pembelian',
        clientRef: fixedRef,
      );

      final first = await repo.submitClaim(draft);
      final second = await repo.submitClaim(draft);

      expect(first.isSuccess, isTrue);
      expect(first.alreadyRecorded, isFalse);
      expect(second.isSuccess, isTrue);
      expect(second.alreadyRecorded, isTrue);
    });

    test('6. Galat validasi HTTP 422 memetakan fieldErrors per field pada ClaimController', () async {
      final mockHttp = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'status': false,
            'message': 'Data pengajuan klaim tidak valid',
            'errors': {
              'verification_answer': ['Jawaban verifikasi ciri barang minimal 5 karakter'],
              'evidence_note': ['Catatan bukti pendukung wajib diisi'],
            },
          }),
          422,
        );
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = ClaimController(repository: repo);

      final outcome = await ctrl.submitClaim(ClaimDraft(
        foundItemId: 1,
        verificationAnswer: 'ab',
        evidenceNote: 'x',
      ));

      expect(outcome.isSuccess, isFalse);
      expect(ctrl.fieldErrors['verification_answer'], contains('minimal 5 karakter'));
      expect(ctrl.fieldErrors['evidence_note'], contains('wajib diisi'));
    });

    test('7. Konflik HTTP 409 saat sinkronisasi menandai lastError tanpa menghapus draf diam-diam', () async {
      bool offline = true;
      final mockHttp = MockClient((req) async {
        if (offline) throw http.ClientException('Offline');
        return http.Response(
          jsonEncode({
            'status': false,
            'message': 'Barang ini sudah diserahkan kepada pemiliknya',
            'errors': {'found_item_id': ['Barang sudah tidak tersedia']},
          }),
          409,
        );
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final repo = KampusFoundRepository(api: api, cache: MemoryKeyValueStore());
      final ctrl = ClaimController(repository: repo);

      final draft = ClaimDraft(
        foundItemId: 6,
        verificationAnswer: 'Kalkulator Casio fx-991EX',
        evidenceNote: 'Stiker nama di belakang',
      );
      await ctrl.submitClaim(draft);

      offline = false;
      final report = await ctrl.syncOfflineDrafts();
      expect(report.sent, 0);
      expect(report.failed, 1);
      expect(report.remaining, 1);
      expect(ctrl.pendingDrafts.first.lastError, contains('sudah diserahkan'));

      // User explicitly discards the conflicted draft
      await ctrl.discardDraft(draft.clientRef);
      expect(ctrl.pendingDraftsCount, 0);
    });

    test('8. HTTP 401 pada ApiClient memicu auto-logout dan menghapus token di TokenStore', () async {
      final mockHttp = MockClient((req) async {
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'status': true,
              'message': 'Login berhasil',
              'data': {
                'token': 'valid-secret-token',
                'user': {
                  'id': 1,
                  'nim_nip': '2440506049',
                  'name': 'Filbert Wibowo',
                  'email': 'filbert.wibowo@students.untidar.ac.id',
                  'role': 'mahasiswa',
                },
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'status': false, 'message': 'Sesi tidak valid atau token telah dicabut'}),
          401,
        );
      });

      final api = ApiClient(baseUrl: 'http://mock.test/api/v1', httpClient: mockHttp);
      final tokenStore = MemoryTokenStore();
      final cache = MemoryKeyValueStore();
      final auth = AuthController(api: api, tokenStore: tokenStore, cache: cache);

      final loggedIn = await auth.login('filbert.wibowo@students.untidar.ac.id', 'KampusFound2026!');
      expect(loggedIn, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(await tokenStore.readToken(), 'valid-secret-token');

      // Trigger 401 on protected endpoint
      await expectLater(() => api.get('/claims/my'), throwsA(isA<UnauthorizedException>()));
      // Allow microtask unawaited(onUnauthorized()) to finish
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(auth.isAuthenticated, isFalse);
      expect(api.hasToken, isFalse);
      expect(await tokenStore.readToken(), isNull);
    });
  });
}
