import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/stock_controller.dart';
import '../models/stock_model.dart';
import 'add_supplier_dialog.dart';

class AddPurchaseScreen extends ConsumerStatefulWidget {
  const AddPurchaseScreen({super.key});

  @override
  ConsumerState<AddPurchaseScreen> createState() => _AddPurchaseScreenState();
}

class _AddPurchaseScreenState extends ConsumerState<AddPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  SupplierModel? _selectedSupplier;
  final _invoiceNumController = TextEditingController();
  DateTime _purchaseDate = DateTime.now();

  final List<_PurchaseItemEntry> _items = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _invoiceNumController.text =
        'SUP-INV-${DateTime.now().millisecondsSinceEpoch % 100000}';
    // Add 1 default empty item
    _items.add(_PurchaseItemEntry());
  }

  @override
  void dispose() {
    _invoiceNumController.dispose();
    for (final it in _items) {
      it.dispose();
    }
    super.dispose();
  }

  double get _totalAmount {
    return _items.fold(0.0, (sum, it) => sum + it.lineTotal);
  }

  int get _totalUnits {
    return _items.fold(0, (sum, it) => sum + it.quantity);
  }

  void _addNewItem() {
    setState(() {
      _items.add(_PurchaseItemEntry());
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      _items[index].dispose();
      _items.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSupplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a supplier for this purchase order.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Validate items
    for (final it in _items) {
      if (it.nameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter spare part names for all items.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final purchaseItems = _items.map((it) {
      return PurchaseItemModel(
        sparepartId: it.selectedStockItem?.sparepartId,
        partName: it.nameController.text.trim(),
        partNumber: it.selectedStockItem?.partNumber ?? '',
        quantity: it.quantity,
        unitPrice: it.unitPrice,
      );
    }).toList();

    final purchaseOrders = ref.read(stockControllerProvider).purchases;
    final nextId = purchaseOrders.length + 1;

    final newPo = PurchaseOrderModel(
      id: nextId,
      purchaseId: 'PO-${100 + nextId}',
      supplierId: _selectedSupplier!.id,
      supplierName: _selectedSupplier!.supplierName,
      supplierMobile: _selectedSupplier!.mobile,
      purchaseDate: _purchaseDate,
      invoiceNumber: _invoiceNumController.text.trim(),
      totalAmount: _totalAmount,
      status: 'Received',
      items: purchaseItems,
    );

    final success = await ref
        .read(stockControllerProvider.notifier)
        .addPurchase(newPo);

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Purchase #${newPo.purchaseId} inwarded! Added $_totalUnits spares to Store Stock.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stockState = ref.watch(stockControllerProvider);
    final suppliers = stockState.suppliers;
    final existingCatalog = stockState.stocks;

    if (_selectedSupplier == null && suppliers.isNotEmpty) {
      _selectedSupplier = suppliers.first;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('New Purchase & Inward Stock'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Supplier & Invoice Information Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Supplier Details', style: AppTextStyles.h4),
                        TextButton.icon(
                          onPressed: () async {
                            final created = await showDialog<SupplierModel>(
                              context: context,
                              builder: (_) => const AddSupplierDialog(),
                            );
                            if (created != null && mounted) {
                              setState(() => _selectedSupplier = created);
                            }
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('New Supplier'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    DropdownButtonFormField<SupplierModel>(
                      initialValue: _selectedSupplier,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Supplier *',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      items: suppliers.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text('${s.supplierName} (${s.mobile})', overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedSupplier = val),
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Supplier Invoice # *',
                            hint: 'e.g. INV-2024-001',
                            controller: _invoiceNumController,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Invoice number is required'
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _purchaseDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) {
                                setState(() => _purchaseDate = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Purchase Date',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(Icons.calendar_today, size: 18),
                                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              ),
                              child: Text(
                                DateFormatter.formatDate(_purchaseDate),
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // 2. Purchased Spare Parts Line Items
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Spare Parts to Inward', style: AppTextStyles.h3),
                  TextButton.icon(
                    onPressed: _addNewItem,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Part'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xs),

              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text('Spare Part Item', style: AppTextStyles.h4),
                            const Spacer(),
                            if (_items.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                                onPressed: () => _removeItem(index),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.sm),

                        // Quick select from catalog dropdown
                        if (existingCatalog.isNotEmpty)
                          DropdownButtonFormField<StockItemModel>(
                            decoration: const InputDecoration(
                              labelText: 'Pick from Existing Catalog (Optional)',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            initialValue: item.selectedStockItem,
                            isExpanded: true,
                            hint: const Text('Choose existing part or type below'),
                            items: existingCatalog.map((stk) {
                              return DropdownMenuItem(
                                value: stk,
                                child: Text(
                                  '${stk.partName} (Current: ${stk.quantity} in stock)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  item.selectedStockItem = val;
                                  item.nameController.text = val.partName;
                                  item.priceController.text = val.unitPrice.toStringAsFixed(0);
                                });
                              }
                            },
                          ),
                        const SizedBox(height: AppDimensions.sm),

                        AppTextField(
                          label: 'Spare Part Name *',
                          hint: 'e.g. Washing Machine Control Board',
                          controller: item.nameController,
                          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: AppDimensions.sm),

                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: AppTextField(
                                label: 'Quantity *',
                                hint: 'e.g. 10',
                                controller: item.qtyController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  if (v == null || int.tryParse(v) == null || int.parse(v) <= 0) {
                                    return 'Valid qty';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Expanded(
                              flex: 3,
                              child: AppTextField(
                                label: 'Purchase Unit Price (₹) *',
                                hint: 'e.g. 850',
                                controller: item.priceController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  if (v == null || double.tryParse(v) == null) {
                                    return 'Valid price';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Line Total', style: AppTextStyles.caption),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      CurrencyFormatter.format(item.lineTotal),
                                      style: AppTextStyles.h4.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppDimensions.base),

              // 3. Purchase Order Grand Summary Card
              AppCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Spares to Inward', style: AppTextStyles.bodyMedium),
                        Text('$_totalUnits Units', style: AppTextStyles.h4),
                      ],
                    ),
                    const Divider(height: AppDimensions.base),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Grand Total Payable', style: AppTextStyles.h3),
                        Text(
                          CurrencyFormatter.format(_totalAmount),
                          style: AppTextStyles.h2.copyWith(color: AppColors.success),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Submit Button
              AppButton(
                label: 'Inward Stock to Store',
                icon: Icons.check_circle_outline,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
              const SizedBox(height: AppDimensions.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseItemEntry {
  StockItemModel? selectedStockItem;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController qtyController = TextEditingController(text: '1');
  final TextEditingController priceController = TextEditingController(text: '0');

  int get quantity => int.tryParse(qtyController.text) ?? 1;
  double get unitPrice => double.tryParse(priceController.text) ?? 0.0;
  double get lineTotal => quantity * unitPrice;

  void dispose() {
    nameController.dispose();
    qtyController.dispose();
    priceController.dispose();
  }
}
