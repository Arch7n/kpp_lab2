import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/carrier.dart';
import '../../core/models/parcel.dart';
import '../../core/models/parcel_attachment.dart';
import '../../core/models/parcel_status.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/cloud_storage_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/tracking_api_service.dart';
import 'data/parcels_repository.dart';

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
/// Забезпечує інтеграцію з Cloud Firestore, Firebase Storage,
/// REST API перевізників та локальним сховищем SharedPreferences.
class ParcelsController extends ChangeNotifier {
  ParcelsController({
    ParcelsRepository? repository,
    CloudStorageService? storageService,
    TrackingApiService? trackingApiService,
    String? initialUserId,
  })  : _repo = repository ?? FirestoreParcelsRepository(),
        _storage = storageService ?? CloudStorageService(),
        _trackingApi = trackingApiService ?? TrackingApiService() {
    _userId = initialUserId;
    _initParcels();
    if (_userId != null && _userId!.isNotEmpty) {
      _subscribeToFirestore();
    }
  }

  final ParcelsRepository _repo;
  final CloudStorageService _storage;
  final TrackingApiService _trackingApi;

  String? _userId;
  StreamSubscription<List<Parcel>>? _parcelsSubscription;

  final List<Parcel> _activeParcels = [];
  final List<Parcel> _archivedParcels = [];

  String _searchQuery = '';
  String _archiveSearchQuery = '';
  int _selectedFilterIndex = 0;
  ParcelSortOption _sortOption = ParcelSortOption.dateDesc;
  bool _isLoading = false;

  // Тимчасово збережена посилка для скасування видалення (FR-07: скасувати дію протягом 5 с)
  Parcel? _recentlyDeletedParcel;
  int? _recentlyDeletedIndex;
  bool _wasArchivedWhenDeleted = false;

  void updateUserId(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    _parcelsSubscription?.cancel();
    _parcelsSubscription = null;

    if (_userId != null && _userId!.isNotEmpty) {
      _subscribeToFirestore();
    }
  }

  void _subscribeToFirestore() {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    _parcelsSubscription = _repo.watchParcels(userId: uid).listen((remoteParcels) {
      if (remoteParcels.isNotEmpty) {
        _activeParcels.clear();
        _archivedParcels.clear();

        for (final p in remoteParcels) {
          if (p.isArchived) {
            _archivedParcels.add(p);
          } else {
            _activeParcels.add(p);
          }
        }
        _saveToStorage();
        notifyListeners();
      }
    }, onError: (err) {
      debugPrint('ParcelsController Firestore watch error: $err');
    });
  }

  void _initParcels() {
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
  bool get isLoading => _isLoading;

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

      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = p.title.toLowerCase().contains(q);
        final matchTrack = p.trackingNumber.toLowerCase().contains(q);
        final matchShop = p.shop?.toLowerCase().contains(q) ?? false;
        return matchTitle || matchTrack || matchShop;
      }
      return true;
    }).toList();

    switch (_sortOption) {
      case ParcelSortOption.dateDesc:
        break;
      case ParcelSortOption.dateAsc:
        result = result.reversed.toList();
        break;
      case ParcelSortOption.nameAsc:
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case ParcelSortOption.nameDesc:
        result.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
    }
    return result;
  }

  /// Відфільтрований список архівних посилок
  List<Parcel> get filteredArchivedParcels {
    if (_archiveSearchQuery.isEmpty) {
      return List.unmodifiable(_archivedParcels);
    }
    final q = _archiveSearchQuery.toLowerCase();
    return _archivedParcels.where((p) {
      final matchTitle = p.title.toLowerCase().contains(q);
      final matchTrack = p.trackingNumber.toLowerCase().contains(q);
      final matchShop = p.shop?.toLowerCase().contains(q) ?? false;
      return matchTitle || matchTrack || matchShop;
    }).toList();
  }

  // ---- Мутації фільтрів і сортування ----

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

  // ---- CRUD-операції з синхронізацією у Cloud Firestore ----

  Future<void> addParcel(Parcel parcel) async {
    final parcelWithUser = parcel.copyWith(
      userId: _userId ?? 'local_user',
      id: parcel.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
    );

    _activeParcels.insert(0, parcelWithUser);
    _saveToStorage();
    notifyListeners();

    AnalyticsService.instance.logParcelAdded(
      carrier: parcelWithUser.carrier.name,
      shop: parcelWithUser.shop,
    );

    try {
      if (_userId != null && _userId!.isNotEmpty) {
        await _repo.addParcel(parcelWithUser);
      }
    } catch (e) {
      debugPrint('Firestore addParcel background error: $e');
    }
  }

  Future<void> updateParcel(String id, {String? title, String? shop}) async {
    final activeIndex = _activeParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (activeIndex != -1) {
      final updated = _activeParcels[activeIndex].copyWith(
        title: title ?? _activeParcels[activeIndex].title,
        shop: shop ?? _activeParcels[activeIndex].shop,
      );
      _activeParcels[activeIndex] = updated;
      _saveToStorage();
      notifyListeners();

      if (_userId != null && updated.id != null) {
        await _repo.updateParcel(updated);
      }
      return;
    }

    final archiveIndex = _archivedParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (archiveIndex != -1) {
      final updated = _archivedParcels[archiveIndex].copyWith(
        title: title ?? _archivedParcels[archiveIndex].title,
        shop: shop ?? _archivedParcels[archiveIndex].shop,
      );
      _archivedParcels[archiveIndex] = updated;
      _saveToStorage();
      notifyListeners();

      if (_userId != null && updated.id != null) {
        await _repo.updateParcel(updated);
      }
    }
  }

  Future<void> archiveParcel(String id) async {
    final index = _activeParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (index == null || index == -1) return;

    final parcel = _activeParcels.removeAt(index);
    final archived = parcel.copyWith(isArchived: true);
    _archivedParcels.insert(0, archived);
    _saveToStorage();
    notifyListeners();

    if (_userId != null && parcel.id != null) {
      await _repo.toggleArchive(parcel.id!, true);
    }
  }

  Future<void> unarchiveParcel(String id) async {
    final index = _archivedParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (index == null || index == -1) return;

    final parcel = _archivedParcels.removeAt(index);
    final unarchived = parcel.copyWith(isArchived: false);
    _activeParcels.insert(0, unarchived);
    _saveToStorage();
    notifyListeners();

    if (_userId != null && parcel.id != null) {
      await _repo.toggleArchive(parcel.id!, false);
    }
  }

  Future<void> deleteParcel(String id) async {
    final activeIndex = _activeParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (activeIndex != -1) {
      _recentlyDeletedParcel = _activeParcels[activeIndex];
      _recentlyDeletedIndex = activeIndex;
      _wasArchivedWhenDeleted = false;
      _activeParcels.removeAt(activeIndex);
      _saveToStorage();
      notifyListeners();

      if (_userId != null && _recentlyDeletedParcel?.id != null) {
        await _repo.deleteParcel(_recentlyDeletedParcel!.id!);
      }
      return;
    }

    final archiveIndex = _archivedParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == id);
    if (archiveIndex != -1) {
      _recentlyDeletedParcel = _archivedParcels[archiveIndex];
      _recentlyDeletedIndex = archiveIndex;
      _wasArchivedWhenDeleted = true;
      _archivedParcels.removeAt(archiveIndex);
      _saveToStorage();
      notifyListeners();

      if (_userId != null && _recentlyDeletedParcel?.id != null) {
        await _repo.deleteParcel(_recentlyDeletedParcel!.id!);
      }
    }
  }

  Future<void> restoreDeletedParcel() async {
    if (_recentlyDeletedParcel == null || _recentlyDeletedIndex == null) return;

    final p = _recentlyDeletedParcel!;
    final idx = _recentlyDeletedIndex!;

    if (!_wasArchivedWhenDeleted) {
      final insertAt = idx > _activeParcels.length ? _activeParcels.length : idx;
      _activeParcels.insert(insertAt, p);
    } else {
      final insertAt = idx > _archivedParcels.length ? _archivedParcels.length : idx;
      _archivedParcels.insert(insertAt, p);
    }

    _recentlyDeletedParcel = null;
    _recentlyDeletedIndex = null;
    _saveToStorage();
    notifyListeners();

    if (_userId != null) {
      await _repo.addParcel(p);
    }
  }

  // ---- Завантаження вкладень у Firebase Cloud Storage (Task 8) ----

  Future<void> uploadAttachment({
    required Parcel parcel,
    required File file,
    required String fileName,
  }) async {
    final uid = _userId ?? 'local_user';
    final parcelId = parcel.id ?? parcel.trackingNumber;

    final attachment = await _storage.uploadParcelAttachment(
      userId: uid,
      parcelId: parcelId,
      file: file,
      fileName: fileName,
    );

    // Update in-memory state
    final updatedList = [...parcel.attachments, attachment];
    _updateParcelAttachmentsInMemory(parcelId, updatedList);

    // Update in Firestore
    if (_userId != null && parcel.id != null) {
      await _repo.addAttachment(parcel.id!, attachment);
    }
  }

  Future<void> deleteAttachment({
    required Parcel parcel,
    required ParcelAttachment attachment,
  }) async {
    final parcelId = parcel.id ?? parcel.trackingNumber;

    // Delete from Cloud Storage
    await _storage.deleteFile(attachment.storagePath);

    // Update in-memory
    final updatedList = parcel.attachments.where((a) => a.id != attachment.id).toList();
    _updateParcelAttachmentsInMemory(parcelId, updatedList);

    // Update in Firestore
    if (_userId != null && parcel.id != null) {
      await _repo.removeAttachment(parcel.id!, attachment.id);
    }
  }

  void _updateParcelAttachmentsInMemory(String parcelId, List<ParcelAttachment> attachments) {
    final activeIdx = _activeParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == parcelId);
    if (activeIdx != -1) {
      _activeParcels[activeIdx] = _activeParcels[activeIdx].copyWith(attachments: attachments);
      _saveToStorage();
      notifyListeners();
      return;
    }

    final archiveIdx = _archivedParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == parcelId);
    if (archiveIdx != -1) {
      _archivedParcels[archiveIdx] = _archivedParcels[archiveIdx].copyWith(attachments: attachments);
      _saveToStorage();
      notifyListeners();
    }
  }

  // ---- Оновлення через REST API перевізника (FR-08, Task 9) ----

  Future<void> refreshParcelTracking(Parcel parcel) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _trackingApi.fetchTrackingInfo(
        trackingNumber: parcel.trackingNumber,
        carrier: parcel.carrier,
      );

      final updated = parcel.copyWith(
        status: response.status,
        updatedAt: 'Щойно оновлено (REST API)',
        events: response.events,
        branchAddress: response.cityRecipient != null
            ? '${response.cityRecipient}, відділення №12'
            : parcel.branchAddress,
      );

      final parcelId = parcel.id ?? parcel.trackingNumber;
      final activeIdx = _activeParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == parcelId);
      if (activeIdx != -1) {
        _activeParcels[activeIdx] = updated;
      }
      final archiveIdx = _archivedParcels.indexWhere((p) => (p.id ?? p.trackingNumber) == parcelId);
      if (archiveIdx != -1) {
        _archivedParcels[archiveIdx] = updated;
      }

      _saveToStorage();

      if (_userId != null && updated.id != null) {
        await _repo.updateParcel(updated);
      }
    } catch (e) {
      debugPrint('REST API refresh error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _saveToStorage() {
    StorageService.instance.saveCustomParcels(_activeParcels);
    StorageService.instance.saveArchivedParcels(_archivedParcels);
  }

  @override
  void dispose() {
    _parcelsSubscription?.cancel();
    super.dispose();
  }
}
