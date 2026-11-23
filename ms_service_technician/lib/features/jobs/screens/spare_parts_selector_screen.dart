import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/mock_data/mock_spare_parts.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../models/job_model.dart';

class SparePartsSelectorScreen extends StatefulWidget {
  final String categoryFilter;

  const SparePartsSelectorScreen({super.key, this.categoryFilter = ''});

  @override
  State<SparePartsSelectorScreen> createState() => _SparePartsSelectorScreenState();
}

class _SparePartsSelectorScreenState extends State<SparePartsSelectorScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();
  final Map<String, int> _selectedQuantities = {};
  List<SpareCatalogItem> _catalog = MockSpareParts.catalog;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSpares();
  }

  Future<void> _loadSpares() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.spareparts);
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res
            .map((item) => SpareCatalogItem.fromJson(item as Map<String, dynamic>))
            .toList();
        if (mounted) {
          setState(() {
            _catalog = parsed;
            _isLoading = false;
          });
        }
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog.where((item) {
      final q = _searchQuery.toLowerCase();
      final matchesSearch = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
      return matchesSearch;
    }).toList();

    int totalSelectedItems = 0;
    double totalPartsCost = 0;
    _selectedQuantities.forEach((id, qty) {
      if (qty > 0) {
        totalSelectedItems += qty;
        final item = _catalog.firstWhere((p) => p.id == id, orElse: () => MockSpareParts.catalog.first);
        totalPartsCost += item.unitPrice * qty;
      }
    });

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Spare Parts Catalog'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(AppDimensions.base),
            child: AppSearchBar(
              controller: _searchController,
              hintText: 'Search spare parts by name or model...',
              onChanged: (val) => setState(() => _searchQuery = val),
              onClear: () => setState(() => _searchQuery = ''),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.base),
              itemCount: catalog.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final part = catalog[index];
                final currentQty = _selectedQuantities[part.id] ?? 0;

                return AppCard(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                        child: Icon(Icons.settings_input_component, color: theme.colorScheme.primary, size: 24),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(part.name, style: AppTextStyles.h4),
                            Text(
                              '${part.category} • In Stock: ${part.stockAvailable} ${part.unit}',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(part.unitPrice),
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          if (currentQty > 0) ...[
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: AppColors.error),
                              onPressed: () {
                                setState(() {
                                  _selectedQuantities[part.id] = currentQty - 1;
                                });
                              },
                            ),
                            Text('$currentQty', style: AppTextStyles.h4),
                          ],
                          IconButton(
                            icon: const Icon(Icons.add_circle, color: AppColors.primary),
                            onPressed: () {
                              if (currentQty < part.stockAvailable) {
                                setState(() {
                                  _selectedQuantities[part.id] = currentQty + 1;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (totalSelectedItems > 0)
            Container(
              padding: const EdgeInsets.all(AppDimensions.base),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$totalSelectedItems Part(s) Selected', style: AppTextStyles.caption),
                          Text(
                            CurrencyFormatter.format(totalPartsCost),
                            style: AppTextStyles.h3.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: () {
                        final List<SparePartModel> selectedList = [];
                        _selectedQuantities.forEach((id, qty) {
                          if (qty > 0) {
                            final item = _catalog.firstWhere((p) => p.id == id, orElse: () => MockSpareParts.catalog.first);
                            selectedList.add(SparePartModel(
                              name: item.name,
                              quantity: qty,
                              unitPrice: item.unitPrice,
                            ));
                          }
                        });
                        Navigator.pop(context, selectedList);
                      },
                      child: const Text('Add to Job Bill'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
