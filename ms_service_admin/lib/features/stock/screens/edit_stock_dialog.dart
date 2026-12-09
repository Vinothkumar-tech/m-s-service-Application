import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/stock_controller.dart';
import '../models/stock_model.dart';

class EditStockDialog extends ConsumerStatefulWidget {
  final StockItemModel item;

  const EditStockDialog({
    super.key,
    required this.item,
  });

  @override
  ConsumerState<EditStockDialog> createState() => _EditStockDialogState();
}

class _EditStockDialogState extends ConsumerState<EditStockDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _partNumberController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;
  late final TextEditingController _minQtyController;
  late String _selectedCategory;
  bool _isSubmitting = false;

  final List<String> _categories = [
    'General',
    'Washing Machine',
    'Refrigerator',
    'Air Conditioner',
    'Microwave',
    'Water Purifier',
    'Television',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.partName);
    _partNumberController = TextEditingController(text: widget.item.partNumber);
    _priceController = TextEditingController(text: widget.item.unitPrice.toStringAsFixed(2));
    _quantityController = TextEditingController(text: widget.item.quantity.toString());
    _minQtyController = TextEditingController(text: widget.item.minimumQuantity.toString());

    _selectedCategory = _categories.contains(widget.item.category)
        ? widget.item.category
        : _categories.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _partNumberController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _minQtyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final double price = double.tryParse(_priceController.text.trim()) ?? widget.item.unitPrice;
    final int qty = int.tryParse(_quantityController.text.trim()) ?? widget.item.quantity;
    final int minQty = int.tryParse(_minQtyController.text.trim()) ?? widget.item.minimumQuantity;

    final updated = widget.item.copyWith(
      partName: _nameController.text.trim(),
      partNumber: _partNumberController.text.trim(),
      category: _selectedCategory,
      unitPrice: price,
      quantity: qty,
      minimumQuantity: minQty,
    );

    final success = await ref
        .read(stockControllerProvider.notifier)
        .updateStock(updated);

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context, true);
        SnackbarHelper.showSuccess(context, 'Stock item "${updated.partName}" updated in database!');
      } else {
        SnackbarHelper.showError(context, 'Failed to update stock in database');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.edit_note, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          const Expanded(
                            child: Text(
                              'Edit Stock Item',
                              style: AppTextStyles.h3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Text(
                  'Update spare part pricing, physical inventory count, and alert limits.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                ),
                const Divider(height: AppDimensions.lg),

                // Spare Part Name
                AppTextField(
                  label: 'Spare Part Name',
                  controller: _nameController,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter part name' : null,
                ),
                const SizedBox(height: AppDimensions.sm),

                // Part Number & Category Row
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Part Code / SKU',
                        controller: _partNumberController,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter part code' : null,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                        ),
                        items: _categories.map((c) {
                          return DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              style: AppTextStyles.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedCategory = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),

                // Unit Price & Stock Quantity
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'Unit Price (₹)',
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter price';
                          if (double.tryParse(v.trim()) == null) return 'Invalid price';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: AppTextField(
                        label: 'Store Quantity',
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter quantity';
                          if (int.tryParse(v.trim()) == null) return 'Invalid number';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),

                // Minimum Alert Level
                AppTextField(
                  label: 'Min Reorder Alert Level',
                  controller: _minQtyController,
                  keyboardType: TextInputType.number,
                  hint: 'Min quantity before Low Stock alert',
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter min level';
                    if (int.tryParse(v.trim()) == null) return 'Invalid number';
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.lg),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: AppButton(
                        label: 'Save Changes',
                        icon: Icons.check,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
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
