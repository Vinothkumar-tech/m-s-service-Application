import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../customers/controllers/customer_controller.dart';
import '../../customers/models/customer_model.dart';
import '../../services/models/service_model.dart';
import '../../stock/controllers/stock_controller.dart';
import '../../stock/models/stock_model.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../../technicians/models/technician_model.dart';
import '../controllers/billing_controller.dart';
import '../models/bill_model.dart';

class AddBillScreen extends ConsumerStatefulWidget {
  final BillModel? billToEdit;
  const AddBillScreen({super.key, this.billToEdit});

  @override
  ConsumerState<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends ConsumerState<AddBillScreen> {
  final _formKey = GlobalKey<FormState>();

  bool get isEditMode => widget.billToEdit != null;

  CustomerModel? _selectedCustomer;
  final _customNameController = TextEditingController();
  final _customMobileController = TextEditingController();
  final _customAddressController = TextEditingController();

  TechnicianModel? _selectedTechnician;
  String _selectedServiceType = 'Washing Machine Service';

  final List<String> _serviceTypes = [
    'Washing Machine Service',
    'Air Conditioner Service',
    'Refrigerator Service',
    'RO Water Purifier Service',
    'Microwave Oven Service',
    'General Appliance Repair',
  ];

  final _serviceChargeController = TextEditingController(text: '500');
  final _discountController = TextEditingController(text: '0');
  double _taxPercentage = 18.0;

  String _paymentStatus = 'Paid';
  String _paymentMethod = 'UPI / QR Code';

  final List<String> _paymentStatuses = ['Paid', 'Pending'];
  final List<String> _paymentMethods = [
    'UPI / QR Code',
    'Cash',
    'Credit / Debit Card',
    'Net Banking',
  ];

  final List<_BillSpareEntry> _selectedSpares = [];
  bool _isSubmitting = false;

  static String _normalizePaymentMethod(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'UPI / QR Code';
    final lower = raw.trim().toLowerCase();
    if (lower.contains('cash')) return 'Cash';
    if (lower.contains('card') || lower.contains('pos') || lower.contains('debit') || lower.contains('credit')) return 'Credit / Debit Card';
    if (lower.contains('net') || lower.contains('bank')) return 'Net Banking';
    return 'UPI / QR Code';
  }

  static String _normalizePaymentStatus(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Paid';
    final lower = raw.trim().toLowerCase();
    if (lower == 'paid' || lower == 'success' || lower == 'completed' || lower == 'settled') return 'Paid';
    return 'Pending';
  }

  @override
  void initState() {
    super.initState();
    if (widget.billToEdit != null) {
      final b = widget.billToEdit!;
      _customNameController.text = b.customerName;
      _customMobileController.text = b.customerMobile;
      _customAddressController.text = b.customerAddress;
      _selectedServiceType = b.serviceType;
      _serviceChargeController.text = b.serviceCharge.toStringAsFixed(0);
      _discountController.text = b.discount.toStringAsFixed(0);
      _taxPercentage = b.taxPercentage;
      _paymentStatus = _normalizePaymentStatus(b.paymentStatus);
      _paymentMethod = _normalizePaymentMethod(b.paymentMethod);

      for (final sp in b.spareParts) {
        final dummyStock = StockItemModel(
          id: sp.name.hashCode.abs() % 10000,
          stockId: sp.name.hashCode.abs() % 10000,
          sparepartId: sp.name.hashCode.abs() % 10000,
          partNumber: 'SP-${sp.name.hashCode.abs() % 1000}',
          partName: sp.name,
          category: 'Spares',
          quantity: 999,
          minimumQuantity: 5,
          unitPrice: sp.unitPrice,
          status: 'In Stock',
        );
        _selectedSpares.add(_BillSpareEntry(
          stockItem: dummyStock,
          initialQty: sp.quantity,
          initialPrice: sp.unitPrice,
        ));
      }
    }
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _customMobileController.dispose();
    _customAddressController.dispose();
    _serviceChargeController.dispose();
    _discountController.dispose();
    for (final s in _selectedSpares) {
      s.dispose();
    }
    super.dispose();
  }

  double get _serviceCharge => double.tryParse(_serviceChargeController.text) ?? 0.0;
  double get _discount => double.tryParse(_discountController.text) ?? 0.0;

  double get _sparesTotal =>
      _selectedSpares.fold(0.0, (sum, sp) => sum + sp.lineTotal);

  double get _subtotal {
    final raw = (_serviceCharge + _sparesTotal) - _discount;
    return raw > 0 ? raw : 0.0;
  }

  double get _taxAmount => (_subtotal * _taxPercentage) / 100;
  double get _grandTotal => _subtotal + _taxAmount;

  void _addSpareFromStore(StockItemModel stockItem) {
    // Check if already in list
    final existingIdx = _selectedSpares.indexWhere(
        (e) => e.stockItem.sparepartId == stockItem.sparepartId);

    if (existingIdx != -1) {
      final existing = _selectedSpares[existingIdx];
      if (existing.quantity < stockItem.quantity) {
        setState(() {
          existing.qtyController.text = (existing.quantity + 1).toString();
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Only ${stockItem.quantity} units available in Store Stock for ${stockItem.partName}!'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    setState(() {
      _selectedSpares.add(_BillSpareEntry(stockItem: stockItem));
    });
  }

  void _removeSpare(int index) {
    setState(() {
      _selectedSpares[index].dispose();
      _selectedSpares.removeAt(index);
    });
  }

  void _showSparePickerSheet(List<StockItemModel> stocks) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          builder: (_, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Select Spares from Store', style: AppTextStyles.h3),
                          Text('Stock will automatically be deducted upon bill submission',
                              style: AppTextStyles.caption),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: stocks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final stk = stocks[idx];
                        final isOut = stk.quantity <= 0;
                        final isLow = stk.quantity <= stk.minimumQuantity;

                        return Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: (isOut
                                        ? AppColors.error
                                        : (isLow ? AppColors.warning : AppColors.success))
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.build_circle_outlined,
                                color: isOut
                                    ? AppColors.error
                                    : (isLow ? AppColors.warning : AppColors.success),
                                size: 20,
                              ),
                            ),
                            title: Text(stk.partName, style: AppTextStyles.h4),
                            subtitle: Text(
                              'Available Stock: ${stk.quantity} pcs • Price: ${CurrencyFormatter.format(stk.unitPrice)}',
                              style: AppTextStyles.caption.copyWith(
                                color: isOut
                                    ? AppColors.error
                                    : (isLow ? AppColors.warning : AppColors.textSecondary),
                                fontWeight: isOut || isLow ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            trailing: isOut
                                ? const Text('Out of Stock',
                                    style: TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold))
                                : ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      minimumSize: Size.zero,
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _addSpareFromStore(stk);
                                    },
                                    child: const Text('Add to Bill'),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitBill() async {
    if (!_formKey.currentState!.validate()) return;

    // Check spare part quantities
    for (final sp in _selectedSpares) {
      if (sp.quantity <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter valid quantities for selected spare parts.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (sp.quantity > sp.stockItem.quantity) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Cannot bill ${sp.quantity} units of "${sp.stockItem.partName}". Only ${sp.stockItem.quantity} available in store.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final bills = ref.read(billingControllerProvider);
    final nextIdNum = 1000 + bills.length + 1;
    final billId = 'INV-$nextIdNum';

    final custName = _selectedCustomer?.name ?? _customNameController.text.trim();
    final custMobile = _selectedCustomer?.mobile ?? _customMobileController.text.trim();
    final custAddress = _selectedCustomer?.address ?? _customAddressController.text.trim();
    final custId = _selectedCustomer?.id ?? 'CUST-1001';

    final techName = _selectedTechnician?.name ?? 'Suresh Kumar';
    final techId = _selectedTechnician?.id ?? 'TECH-101';

    final sparePartsList = _selectedSpares.map((e) {
      return SparePartModel(
        name: e.stockItem.partName,
        quantity: e.quantity,
        unitPrice: e.unitPrice,
      );
    }).toList();

    if (isEditMode) {
      final updatedBill = widget.billToEdit!.copyWith(
        customerName: custName.isNotEmpty ? custName : widget.billToEdit!.customerName,
        customerMobile: custMobile.isNotEmpty ? custMobile : widget.billToEdit!.customerMobile,
        customerAddress: custAddress.isNotEmpty ? custAddress : widget.billToEdit!.customerAddress,
        technicianName: techName,
        technicianId: techId,
        serviceType: _selectedServiceType,
        serviceCharge: _serviceCharge,
        spareParts: sparePartsList,
        discount: _discount,
        taxPercentage: _taxPercentage,
        paymentStatus: _paymentStatus,
        paymentMethod: _paymentMethod,
      );

      final success = await ref.read(billingControllerProvider.notifier).updateBill(updatedBill);

      if (mounted) {
        setState(() => _isSubmitting = false);
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Bill #${widget.billToEdit!.id} updated & saved to MySQL successfully!'),
              backgroundColor: AppColors.success,
              duration: const Duration(seconds: 4),
            ),
          );
          Navigator.pop(context, updatedBill);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update bill on server. Please try again.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
      return;
    }

    final newBill = BillModel(
      id: billId,
      serviceId: 'MS-${2000 + bills.length}',
      customerId: custId,
      customerName: custName.isNotEmpty ? custName : 'Walk-in Customer',
      customerMobile: custMobile.isNotEmpty ? custMobile : '9840012345',
      customerAddress: custAddress.isNotEmpty ? custAddress : 'Local Service Address',
      technicianId: techId,
      technicianName: techName,
      serviceType: _selectedServiceType,
      serviceCharge: _serviceCharge,
      spareParts: sparePartsList,
      discount: _discount,
      taxPercentage: _taxPercentage,
      paymentStatus: _paymentStatus,
      paymentMethod: _paymentMethod,
      invoiceDate: DateTime.now(),
      paidAt: _paymentStatus == 'Paid' ? DateTime.now() : null,
    );

    final success = await ref.read(billingControllerProvider.notifier).addBill(newBill);

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        final deductedPartsStr = _selectedSpares.isNotEmpty
            ? ' • Deducted ${_selectedSpares.length} spare parts from Store Stock'
            : '';
        // Automatically generate & open official PDF tax invoice
        final pdfUrl = '${ApiEndpoints.baseUrl}/bills/$billId/pdf/';
        AppLinkHelper.launchExternalUrl(pdfUrl);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bill $billId generated & PDF opened successfully!$deductedPartsStr'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
        Navigator.pushNamed(
          context,
          RouteNames.invoicePreview,
          arguments: newBill,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerControllerProvider);
    final technicians = ref.watch(technicianControllerProvider);
    final stockState = ref.watch(stockControllerProvider);

    if (_selectedCustomer == null && customers.isNotEmpty) {
      _selectedCustomer = customers.first;
    }
    if (_selectedTechnician == null && technicians.isNotEmpty) {
      _selectedTechnician = technicians.first;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Bill / Invoice (${widget.billToEdit!.id})' : 'Add Service Bill / Invoice'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store stock deduction notice alert banner
              Container(
                padding: const EdgeInsets.all(AppDimensions.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sync_alt, color: AppColors.primary, size: 24),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Automatic Store Stock Deduction',
                              style: AppTextStyles.h4.copyWith(color: AppColors.primary)),
                          const Text(
                            'Any spare parts added to this bill will automatically reduce (minus) the Store & Purchase stock inventory.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // 1. Customer Information Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Details', style: AppTextStyles.h4),
                    const SizedBox(height: AppDimensions.sm),
                    DropdownButtonFormField<CustomerModel>(
                      initialValue: _selectedCustomer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Registered Customer',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      items: customers.map((c) {
                        return DropdownMenuItem(
                          value: c,
                          child: Text('${c.name} (${c.mobile})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedCustomer = val;
                          if (val != null) {
                            _customNameController.text = val.name;
                            _customMobileController.text = val.mobile;
                            _customAddressController.text = val.address;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Customer Name *',
                            hint: 'Full name',
                            controller: _customNameController,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: AppTextField(
                            label: 'Mobile Number *',
                            hint: '10 digits',
                            controller: _customMobileController,
                            keyboardType: TextInputType.phone,
                            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    AppTextField(
                      label: 'Customer Address',
                      hint: 'Street, door number, area, city',
                      controller: _customAddressController,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // 2. Service & Technician Details Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Service & Technician', style: AppTextStyles.h4),
                    const SizedBox(height: AppDimensions.sm),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedServiceType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Service Type *',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                      items: _serviceTypes.map((st) {
                        return DropdownMenuItem(value: st, child: Text(st));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedServiceType = val);
                      },
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<TechnicianModel>(
                            initialValue: _selectedTechnician,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Assigned Tech *',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            items: technicians.map((t) {
                              return DropdownMenuItem(
                                value: t,
                                child: Text(t.name),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => _selectedTechnician = val),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          flex: 2,
                          child: AppTextField(
                            label: 'Labor / Service (₹) *',
                            hint: 'e.g. 500',
                            controller: _serviceChargeController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            validator: (v) => v == null || double.tryParse(v) == null ? 'Valid fee' : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // 3. Spare Parts Section (Live Store Inventory & Stock Minus)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Store Spare Parts Used', style: AppTextStyles.h3),
                        Text(
                          '${_selectedSpares.length} components selected (Stock will minus)',
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    onPressed: () => _showSparePickerSheet(stockState.stocks),
                    icon: const Icon(Icons.add_shopping_cart, size: 16),
                    label: const Text('Pick from Store'),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),

              if (_selectedSpares.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.inventory_outlined, size: 36, color: AppColors.textSecondary.withValues(alpha: 0.5)),
                      const SizedBox(height: 6),
                      const Text('No Spare Parts Added', style: AppTextStyles.h4),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap "Pick from Store" to add components from current inventory.',
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _selectedSpares.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, idx) {
                    final sp = _selectedSpares[idx];
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Icon(Icons.settings, size: 18, color: AppColors.primary),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(sp.stockItem.partName, style: AppTextStyles.h4),
                                    Text(
                                      'Store Stock: ${sp.stockItem.quantity} pcs • Unit: ${CurrencyFormatter.format(sp.unitPrice)}',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                                onPressed: () => _removeSpare(idx),
                              ),
                            ],
                          ),
                          const Divider(height: AppDimensions.base),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: AppTextField(
                                  label: 'Qty (Max: ${sp.stockItem.quantity}) *',
                                  controller: sp.qtyController,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(() {}),
                                  validator: (v) {
                                    final val = int.tryParse(v ?? '');
                                    if (val == null || val <= 0) return 'Valid qty';
                                    if (val > sp.stockItem.quantity) return 'Max ${sp.stockItem.quantity}';
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                flex: 3,
                                child: AppTextField(
                                  label: 'Unit Price (₹) *',
                                  controller: sp.priceController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (_) => setState(() {}),
                                  validator: (v) =>
                                      v == null || double.tryParse(v) == null ? 'Valid price' : null,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text('Total Spares', style: AppTextStyles.caption),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        CurrencyFormatter.format(sp.lineTotal),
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

              // 4. Discounts & Payment Settings Card
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Discounts & Payment', style: AppTextStyles.h4),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Discount (₹)',
                            hint: '0',
                            controller: _discountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: DropdownButtonFormField<double>(
                            isExpanded: true,
                            initialValue: _taxPercentage,
                            decoration: const InputDecoration(
                              labelText: 'GST Tax Rate',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            ),
                            items: const [
                              DropdownMenuItem(value: 0.0, child: Text('0% (No Tax)', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 5.0, child: Text('5% GST', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 12.0, child: Text('12% GST', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 18.0, child: Text('18% GST', overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _taxPercentage = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('status_$_paymentStatus'),
                            isExpanded: true,
                            initialValue: _paymentStatuses.contains(_paymentStatus) ? _paymentStatus : 'Paid',
                            decoration: const InputDecoration(
                              labelText: 'Payment Status',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            ),
                            items: _paymentStatuses.map((s) {
                              return DropdownMenuItem(
                                value: s,
                                child: Text(s, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _paymentStatus = val);
                            },
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('method_$_paymentMethod'),
                            isExpanded: true,
                            initialValue: _paymentMethods.contains(_paymentMethod) ? _paymentMethod : 'UPI / QR Code',
                            decoration: const InputDecoration(
                              labelText: 'Payment Method',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            ),
                            items: _paymentMethods.map((m) {
                              return DropdownMenuItem(
                                value: m,
                                child: Text(m, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _paymentMethod = val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // 5. Bill Summary Breakdown Card
              AppCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Service Labor Charge', style: AppTextStyles.bodyMedium),
                        Text(CurrencyFormatter.format(_serviceCharge), style: AppTextStyles.bodyMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Store Spare Parts Total', style: AppTextStyles.bodyMedium),
                        Text(CurrencyFormatter.format(_sparesTotal), style: AppTextStyles.bodyMedium),
                      ],
                    ),
                    if (_discount > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Discount Applied',
                              style: TextStyle(color: AppColors.error, fontSize: 14)),
                          Text('- ${CurrencyFormatter.format(_discount)}',
                              style: const TextStyle(color: AppColors.error, fontSize: 14)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('GST Tax (${_taxPercentage.toStringAsFixed(0)}%)',
                            style: AppTextStyles.caption),
                        Text(CurrencyFormatter.format(_taxAmount), style: AppTextStyles.caption),
                      ],
                    ),
                    const Divider(height: AppDimensions.base),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Grand Total', style: AppTextStyles.h3),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              CurrencyFormatter.format(_grandTotal),
                              style: AppTextStyles.h2.copyWith(color: AppColors.success),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // Submit Button
              AppButton(
                label: isEditMode ? 'Save Changes & Update Bill' : 'Create Bill & Deduct Store Stock',
                icon: isEditMode ? Icons.save_outlined : Icons.check_circle_outline,
                isLoading: _isSubmitting,
                onPressed: _submitBill,
              ),
              const SizedBox(height: AppDimensions.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillSpareEntry {
  final StockItemModel stockItem;
  late final TextEditingController qtyController;
  late final TextEditingController priceController;

  _BillSpareEntry({
    required this.stockItem,
    int initialQty = 1,
    double? initialPrice,
  }) {
    qtyController = TextEditingController(text: initialQty.toString());
    priceController = TextEditingController(
      text: (initialPrice ?? stockItem.unitPrice).toStringAsFixed(0),
    );
  }

  int get quantity => int.tryParse(qtyController.text) ?? 1;
  double get unitPrice => double.tryParse(priceController.text) ?? stockItem.unitPrice;
  double get lineTotal => quantity * unitPrice;

  void dispose() {
    qtyController.dispose();
    priceController.dispose();
  }
}
