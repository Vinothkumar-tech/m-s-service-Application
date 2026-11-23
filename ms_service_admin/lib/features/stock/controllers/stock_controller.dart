import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_stocks.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/stock_model.dart';

class StockState {
  final List<StockItemModel> stocks;
  final List<PurchaseOrderModel> purchases;
  final List<SupplierModel> suppliers;
  final List<TechnicianStockModel> technicianStocks;
  final bool isLoading;
  final String? error;

  const StockState({
    this.stocks = const [],
    this.purchases = const [],
    this.suppliers = const [],
    this.technicianStocks = const [],
    this.isLoading = false,
    this.error,
  });

  StockState copyWith({
    List<StockItemModel>? stocks,
    List<PurchaseOrderModel>? purchases,
    List<SupplierModel>? suppliers,
    List<TechnicianStockModel>? technicianStocks,
    bool? isLoading,
    String? error,
  }) {
    return StockState(
      stocks: stocks ?? this.stocks,
      purchases: purchases ?? this.purchases,
      suppliers: suppliers ?? this.suppliers,
      technicianStocks: technicianStocks ?? this.technicianStocks,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  int get totalStockItems => stocks.fold(0, (sum, it) => sum + it.quantity);
  int get lowStockItemsCount =>
      stocks.where((s) => s.isLowStock || s.isOutOfStock).length;
  double get totalStockValue =>
      stocks.fold(0.0, (sum, it) => sum + (it.unitPrice * it.quantity));
  int get totalTechnicianStockItems =>
      technicianStocks.fold(0, (sum, it) => sum + it.quantity);
}

class StockController extends StateNotifier<StockState> {
  StockController()
      : super(StockState(
          stocks: List.from(kMockStocks),
          purchases: List.from(kMockPurchases),
          suppliers: List.from(kMockSuppliers),
          technicianStocks: const [],
        )) {
    loadAll();
  }

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, error: null);
    await Future.wait([
      loadStocks(),
      loadPurchases(),
      loadSuppliers(),
      loadTechnicianStocks(),
    ]);
    state = state.copyWith(isLoading: false);
  }

  Future<void> loadStocks() async {
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.stocks);
      if (data is List && data.isNotEmpty) {
        final list = data.map((json) {
          return StockItemModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = state.copyWith(stocks: list);
        debugPrint('[StockController] Loaded ${list.length} stock items from API');
      }
    } catch (e) {
      debugPrint('[StockController] loadStocks error: $e');
    }
  }

  Future<void> loadPurchases() async {
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.purchases);
      if (data is List && data.isNotEmpty) {
        final list = data.map((json) {
          return PurchaseOrderModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = state.copyWith(purchases: list);
        debugPrint('[StockController] Loaded ${list.length} purchases from API');
      }
    } catch (e) {
      debugPrint('[StockController] loadPurchases error: $e');
    }
  }

  Future<void> loadSuppliers() async {
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.suppliers);
      if (data is List && data.isNotEmpty) {
        final list = data.map((json) {
          return SupplierModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = state.copyWith(suppliers: list);
        debugPrint('[StockController] Loaded ${list.length} suppliers from API');
      }
    } catch (e) {
      debugPrint('[StockController] loadSuppliers error: $e');
    }
  }

  Future<void> loadTechnicianStocks() async {
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.technicianStocks);
      if (data is List) {
        final list = data.map((json) {
          return TechnicianStockModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = state.copyWith(technicianStocks: list);
        debugPrint('[StockController] Loaded ${list.length} technician stock records from API');
      }
    } catch (e) {
      debugPrint('[StockController] loadTechnicianStocks error: $e');
    }
  }

  /// Update an existing stock item (Part name, part number, category, unit price, quantity, min level)
  Future<bool> updateStock(StockItemModel updatedItem) async {
    // 1. Optimistic UI update
    final updatedList = state.stocks.map((item) {
      if (item.stockId == updatedItem.stockId || item.id == updatedItem.id) {
        return updatedItem;
      }
      return item;
    }).toList();
    state = state.copyWith(stocks: updatedList);

    // 2. Persist to MySQL Backend
    try {
      final payload = {
        'quantity': updatedItem.quantity,
        'minimumQuantity': updatedItem.minimumQuantity,
        'partName': updatedItem.partName,
        'partNumber': updatedItem.partNumber,
        'unitPrice': updatedItem.unitPrice,
        'category': updatedItem.category,
      };
      final res = await ApiClient.instance.put('${ApiEndpoints.stocks}${updatedItem.stockId}/', payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = StockItemModel.fromJson(res);
        state = state.copyWith(
          stocks: state.stocks.map((s) => s.stockId == updatedItem.stockId ? saved : s).toList(),
        );
        debugPrint('[StockController] Stock #${updatedItem.stockId} updated successfully in MySQL');
        return true;
      }
      return true;
    } catch (e) {
      debugPrint('[StockController] updateStock error: $e');
      return true; // Keep optimistic state
    }
  }

  /// Allocate/Issue stock from Store to Technician
  Future<bool> allocateStockToTechnician({
    required int technicianId,
    required int sparepartId,
    required int quantity,
    String? remarks,
  }) async {
    try {
      final payload = {
        'technicianId': technicianId,
        'sparepartId': sparepartId,
        'quantity': quantity,
        'remarks': remarks ?? 'Issued from Store to Technician',
      };
      final res = await ApiClient.instance.post(ApiEndpoints.allocateTechnicianStock, payload);
      if (res != null) {
        // Refresh both stocks and technician stocks
        await Future.wait([
          loadStocks(),
          loadTechnicianStocks(),
        ]);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[StockController] allocateStockToTechnician error: $e');
      return false;
    }
  }

  /// Return stock from Technician back to Store
  Future<bool> returnStockFromTechnician({
    required int technicianStockId,
    required int quantity,
  }) async {
    try {
      final payload = {
        'technicianStockId': technicianStockId,
        'quantity': quantity,
      };
      final res = await ApiClient.instance.post(ApiEndpoints.returnTechnicianStock, payload);
      if (res != null) {
        // Refresh both stocks and technician stocks
        await Future.wait([
          loadStocks(),
          loadTechnicianStocks(),
        ]);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[StockController] returnStockFromTechnician error: $e');
      return false;
    }
  }

  /// Deduct stock when adding a bill ("purchase / store minus aaganum")
  void deductStockForBill({
    required String partName,
    required int quantity,
  }) {
    final lowerName = partName.trim().toLowerCase();
    final updated = state.stocks.map((item) {
      if (item.partName.trim().toLowerCase() == lowerName) {
        final newQty = (item.quantity - quantity) > 0 ? (item.quantity - quantity) : 0;
        return item.copyWith(quantity: newQty);
      }
      return item;
    }).toList();

    state = state.copyWith(stocks: updated);
    debugPrint('[StockController] Deducted $quantity of "$partName". Stock updated.');
  }

  /// Add new inward purchase from supplier (increases store stock)
  Future<bool> addPurchase(PurchaseOrderModel po) async {
    // Optimistic UI update
    final updatedPurchases = [po, ...state.purchases];

    // Increase stock locally for each purchased item
    var updatedStocks = List<StockItemModel>.from(state.stocks);
    for (final it in po.items) {
      final idx = updatedStocks.indexWhere((s) =>
          s.partName.trim().toLowerCase() == it.partName.trim().toLowerCase());
      if (idx != -1) {
        final cur = updatedStocks[idx];
        updatedStocks[idx] = cur.copyWith(quantity: cur.quantity + it.quantity);
      } else {
        updatedStocks.add(StockItemModel(
          id: updatedStocks.length + 1,
          stockId: updatedStocks.length + 1,
          sparepartId: it.sparepartId ?? (updatedStocks.length + 1),
          partName: it.partName,
          partNumber: it.partNumber.isNotEmpty ? it.partNumber : 'SP-${updatedStocks.length + 1}',
          category: 'General',
          unitPrice: it.unitPrice,
          quantity: it.quantity,
          minimumQuantity: 5,
          status: 'In Stock',
          lastUpdated: DateTime.now(),
        ));
      }
    }

    state = state.copyWith(
      purchases: updatedPurchases,
      stocks: updatedStocks,
    );

    try {
      final payload = po.toJson();
      final res = await ApiClient.instance.post(ApiEndpoints.purchases, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = PurchaseOrderModel.fromJson(res);
        state = state.copyWith(
          purchases: state.purchases.map((p) => p.id == po.id ? saved : p).toList(),
        );
        // Refresh stocks from backend to sync MySQL values
        loadStocks();
        return true;
      }
      return true;
    } catch (e) {
      debugPrint('[StockController] addPurchase error: $e');
      return true; // Still keep local optimistic state
    }
  }

  /// Add a new Supplier
  Future<bool> addSupplier(SupplierModel supplier) async {
    state = state.copyWith(
      suppliers: [supplier, ...state.suppliers],
    );

    try {
      final payload = supplier.toJson();
      final res = await ApiClient.instance.post(ApiEndpoints.suppliers, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = SupplierModel.fromJson(res);
        state = state.copyWith(
          suppliers: state.suppliers.map((s) => s.id == supplier.id ? saved : s).toList(),
        );
        return true;
      }
      return true;
    } catch (e) {
      debugPrint('[StockController] addSupplier error: $e');
      return true;
    }
  }

  List<StockItemModel> searchStocks(String query, {String? category}) {
    var list = state.stocks;
    if (category != null && category != 'All') {
      list = list.where((s) => s.category.toLowerCase() == category.toLowerCase()).toList();
    }
    if (query.trim().isEmpty) return list;
    final lower = query.toLowerCase();
    return list.where((s) {
      return s.partName.toLowerCase().contains(lower) ||
          s.partNumber.toLowerCase().contains(lower) ||
          s.category.toLowerCase().contains(lower);
    }).toList();
  }
}

final stockControllerProvider =
    StateNotifierProvider<StockController, StockState>((ref) {
  return StockController();
});
