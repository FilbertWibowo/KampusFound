import 'package:flutter/foundation.dart';
import '../core/api_exception.dart';
import '../data/kampusfound_repository.dart';
import '../data/models.dart';
import 'ui_state.dart';

class ClaimController extends ChangeNotifier {
  final KampusFoundRepository repository;

  ClaimController({required this.repository});

  UiState<List<ClaimModel>> _myClaimsState = const UiIdle();
  UiState<List<ClaimModel>> _satpamClaimsState = const UiIdle();
  List<ClaimDraft> _pendingDrafts = const [];
  Map<String, String> _fieldErrors = const {};
  bool _isSubmitting = false;
  bool _isSyncing = false;

  UiState<List<ClaimModel>> get myClaimsState => _myClaimsState;
  UiState<List<ClaimModel>> get satpamClaimsState => _satpamClaimsState;
  List<ClaimDraft> get pendingDrafts => _pendingDrafts;
  int get pendingDraftsCount => _pendingDrafts.length;
  Map<String, String> get fieldErrors => _fieldErrors;
  bool get isSubmitting => _isSubmitting;
  bool get isSyncing => _isSyncing;

  List<ClaimModel>? _extractPrevious(UiState<List<ClaimModel>> s) => switch (s) {
        UiSuccess(data: final d) => d,
        UiLoading(previous: final p) => p,
        UiFailure(previous: final p) => p,
        _ => null,
      };

  String _friendlyError(Object e) => e is ApiException ? e.message : e.toString();

  void clearFieldErrors() {
    if (_fieldErrors.isNotEmpty) {
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  Future<void> loadMyClaims({bool forceRefresh = true}) async {
    final prev = _extractPrevious(_myClaimsState);
    _myClaimsState = UiLoading('Memuat daftar klaim Anda...', prev);
    notifyListeners();

    await updatePendingCount();

    try {
      final fetched = await repository.getMyClaims(forceRefresh: forceRefresh);
      _myClaimsState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _myClaimsState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  Future<void> loadSatpamClaims({String? status}) async {
    final prev = _extractPrevious(_satpamClaimsState);
    _satpamClaimsState = UiLoading('Memuat pengajuan klaim civitas...', prev);
    notifyListeners();

    try {
      final fetched = await repository.getAllClaimsForSatpam(status: status);
      _satpamClaimsState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _satpamClaimsState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  Future<void> updatePendingCount() async {
    _pendingDrafts = await repository.getPendingDrafts();
    notifyListeners();
  }

  Future<SubmitOutcome> submitClaim(ClaimDraft draft) async {
    _isSubmitting = true;
    _fieldErrors = const {};
    notifyListeners();

    try {
      final outcome = await repository.submitClaim(draft);
      if (outcome.fieldErrors.isNotEmpty) {
        _fieldErrors = {
          for (final entry in outcome.fieldErrors.entries)
            if (entry.value.isNotEmpty) entry.key: entry.value.first,
        };
      }
      await updatePendingCount();
      if (outcome.isSuccess && !outcome.isQueuedOffline) {
        await loadMyClaims();
      }
      return outcome;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> discardDraft(String clientRef) async {
    await repository.discardDraft(clientRef);
    await updatePendingCount();
  }

  Future<SyncReport> syncOfflineDrafts() async {
    if (_isSyncing) return SyncReport(remaining: _pendingDrafts.length);
    _isSyncing = true;
    notifyListeners();

    try {
      final report = await repository.syncPendingDrafts();
      await updatePendingCount();
      if (report.sent > 0) {
        await loadMyClaims();
      }
      return report;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<ClaimModel> verifyClaim({
    required int claimId,
    required String status,
    required String notes,
  }) async {
    final updated = await repository.verifyClaim(
      claimId: claimId,
      status: status,
      notes: notes,
    );
    await loadSatpamClaims();
    return updated;
  }

  Future<Map<String, dynamic>> handoverQr({
    required String qrCode,
    required String notes,
  }) async {
    final res = await repository.handoverByQr(qrCode: qrCode, notes: notes);
    await loadSatpamClaims();
    return res;
  }

  Future<Map<String, dynamic>> confirmHandover({
    required int claimId,
    required String recipientName,
    required String recipientNim,
  }) async {
    final res = await repository.confirmHandover(
      claimId: claimId,
      recipientName: recipientName,
      recipientNim: recipientNim,
    );
    await loadSatpamClaims();
    return res;
  }
}
