import 'dart:async';
import 'dart:convert';
import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/uuid.dart';
import 'models.dart';
import 'stores.dart';

class KampusFoundRepository {
  final ApiClient api;
  final KeyValueStore cache;

  KampusFoundRepository({
    required this.api,
    required this.cache,
  });

  // ---------- Offline Cache Helpers (SWSL 12 Pattern) ----------

  Future<Fetched<T>> _cached<T>({
    required String key,
    required Duration ttl,
    bool forceRefresh = false,
    required Future<T> Function() networkFetch,
    required T Function(Map<String, dynamic>) fromJson,
    required Map<String, dynamic> Function(T) toJson,
  }) async {
    final raw = await cache.get(key);
    T? staleData;
    DateTime? cachedAt;

    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        cachedAt = DateTime.tryParse(decoded['cached_at'] as String? ?? '');
        staleData = fromJson(decoded['data'] as Map<String, dynamic>);

        final isFresh = !forceRefresh &&
            cachedAt != null &&
            DateTime.now().difference(cachedAt) < ttl;
        if (isFresh && staleData != null) {
          return Fetched(staleData, fromCache: true, savedAt: cachedAt);
        }
      } catch (_) {
        // Corrupted cache entry, ignore and fetch from network
      }
    }

    try {
      final fresh = await networkFetch();
      final toStore = jsonEncode({
        'cached_at': DateTime.now().toIso8601String(),
        'data': toJson(fresh),
      });
      await cache.set(key, toStore);
      return Fetched(fresh, fromCache: false, savedAt: DateTime.now());
    } catch (e) {
      if (staleData != null) {
        return Fetched(
          staleData,
          fromCache: true,
          savedAt: cachedAt,
          staleWarning: 'Menampilkan data cache lokal (koneksi offline)',
        );
      }
      rethrow;
    }
  }

  // ---------- Public Endpoints ----------

  Future<Fetched<List<CategoryModel>>> getCategories({bool forceRefresh = false}) {
    return _cached<List<CategoryModel>>(
      key: 'categories_v1',
      ttl: const Duration(hours: 12),
      networkFetch: () async {
        final res = await api.get('/categories');
        final list = (res['data'] as List)
            .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  Future<Fetched<List<LocationModel>>> getLocations({bool forceRefresh = false}) {
    return _cached<List<LocationModel>>(
      key: 'locations_v1',
      ttl: const Duration(hours: 12),
      networkFetch: () async {
        final res = await api.get('/locations');
        final list = (res['data'] as List)
            .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => LocationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  Future<Fetched<List<FoundItem>>> getFoundItems({
    String? categoryId,
    String? locationId,
    String? campus,
    String? query,
    bool forceRefresh = false,
  }) {
    final queryParams = <String, String>{};
    if (categoryId != null && categoryId.isNotEmpty) queryParams['category_id'] = categoryId;
    if (locationId != null && locationId.isNotEmpty) queryParams['location_id'] = locationId;
    if (campus != null && campus.isNotEmpty && campus != 'Semua') queryParams['campus'] = campus;
    if (query != null && query.isNotEmpty) queryParams['q'] = query;

    final key = 'found_items_${queryParams.entries.map((e) => '${e.key}=${e.value}').join('&')}';

    return _cached<List<FoundItem>>(
      key: key,
      ttl: const Duration(minutes: 5),
      forceRefresh: forceRefresh,
      networkFetch: () async {
        final res = await api.get('/found-items', query: queryParams);
        final list = (res['data'] as List)
            .map((e) => FoundItem.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => FoundItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  Future<FoundItem> getFoundItemDetail(int id) async {
    final res = await api.get('/found-items/$id');
    return FoundItem.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Fetched<List<LostItem>>> getLostItems({bool forceRefresh = false}) {
    return _cached<List<LostItem>>(
      key: 'lost_items_v1',
      ttl: forceRefresh ? Duration.zero : const Duration(minutes: 3),
      networkFetch: () async {
        final res = await api.get('/lost-items');
        final list = (res['data'] as List)
            .map((e) => LostItem.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => LostItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  Future<String> uploadPhoto({
    required String filename,
    required List<int> bytes,
  }) async {
    final res = await api.post('/upload', body: {
      'filename': filename,
      'image_base64': base64Encode(bytes),
    });
    final data = res['data'] as Map<String, dynamic>;
    return data['photo_url'] as String;
  }

  Future<Map<String, dynamic>> createFoundItem({
    required String title,
    required String description,
    required String specificSpot,
    required String verificationQuestion,
    required int categoryId,
    required int locationId,
    String? photoUrl,
  }) async {
    final res = await api.post('/found-items', body: {
      'title': title,
      'description': description,
      'specific_spot': specificSpot,
      'verification_question': verificationQuestion,
      'category_id': categoryId,
      'location_id': locationId,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photo_url': photoUrl,
      'client_ref': generateUuidV4(),
    });
    return res.body;
  }

  Future<Map<String, dynamic>> createLostItem({
    required String title,
    required String description,
    required String specificSpot,
    required int categoryId,
    required int locationId,
    String? photoUrl,
  }) async {
    final res = await api.post('/lost-items', body: {
      'title': title,
      'description': description,
      'specific_spot': specificSpot,
      'category_id': categoryId,
      'location_id': locationId,
      if (photoUrl != null && photoUrl.isNotEmpty) 'photo_url': photoUrl,
      'client_ref': generateUuidV4(),
    });
    return res.body;
  }

  Future<Fetched<List<ClaimModel>>> getMyClaims({bool forceRefresh = true}) async {
    return _cached<List<ClaimModel>>(
      key: 'my_claims_list',
      ttl: const Duration(minutes: 3),
      forceRefresh: forceRefresh,
      networkFetch: () async {
        final res = await api.get('/claims/my');
        final list = (res['data'] as List)
            .map((e) => ClaimModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => ClaimModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  Future<Fetched<List<ClaimModel>>> getAllClaimsForSatpam({String? status, bool forceRefresh = true}) async {
    final queryParams = <String, String>{};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;

    return _cached<List<ClaimModel>>(
      key: 'satpam_claims_${status ?? "all"}',
      ttl: const Duration(minutes: 2),
      forceRefresh: forceRefresh,
      networkFetch: () async {
        final res = await api.get('/claims', query: queryParams);
        final list = (res['data'] as List)
            .map((e) => ClaimModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      },
      fromJson: (json) => (json['list'] as List)
          .map((e) => ClaimModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      toJson: (data) => {'list': data.map((e) => e.toJson()).toList()},
    );
  }

  // ---------- Offline Queue with ClientRef Idempotency ----------

  Future<SubmitOutcome> submitClaim(ClaimDraft draft) async {
    final clientRef = draft.clientRef.isNotEmpty ? draft.clientRef : generateUuidV4();
    final effectiveDraft = draft.copyWith(clientRef: clientRef);

    try {
      final res = await api.post('/claims', body: effectiveDraft.toApi());
      final claim = ClaimModel.fromJson(res['data'] as Map<String, dynamic>);
      final already = res.statusCode == 200;
      return SubmitOutcome(
        isSuccess: true,
        isQueuedOffline: false,
        alreadyRecorded: already,
        claim: claim,
        message: (res['message'] as String?) ??
            (already ? 'Pengajuan klaim sudah tercatat sebelumnya.' : 'Pengajuan klaim berhasil dikirim.'),
      );
    } on NetworkException {
      // SWSL 12 requirement: Store to offline queue and return QueuedOffline
      await _enqueueDraft(effectiveDraft);
      return const SubmitOutcome(
        isSuccess: true,
        isQueuedOffline: true,
        message: 'Klaim disimpan di antrean lokal karena offline. Akan disinkronkan saat terhubung.',
      );
    } on ValidationException catch (e) {
      return SubmitOutcome(
        isSuccess: false,
        isQueuedOffline: false,
        message: e.message,
        fieldErrors: e.errors,
      );
    } on ApiException catch (e) {
      if (e is UnauthorizedException) rethrow;
      return SubmitOutcome(
        isSuccess: false,
        isQueuedOffline: false,
        message: e.message,
      );
    }
  }

  Future<void> _enqueueDraft(ClaimDraft draft) async {
    final list = await getPendingDrafts();
    if (!list.any((d) => d.clientRef == draft.clientRef)) {
      list.add(draft);
      await _saveDrafts(list);
    }
  }

  Future<void> _saveDrafts(List<ClaimDraft> list) async {
    final raw = jsonEncode(list.map((e) => e.toJson()).toList());
    await cache.set('claim_drafts_queue', raw);
  }

  Future<void> discardDraft(String clientRef) async {
    final list = await getPendingDrafts();
    list.removeWhere((d) => d.clientRef == clientRef);
    await _saveDrafts(list);
  }

  Future<List<ClaimDraft>> getPendingDrafts() async {
    final raw = await cache.get('claim_drafts_queue');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.map((e) => ClaimDraft.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Sinkronisasi antrean offline sesuai kontrak SWSL P12 Slide 25:
  /// - Menjaga urutan FIFO
  /// - Menghentikan pengiriman saat [NetworkException] (offline)
  /// - Menyimpan alasan pada `lastError` saat 422/409/403/404 tanpa menghapus diam-diam
  /// - Membiarkan 401 [UnauthorizedException] naik ke auth handler tanpa menghapus antrean
  Future<SyncReport> syncPendingDrafts() async {
    final pending = await getPendingDrafts();
    if (pending.isEmpty) return SyncReport();

    final report = SyncReport();
    final remaining = <ClaimDraft>[];

    for (int i = 0; i < pending.length; i++) {
      final draft = pending[i];
      if (draft.lastError != null && draft.lastError!.isNotEmpty) {
        remaining.add(draft);
        continue;
      }
      try {
        await api.post('/claims', body: draft.toApi());
        report.sent++;
      } on NetworkException {
        report.offline = true;
        remaining.addAll(pending.sublist(i));
        break;
      } on ValidationException catch (e) {
        draft.lastError = e.message;
        report.failed++;
        remaining.add(draft);
      } on ForbiddenException catch (e) {
        draft.lastError = e.message;
        report.failed++;
        remaining.add(draft);
      } on NotFoundException catch (e) {
        draft.lastError = e.message;
        report.failed++;
        remaining.add(draft);
      }
      // UnauthorizedException (401) intentionally not caught so session handler logs out
      // while leaving all pending drafts safely stored in queue.
    }

    await _saveDrafts(remaining);
    report.remaining = remaining.length;
    return report;
  }

  // ---------- Satpam Actions ----------

  Future<ClaimModel> verifyClaim({
    required int claimId,
    required String status,
    required String notes,
  }) async {
    final res = await api.post('/claims/$claimId/verify', body: {
      'status': status,
      'notes': notes,
    });
    return ClaimModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> handoverByQr({
    required String qrCode,
    required String notes,
  }) async {
    final res = await api.post('/claims/handover-by-qr', body: {
      'qr_code': qrCode,
      'notes': notes,
    });
    return res.body;
  }

  Future<Map<String, dynamic>> confirmHandover({
    required int claimId,
    required String recipientName,
    required String recipientNim,
  }) async {
    final res = await api.post('/handovers/confirm', body: {
      'claim_id': claimId,
      'recipient_name': recipientName,
      'recipient_nim': recipientNim,
    });
    return res.body;
  }

  Future<List<NotificationModel>> getNotifications() async {
    final res = await api.get('/notifications');
    return (res['data'] as List)
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> markAllNotificationsRead() async {
    await api.post('/notifications/read-all', body: {});
  }

  Future<int> runExpiryScheduler() async {
    final res = await api.post('/scheduler/expire-check', body: {});
    final data = res['data'] as Map<String, dynamic>?;
    return (data?['expired_count'] as num?)?.toInt() ?? 0;
  }

  Future<MonthlyReportModel> getMonthlyReport() async {
    final res = await api.get('/reports/monthly');
    return MonthlyReportModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> createCategory(String name) async {
    await api.post('/categories', body: {'name': name, 'icon': 'category'});
    await cache.remove('categories_v1');
  }

  Future<void> deleteCategory(int id) async {
    await api.delete('/categories/$id');
    await cache.remove('categories_v1');
  }

  Future<void> createLocation({
    required String campusArea,
    required String buildingName,
    required String securityPostName,
    required String picName,
  }) async {
    await api.post('/locations', body: {
      'campus_area': campusArea,
      'building_name': buildingName,
      'security_post_name': securityPostName,
      'pic_name': picName,
    });
    await cache.remove('locations_v1');
  }

  Future<void> deleteLocation(int id) async {
    await api.delete('/locations/$id');
    await cache.remove('locations_v1');
  }
}
