import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/carrier.dart';
import '../../core/models/parcel.dart';
import '../../core/models/parcel_status.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/storage_service.dart';

/// Варіанти сортування списку відправлень
enum ParcelSortOption {
  dateDesc('За датою (спочатку нові)'),
  dateAsc('За датою (спочатку старі)'),
  nameAsc('За назвою (А - Я)'),
  nameDesc('За назвою (Я - А)');

  const ParcelSortOption(this.label);
  final String label;
}

/// Керування станом списку посилок (Provider/ChangeNotifier)
/// Реалізує CRUD-операції, фільтрування, сортування та локальне збереження.
class ParcelsController extends ChangeNotifier {
  ParcelsController() {
    _initParcels();
  }

  final List<Parcel> _activeParcels = [];
  final List<Parcel> _archivedParcels = [];

  String _searchQuery = '';
  String _archiveSearchQuery = '';
  int _selectedFilterIndex = 0;
  ParcelSortOption _sortOption = ParcelSortOption.dateDesc;

  // Тимчасово збережена посилка для скасування видалення (FR-07: скасувати дію протягом 5 с)
  Parcel? _recentlyDeletedParcel;
  int? _recentlyDeletedIndex;
  bool _wasArchivedWhenDeleted = false;

  void _initParcels() {
    // Спочатку пробуємо завантажити з локального SharedPreferences
    final savedActive = StorageService.instance.loadCustomParcels();
    final savedArchived = StorageService.instance.loadArchivedParcels();

    if (savedActive != null && savedActive.isNotEmpty) {
      _activeParcels.addAll(savedActive);
    } else {
      _activeParcels.addAll(MockData.activeParcels);
    }

    if (savedArchived != null && savedArchived.isNotEmpty) {
      _archivedParcels.addAll(savedArchived);
    } else {
      _archivedParcels.addAll(MockData.archivedParcels);
    }
  }

  // ---- Геттери ----

  List<Parcel> get activeParcels => List.unmodifiable(_activeParcels);
  List<Parcel> get archivedParcels => List.unmodifiable(_archivedParcels);
  String get searchQuery => _searchQuery;
  String get archiveSearchQuery => _archiveSearchQuery;
  int get selectedFilterIndex => _selectedFilterIndex;
  ParcelSortOption get sortOption => _sortOption;

  int get activeCount => _activeParcels.length;
  int get archivedCount => _archivedParcels.length;
  int get inTransitCount =>
      _activeParcels.where((p) => p.status == ParcelStatus.inTransit).length;
  int get atBranchCount =>
      _activeParcels.where((p) => p.status == ParcelStatus.atBranch).length;
  int get attentionCount =>
      _activeParcels.where((p) => p.status == ParcelStatus.returned).length;

  /// Відфільтрований і відсортований список активних посилок
  List<Parcel> get filteredActiveParcels {
    var result = _activeParcels.where((p) {
      // 1. Фільтр за категорією/перевізником
      final matchesCategory = switch (_selectedFilterIndex) {
        1 => p.carrier == Carrier.novaPoshta,
        2 => p.carrier == Carrier.ukrposhta,
        3 => p.carrier == Carrier.meest,
        4 => p.status == ParcelStatus.inTransit,
        5 => p.status == ParcelStatus.atBranch,
        6 => p.status == ParcelStatus.returned,
        _ => true,
      };
      if (!matchesCategory) return false;

      // 2. Пошук за назвою або трек-номером
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = p.title.toLowerCase().contains(q);
        final matchTrack = p.trackingNumber.toLowerCase().contains(q);
        final matchShop = p.shop?.toLowerCase().contains(q) ?? false;
        return matchTitle || matchTrack || matchShop;
      }
      return true;
    }).toList();

    // 3. Сортування
    _applySort(result);
    return result;
  }

  /// Відфільтрований список архіву
  List<Parcel> get filteredArchivedParcels {
    var result = _archivedParcels.where((p) {
      if (_archiveSearchQuery.isNotEmpty) {
        final q = _archiveSearchQuery.toLowerCase();
        final matchTitle = p.title.toLowerCase().contains(q);
        final matchTrack = p.trackingNumber.toLowerCase().contains(q);
        return matchTitle || matchTrack;
      }
      return true;
    }).toList();

    _applySort(result);
    return result;
  }

  void _applySort(List<Parcel> list) {
    switch (_sortOption) {
      case ParcelSortOption.dateDesc:
        // Зберігаємо вихідний порядок надходження або за назвою
        break;
      case ParcelSortOption.dateAsc:
        list.setAll(0, list.reversed.toList());
        break;
      case ParcelSortOption.nameAsc:
        list.sort((a, b) => a.title.compareTo(b.title));
        break;
      case ParcelSortOption.nameDesc:
        list.sort((a, b) => b.title.compareTo(a.title));
        break;
    }
  }

  // ---- Пошук і фільтрація ----

  void setSearchQuery(String query) {
    _searchQuery = query.trim();
    notifyListeners();
  }

  void setArchiveSearchQuery(String query) {
    _archiveSearchQuery = query.trim();
    notifyListeners();
  }

  void setFilterIndex(int index) {
    _selectedFilterIndex = index;
    notifyListeners();
  }

  void setSortOption(ParcelSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  // ---- CRUD Операції (3.4 з методички) ----

  /// Створення нової посилки
  void addParcel(Parcel parcel) {
    _activeParcels.insert(0, parcel);
    _saveToStorage();
    AnalyticsService.instance.logParcelAdded(carrier: parcel.carrier.title);
    notifyListeners();
  }

  /// Редагування посилки
  void updateParcel(Parcel updated) {
    final activeIndex =
        _activeParcels.indexWhere((p) => p.trackingNumber == updated.trackingNumber);
    if (activeIndex != -1) {
      _activeParcels[activeIndex] = updated;
      _saveToStorage();
      notifyListeners();
      return;
    }

    final archiveIndex =
        _archivedParcels.indexWhere((p) => p.trackingNumber == updated.trackingNumber);
    if (archiveIndex != -1) {
      _archivedParcels[archiveIndex] = updated;
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Переміщення посилки в архів
  void archiveParcel(String trackingNumber) {
    final index = _activeParcels.indexWhere((p) => p.trackingNumber == trackingNumber);
    if (index != -1) {
      final parcel = _activeParcels.removeAt(index);
      _archivedParcels.insert(
        0,
        parcel.copyWith(
          isArchived: true,
          status: ParcelStatus.received,
        ),
      );
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Відновлення посилки з архіву в активні
  void unarchiveParcel(String trackingNumber) {
    final index =
        _archivedParcels.indexWhere((p) => p.trackingNumber == trackingNumber);
    if (index != -1) {
      final parcel = _archivedParcels.removeAt(index);
      _activeParcels.insert(
        0,
        parcel.copyWith(
          isArchived: false,
          status: ParcelStatus.inTransit,
        ),
      );
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Видалення посилки із можливістю скасування
  void deleteParcel(String trackingNumber) {
    final activeIndex =
        _activeParcels.indexWhere((p) => p.trackingNumber == trackingNumber);
    if (activeIndex != -1) {
      _recentlyDeletedParcel = _activeParcels.removeAt(activeIndex);
      _recentlyDeletedIndex = activeIndex;
      _wasArchivedWhenDeleted = false;
      _saveToStorage();
      notifyListeners();
      return;
    }

    final archiveIndex =
        _archivedParcels.indexWhere((p) => p.trackingNumber == trackingNumber);
    if (archiveIndex != -1) {
      _recentlyDeletedParcel = _archivedParcels.removeAt(archiveIndex);
      _recentlyDeletedIndex = archiveIndex;
      _wasArchivedWhenDeleted = true;
      _saveToStorage();
      notifyListeners();
    }
  }

  /// Відновлення щойно видаленої посилки (кнопка "Скасувати" у SnackBar)
  void restoreDeletedParcel() {
    final parcel = _recentlyDeletedParcel;
    final index = _recentlyDeletedIndex;
    if (parcel == null || index == null) return;

    if (_wasArchivedWhenDeleted) {
      final safeIndex = index.clamp(0, _archivedParcels.length);
      _archivedParcels.insert(safeIndex, parcel);
    } else {
      final safeIndex = index.clamp(0, _activeParcels.length);
      _activeParcels.insert(safeIndex, parcel);
    }

    _recentlyDeletedParcel = null;
    _recentlyDeletedIndex = null;
    _saveToStorage();
    notifyListeners();
  }

  void _saveToStorage() {
    StorageService.instance.saveCustomParcels(_activeParcels);
    StorageService.instance.saveArchivedParcels(_archivedParcels);
  }
}
