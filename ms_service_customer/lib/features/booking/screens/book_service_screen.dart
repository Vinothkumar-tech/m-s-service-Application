import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/mock_data/mock_service_catalog.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/validators/app_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../orders/controllers/order_controller.dart';
import '../../orders/models/order_model.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../notifications/models/notification_model.dart';

class BookServiceScreen extends ConsumerStatefulWidget {
  final String? initialCategory;
  final void Function(int tabIndex)? onTabSwitch;

  const BookServiceScreen({super.key, this.initialCategory, this.onTabSwitch});

  @override
  ConsumerState<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends ConsumerState<BookServiceScreen> {
  final _formKey = GlobalKey<FormState>();

  late ServiceCatalogItem _selectedCatalogItem;
  late TextEditingController _descController;
  late TextEditingController _addressController;
  late TextEditingController _mobileController;

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedSlot = '10:00 AM - 01:00 PM';
  String? _selectedPresetIssue;

  final List<String> _timeSlots = [
    '09:00 AM - 12:00 PM',
    '10:00 AM - 01:00 PM',
    '02:00 PM - 05:00 PM',
    '05:00 PM - 08:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCatalogItem = kServiceCatalog.first;
    if (widget.initialCategory != null) {
      final match = kServiceCatalog.firstWhere(
        (c) => c.title.toLowerCase().contains(widget.initialCategory!.toLowerCase()),
        orElse: () => kServiceCatalog.first,
      );
      _selectedCatalogItem = match;
    }

    final authUser = ref.read(authControllerProvider).user;
    _descController = TextEditingController(text: _selectedCatalogItem.commonIssues.first);
    _addressController = TextEditingController(
      text: authUser?.defaultAddress ?? AppConstants.demoDefaultAddress,
    );
    _mobileController = TextEditingController(
      text: authUser?.mobile ?? AppConstants.demoCustomerPhone,
    );
    _selectedPresetIssue = _selectedCatalogItem.commonIssues.first;
  }

  @override
  void dispose() {
    _descController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  void _onCategoryChanged(ServiceCatalogItem item) {
    setState(() {
      _selectedCatalogItem = item;
      _selectedPresetIssue = item.commonIssues.isNotEmpty ? item.commonIssues.first : null;
      if (_selectedPresetIssue != null) {
        _descController.text = _selectedPresetIssue!;
      }
    });
  }

  void _pickCustomDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _handleBookingSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authUser = ref.read(authControllerProvider).user;
    final generatedOrderId = 'MS-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

    final newOrder = OrderModel(
      id: generatedOrderId,
      customerId: authUser?.id ?? AppConstants.demoCustomerId,
      customerName: authUser?.name ?? AppConstants.demoCustomerName,
      customerMobile: _mobileController.text.trim(),
      customerAddress: _addressController.text.trim(),
      serviceType: _selectedCatalogItem.title,
      description: _descController.text.trim(),
      status: 'Request Submitted',
      scheduledDate: _selectedDate,
      scheduledTime: _selectedSlot,
      createdAt: DateTime.now(),
      serviceCharge: _selectedCatalogItem.startingPrice,
    );

    // Add to order controller (persists to MySQL backend and notifies Admin)
    final savedOrder = await ref.read(orderControllerProvider.notifier).addOrder(newOrder);
    final finalOrderId = savedOrder?.id ?? generatedOrderId;

    if (!mounted) return;

    // Send customer notification
    ref.read(notificationControllerProvider.notifier).addNotification(
          NotificationModel(
            id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
            title: 'Booking Confirmed!',
            message: 'Your service request for ${_selectedCatalogItem.title} ($finalOrderId) has been scheduled.',
            category: 'Booking',
            timestamp: DateTime.now(),
            relatedOrderId: finalOrderId,
          ),
        );

    // Show success confirmation dialog
    _showBookingSuccessDialog(finalOrderId, savedOrder ?? newOrder);
  }

  void _showBookingSuccessDialog(String orderId, OrderModel order) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppDimensions.base),
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: AppColors.successLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, color: AppColors.success, size: 44),
            ),
            const SizedBox(height: AppDimensions.base),
            const Text(
              'Booking Confirmed!',
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              'Order ID: $orderId',
              style: AppTextStyles.label.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'A verified service technician will be assigned to your appointment on ${DateFormatter.formatDate(_selectedDate)} at $_selectedSlot.',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppDimensions.lg),
            AppButton(
              label: 'Track This Order',
              isFullWidth: true,
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, RouteNames.orderTracking, arguments: order);
              },
            ),
            const SizedBox(height: AppDimensions.xs),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onTabSwitch?.call(0); // Back to home
              },
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Book a Service'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Select Appliance Category
              Text(
                '1. CHOOSE APPLIANCE',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kServiceCatalog.length,
                  separatorBuilder: (_, _) => const SizedBox(width: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final item = kServiceCatalog[index];
                    final isSelected = item.id == _selectedCatalogItem.id;
                    return InkWell(
                      onTap: () => _onCategoryChanged(item),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      child: Container(
                        width: 100,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryContainer : Colors.white,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          border: Border.all(
                            color: isSelected ? AppColors.primary : AppColors.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.icon,
                              color: isSelected ? AppColors.primary : AppColors.textSecondary,
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.title.split(' ').first,
                              style: AppTextStyles.caption.copyWith(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? AppColors.primary : AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              // 2. Common Issues Quick Selector
              Text(
                '2. SELECT OR DESCRIBE THE PROBLEM',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedCatalogItem.commonIssues.map((issue) {
                  final isChosen = _selectedPresetIssue == issue;
                  return ChoiceChip(
                    label: Text(issue, style: const TextStyle(fontSize: 11.5)),
                    selected: isChosen,
                    selectedColor: AppColors.primary.withValues(alpha: 0.12),
                    onSelected: (val) {
                      setState(() {
                        _selectedPresetIssue = val ? issue : null;
                        if (val) _descController.text = issue;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.md),

              AppTextField(
                label: 'Detailed Problem Description',
                hint: 'Mention symptoms, error codes, or specific requests...',
                controller: _descController,
                maxLines: 3,
                validator: (val) => AppValidators.minLength(val, 6, 'Description'),
              ),
              const SizedBox(height: AppDimensions.lg),

              // 3. Appointment Schedule
              Text(
                '3. PREFERRED DATE & TIME',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      onTap: _pickCustomDate,
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Date', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                              Text(
                                DateFormatter.formatShortDate(_selectedDate),
                                style: AppTextStyles.label.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: AppDropdown<String>(
                      value: _selectedSlot,
                      items: _timeSlots.map((slot) {
                        return DropdownMenuItem(
                          value: slot,
                          child: Text(slot, style: const TextStyle(fontSize: 11)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedSlot = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.lg),

              // 4. Contact & Service Address
              Text(
                '4. CONTACT & SERVICE LOCATION',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              AppTextField(
                label: 'Contact Number',
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone,
                validator: AppValidators.mobile,
              ),
              const SizedBox(height: AppDimensions.sm),
              AppTextField(
                label: 'Service Address & House No.',
                controller: _addressController,
                maxLines: 2,
                prefixIcon: Icons.location_on_outlined,
                validator: (val) => AppValidators.requiredField(val, 'Address'),
              ),
              const SizedBox(height: AppDimensions.lg),

              // 5. Price Breakdown Summary
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.base),
                color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Standard Diagnostic Visit', style: AppTextStyles.bodySmall),
                        Text(CurrencyFormatter.format(199.0), style: AppTextStyles.bodySmall),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_selectedCatalogItem.title} Base', style: AppTextStyles.bodySmall),
                        Text(CurrencyFormatter.format(_selectedCatalogItem.startingPrice), style: AppTextStyles.bodySmall),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Estimated Total',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          CurrencyFormatter.format(_selectedCatalogItem.startingPrice),
                          style: AppTextStyles.h4.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Includes 90-day post service guarantee & inspection report.',
                      style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.xl),

              // Submit Button
              AppButton(
                label: 'Confirm & Schedule Appointment',
                icon: Icons.calendar_month,
                isFullWidth: true,
                onPressed: _handleBookingSubmit,
              ),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
