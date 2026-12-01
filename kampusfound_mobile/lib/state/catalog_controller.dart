import 'package:flutter/foundation.dart';
import '../core/api_exception.dart';
import '../data/kampusfound_repository.dart';
import '../data/models.dart';
import 'ui_state.dart';

class CatalogController extends ChangeNotifier {
  final KampusFoundRepository repository;

  CatalogController({required this.repository});

  UiState<List<FoundItem>> _itemsState = const UiIdle();
  UiState<List<LostItem>> _lostItemsState = const UiIdle();
  UiState<List<CategoryModel>> _categoriesState = const UiIdle();
  UiState<List<LocationModel>> _locationsState = const UiIdle();

  String _selectedCampus = 'Semua';
  String? _selectedCategoryId;
  String _searchQuery = '';

  UiState<List<FoundItem>> get itemsState => _itemsState;
  UiState<List<LostItem>> get lostItemsState => _lostItemsState;
  UiState<List<CategoryModel>> get categoriesState => _categoriesState;
  UiState<List<LocationModel>> get locationsState => _locationsState;

  String get selectedCampus => _selectedCampus;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;

  List<FoundItem> get foundItems => switch (_itemsState) {
        UiSuccess(data: final d) => d,
        UiLoading(previous: final p?) => p,
        UiFailure(previous: final p?) => p,
        _ => const [],
      };

  List<LostItem> get lostItems => switch (_lostItemsState) {
        UiSuccess(data: final d) => d,
        UiLoading(previous: final p?) => p,
        UiFailure(previous: final p?) => p,
        _ => const [],
      };

  List<CategoryModel> get categories => switch (_categoriesState) {
        UiSuccess(data: final d) => d,
        UiLoading(previous: final p?) => p,
        _ => const [],
      };

  List<LocationModel> get locations => switch (_locationsState) {
        UiSuccess(data: final d) => d,
        UiLoading(previous: final p?) => p,
        _ => const [],
      };

  Future<void> initialize() async {
    await Future.wait([
      fetchCategories(),
      fetchLocations(),
      fetchItems(),
      fetchLostItems(),
    ]);
  }

  String _friendlyError(Object e) => e is ApiException ? e.message : e.toString();

  Future<void> fetchLostItems({bool forceRefresh = false}) async {
    final prev = lostItems.isNotEmpty ? lostItems : null;
    _lostItemsState = UiLoading('Memuat daftar barang hilang...', prev);
    notifyListeners();

    try {
      final fetched = await repository.getLostItems(forceRefresh: forceRefresh);
      _lostItemsState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _lostItemsState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  Future<({String? error, Map<String, String> fieldErrors, int matchesFound})> submitFoundItem({
    required String title,
    required String description,
    required String specificSpot,
    required String verificationQuestion,
    required int categoryId,
    required int locationId,
    String? photoUrl,
  }) async {
    try {
      final res = await repository.createFoundItem(
        title: title,
        description: description,
        specificSpot: specificSpot,
        verificationQuestion: verificationQuestion,
        categoryId: categoryId,
        locationId: locationId,
        photoUrl: photoUrl,
      );
      await fetchItems(forceRefresh: true);
      final data = res['data'] as Map<String, dynamic>?;
      final matches = (data?['matches_found'] as num?)?.toInt() ?? 0;
      return (error: null, fieldErrors: const <String, String>{}, matchesFound: matches);
    } on ValidationException catch (e) {
      final map = <String, String>{
        for (final entry in e.errors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.first,
      };
      return (error: e.message, fieldErrors: map, matchesFound: 0);
    } catch (e) {
      return (error: _friendlyError(e), fieldErrors: const <String, String>{}, matchesFound: 0);
    }
  }

  Future<({String? error, Map<String, String> fieldErrors, int matchesFound})> submitLostItem({
    required String title,
    required String description,
    required String specificSpot,
    required int categoryId,
    required int locationId,
    String? photoUrl,
  }) async {
    try {
      final res = await repository.createLostItem(
        title: title,
        description: description,
        specificSpot: specificSpot,
        categoryId: categoryId,
        locationId: locationId,
        photoUrl: photoUrl,
      );
      await fetchLostItems(forceRefresh: true);
      final data = res['data'] as Map<String, dynamic>?;
      final matches = (data?['matches_found'] as num?)?.toInt() ?? 0;
      return (error: null, fieldErrors: const <String, String>{}, matchesFound: matches);
    } on ValidationException catch (e) {
      final map = <String, String>{
        for (final entry in e.errors.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.first,
      };
      return (error: e.message, fieldErrors: map, matchesFound: 0);
    } catch (e) {
      return (error: _friendlyError(e), fieldErrors: const <String, String>{}, matchesFound: 0);
    }
  }

  Future<void> fetchCategories() async {
    final prev = categories.isNotEmpty ? categories : null;
    _categoriesState = UiLoading('Memuat kategori...', prev);
    notifyListeners();

    try {
      final fetched = await repository.getCategories();
      _categoriesState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _categoriesState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  Future<void> fetchLocations() async {
    final prev = locations.isNotEmpty ? locations : null;
    _locationsState = UiLoading('Memuat lokasi...', prev);
    notifyListeners();

    try {
      final fetched = await repository.getLocations();
      _locationsState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _locationsState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  Future<void> fetchItems({bool forceRefresh = false}) async {
    final prev = foundItems.isNotEmpty ? foundItems : null;
    _itemsState = UiLoading('Mencari barang temuan...', prev);
    notifyListeners();

    try {
      final fetched = await repository.getFoundItems(
        campus: _selectedCampus,
        categoryId: _selectedCategoryId,
        query: _searchQuery,
        forceRefresh: forceRefresh,
      );
      _itemsState = UiSuccess(
        fetched.data,
        fromCache: fetched.fromCache,
        savedAt: fetched.savedAt,
        notice: fetched.staleWarning,
      );
    } catch (e) {
      _itemsState = UiFailure(_friendlyError(e), previous: prev);
    }
    notifyListeners();
  }

  void setCampus(String campus) {
    if (_selectedCampus == campus) return;
    _selectedCampus = campus;
    fetchItems();
  }

  void setCategory(String? categoryId) {
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    } else {
      _selectedCategoryId = categoryId;
    }
    fetchItems();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    fetchItems();
  }
}
