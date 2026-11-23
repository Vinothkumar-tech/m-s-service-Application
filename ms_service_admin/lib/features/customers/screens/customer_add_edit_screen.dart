import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/validators/app_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/customer_controller.dart';
import '../models/customer_model.dart';

class CustomerAddEditScreen extends ConsumerStatefulWidget {
  final CustomerModel? initialCustomer;

  const CustomerAddEditScreen({super.key, this.initialCustomer});

  @override
  ConsumerState<CustomerAddEditScreen> createState() => _CustomerAddEditScreenState();
}

class _CustomerAddEditScreenState extends ConsumerState<CustomerAddEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _cityController;
  late TextEditingController _complaintTypeController;
  late TextEditingController _complaintDescController;

  late String _serviceType;
  late String _status;
  late DateTime _serviceDate;

  final List<String> _serviceTypes = [
    'AC Service',
    'RO Service',
    'Washing Machine Service',
    'Refrigerator Service',
    'General Maintenance',
  ];

  @override
  void initState() {
    super.initState();
    final c = widget.initialCustomer;
    _nameController = TextEditingController(text: c?.name ?? '');
    _mobileController = TextEditingController(text: c?.mobile ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _cityController = TextEditingController(text: c?.city ?? 'Bengaluru');
    _complaintTypeController = TextEditingController(text: c?.complaintType ?? '');
    _complaintDescController = TextEditingController(text: c?.complaintDescription ?? '');

    _serviceType = c?.serviceType ?? _serviceTypes.first;
    _status = c?.status ?? 'Active';
    _serviceDate = c?.serviceDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _complaintTypeController.dispose();
    _complaintDescController.dispose();
    super.dispose();
  }

  void _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    final isEdit = widget.initialCustomer != null;
    final customer = CustomerModel(
      id: widget.initialCustomer?.id ?? 'CUST-${DateTime.now().millisecondsSinceEpoch % 10000}',
      name: _nameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: _emailController.text.trim().isEmpty ? 'customer@example.com' : _emailController.text.trim(),
      address: _addressController.text.trim(),
      city: _cityController.text.trim(),
      serviceType: _serviceType,
      status: _status,
      complaintType: _complaintTypeController.text.trim(),
      complaintDescription: _complaintDescController.text.trim(),
      serviceDate: _serviceDate,
      createdAt: widget.initialCustomer?.createdAt ?? DateTime.now(),
      totalServices: widget.initialCustomer?.totalServices ?? 1,
      pendingBills: widget.initialCustomer?.pendingBills ?? 0.0,
      feedbackRating: widget.initialCustomer?.feedbackRating ?? 5.0,
    );

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);

    if (isEdit) {
      final success = await ref.read(customerControllerProvider.notifier).updateCustomer(customer);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(success ? 'Customer updated in MySQL database successfully!' : 'Updated locally.'),
          backgroundColor: success ? AppColors.success : AppColors.warning,
        ),
      );
    } else {
      final success = await ref.read(customerControllerProvider.notifier).addCustomer(customer);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(success ? 'Customer saved to MySQL database successfully!' : 'Saved locally.'),
          backgroundColor: success ? AppColors.success : AppColors.warning,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialCustomer != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Customer' : 'Add New Customer'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Customer Full Name *',
                hint: 'e.g. Ramesh Kumar',
                controller: _nameController,
                prefixIcon: Icons.person_outline,
                validator: (val) => AppValidators.requiredField(val, 'Customer name'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Mobile Number *',
                hint: '10-digit mobile number',
                controller: _mobileController,
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: AppValidators.mobile,
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Email Address',
                hint: 'customer@example.com',
                controller: _emailController,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Address / Location *',
                hint: 'Flat/House number, Street, Landmark',
                controller: _addressController,
                prefixIcon: Icons.location_on_outlined,
                maxLines: 2,
                validator: (val) => AppValidators.requiredField(val, 'Address'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'City *',
                hint: 'e.g. Bengaluru',
                controller: _cityController,
                prefixIcon: Icons.location_city_outlined,
                validator: (val) => AppValidators.requiredField(val, 'City'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppDropdown<String>(
                label: 'Service Type *',
                value: _serviceType,
                items: _serviceTypes
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _serviceType = val);
                },
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Complaint Type *',
                hint: 'e.g. Gas Leakage, Drum Noise, Filter Choked',
                controller: _complaintTypeController,
                prefixIcon: Icons.report_problem_outlined,
                validator: (val) => AppValidators.requiredField(val, 'Complaint type'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Complaint Description',
                hint: 'Describe customer complaint and appliance symptoms',
                controller: _complaintDescController,
                prefixIcon: Icons.description_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: AppDimensions.base),

              // Service Date Picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _serviceDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (picked != null) {
                    setState(() => _serviceDate = picked);
                  }
                },
                child: AbsorbPointer(
                  child: AppTextField(
                    label: 'Service Date',
                    controller: TextEditingController(
                      text: DateFormatter.formatDate(_serviceDate),
                    ),
                    prefixIcon: Icons.calendar_today_outlined,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              AppDropdown<String>(
                label: 'Customer Status',
                value: _status,
                items: const [
                  DropdownMenuItem(value: 'Active', child: Text('Active')),
                  DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _status = val);
                },
              ),
              const SizedBox(height: AppDimensions.xl),

              AppButton(
                label: isEdit ? 'Update Customer' : 'Save Customer',
                isFullWidth: true,
                icon: Icons.check,
                onPressed: _saveCustomer,
              ),
              const SizedBox(height: AppDimensions.base),
            ],
          ),
        ),
      ),
    );
  }
}
