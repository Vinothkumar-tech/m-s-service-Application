import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../controllers/stock_controller.dart';
import '../models/stock_model.dart';

class AllocateStockDialog extends ConsumerStatefulWidget {
  final int? preselectedTechnicianId;
  final StockItemModel? preselectedStock;
  final int? preselectedStockId;

  const AllocateStockDialog({
    super.key,
    this.preselectedTechnicianId,
    this.preselectedStock,
    this.preselectedStockId,
  });

  @override
  ConsumerState<AllocateStockDialog> createState() => _AllocateStockDialogState();
}

class _AllocateStockDialogState extends ConsumerState<AllocateStockDialog> {
  final _formKey = GlobalKey<FormState>();
  int? _selectedTechnicianId;
  int? _selectedSparepartId;
  final _quantityController = TextEditingController(text: '1');
  final _remarksController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedTechnicianId = widget.preselectedTechnicianId;
    if (widget.preselectedStock != null) {
      _selectedSparepartId = widget.preselectedStock!.sparepartId;
    } else if (widget.preselectedStockId != null) {
      _selectedSparepartId = widget.preselectedStockId;
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit(List<StockItemModel> availableStocks) async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedTechnicianId == null) {
      SnackbarHelper.showError(context, 'Please select a technician');
      return;
    }

    if (_selectedSparepartId == null) {
      SnackbarHelper.showError(context, 'Please select a spare part to allocate');
      return;
    }

    final stock = availableStocks.firstWhere(
      (s) => s.sparepartId == _selectedSparepartId,
      orElse: () => availableStocks.first,
    );

    final qty = int.tryParse(_quantityController.text.trim()) ?? 1;
    if (qty <= 0) {
      SnackbarHelper.showError(context, 'Quantity must be at least 1');
      return;
    }

    if (qty > stock.quantity) {
      SnackbarHelper.showError(
        context,
        'Cannot allocate $qty! Store only has ${stock.quantity} in stock.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final success = await ref
        .read(stockControllerProvider.notifier)
        .allocateStockToTechnician(
          technicianId: _selectedTechnicianId!,
          sparepartId: stock.sparepartId,
          quantity: qty,
          remarks: _remarksController.text.trim().isNotEmpty
              ? _remarksController.text.trim()
              : 'Issued from Store to Technician',
        );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context, true);
        SnackbarHelper.showSuccess(
          context,
          'Successfully allocated $qty ${stock.partName} to technician!',
        );
      } else {
        SnackbarHelper.showError(context, 'Failed to allocate stock to technician');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final technicians = ref.watch(technicianControllerProvider);
    final stockState = ref.watch(stockControllerProvider);
    final availableStocks = stockState.stocks.where((s) => s.quantity > 0).toList();

    // Map unique technicians
    final techMap = <int, String>{};
    for (final t in technicians) {
      final tid = int.tryParse(t.id.replaceAll(RegExp(r'\D'), '')) ?? 0;
      if (tid > 0 && !techMap.containsKey(tid)) {
        techMap[tid] = '${t.name} (${t.mobile.isNotEmpty ? t.mobile : t.qualification})';
      }
    }

    // Default technician if null
    int? currentTechId = _selectedTechnicianId;
    if (currentTechId == null || !techMap.containsKey(currentTechId)) {
      currentTechId = techMap.isNotEmpty ? techMap.keys.first : null;
    }

    // Map unique stock items
    final stockMap = <int, StockItemModel>{};
    for (final s in availableStocks) {
      if (!stockMap.containsKey(s.sparepartId)) {
        stockMap[s.sparepartId] = s;
      }
    }

    // Default stock if null
    int? currentStockId = _selectedSparepartId;
    if (currentStockId == null || !stockMap.containsKey(currentStockId)) {
      currentStockId = stockMap.isNotEmpty ? stockMap.keys.first : null;
    }

    final currentSelectedStock = currentStockId != null ? stockMap[currentStockId] : null;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header (No overflow, responsive)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.infoLight.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.outbox, color: AppColors.info, size: 20),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    const Expanded(
                      child: Text(
                        'Issue Stock to Tech',
                        style: AppTextStyles.h4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Allocate spare parts from Store Inventory to technician hand stock.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                ),
                const Divider(height: AppDimensions.base),

                // Select Technician Dropdown
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: currentTechId,
                  decoration: const InputDecoration(
                    labelText: 'Select Field Technician *',
                    prefixIcon: Icon(Icons.person_pin, size: 20),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: techMap.entries.map((e) {
                    return DropdownMenuItem<int>(
                      value: e.key,
                      child: Text(
                        e.value,
                        style: AppTextStyles.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedTechnicianId = val);
                  },
                ),
                const SizedBox(height: AppDimensions.md),

                // Select Spare Part Dropdown
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: currentStockId,
                  decoration: const InputDecoration(
                    labelText: 'Select Spare Part from Store *',
                    prefixIcon: Icon(Icons.inventory_2_outlined, size: 20),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: stockMap.entries.map((e) {
                    final item = e.value;
                    return DropdownMenuItem<int>(
                      value: e.key,
                      child: Text(
                        '${item.partName} (${item.partNumber}) - In Store: ${item.quantity}',
                        style: AppTextStyles.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedSparepartId = val;
                      });
                    }
                  },
                ),
                const SizedBox(height: AppDimensions.sm),

                if (currentSelectedStock != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Available in Store:', style: AppTextStyles.caption),
                        Text(
                          '${currentSelectedStock.quantity} units',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                ],

                // Quantity to Issue
                AppTextField(
                  label: 'Quantity to Issue *',
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.numbers,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter quantity';
                    final n = int.tryParse(v.trim());
                    if (n == null || n <= 0) return 'Enter valid quantity (> 0)';
                    if (currentSelectedStock != null && n > currentSelectedStock.quantity) {
                      return 'Max available is ${currentSelectedStock.quantity}';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.sm),

                // Remarks
                AppTextField(
                  label: 'Allocation Remarks / Order Note',
                  controller: _remarksController,
                  hint: 'e.g. Issued for today service calls',
                ),
                const SizedBox(height: AppDimensions.base),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Issue Stock',
                        icon: Icons.send,
                        isLoading: _isSubmitting,
                        onPressed: () => _submit(availableStocks),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
