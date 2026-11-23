import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/validators/app_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/technician_controller.dart';
import '../models/technician_model.dart';

class TechnicianAddEditScreen extends ConsumerStatefulWidget {
  final TechnicianModel? initialTechnician;

  const TechnicianAddEditScreen({super.key, this.initialTechnician});

  @override
  ConsumerState<TechnicianAddEditScreen> createState() => _TechnicianAddEditScreenState();
}

class _TechnicianAddEditScreenState extends ConsumerState<TechnicianAddEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  late TextEditingController _addressController;
  late TextEditingController _qualificationController;
  late TextEditingController _experienceController;

  late String _role;
  late String _status;
  late DateTime _joinDate;
  final List<String> _specialties = ['AC Service'];

  final List<String> _roles = [
    'Lead Technician',
    'Senior Technician',
    'Service Specialist',
    'Appliance Technician',
    'Junior Technician',
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.initialTechnician;
    _nameController = TextEditingController(text: t?.name ?? '');
    _mobileController = TextEditingController(text: t?.mobile ?? '');
    _emailController = TextEditingController(text: t?.email ?? '');
    _passwordController = TextEditingController(text: 'Tech@12345');
    _addressController = TextEditingController(text: t?.address ?? '');
    _qualificationController = TextEditingController(text: t?.qualification ?? 'Diploma / ITI');
    _experienceController = TextEditingController(text: t?.experience ?? '3 Years');

    _role = t?.role ?? _roles[1];
    _status = t?.status ?? 'Active';
    _joinDate = t?.joinDate ?? DateTime.now();

    if (t != null && t.specialties.isNotEmpty) {
      _specialties.clear();
      _specialties.addAll(t.specialties);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _saveTechnician() async {
    if (!_formKey.currentState!.validate()) return;

    final isEdit = widget.initialTechnician != null;
    final tech = TechnicianModel(
      id: widget.initialTechnician?.id ?? 'TECH-${DateTime.now().millisecondsSinceEpoch % 1000}',
      name: _nameController.text.trim(),
      mobile: _mobileController.text.trim(),
      email: _emailController.text.trim().isEmpty ? 'tech@msservice.in' : _emailController.text.trim(),
      role: _role,
      specialties: _specialties,
      status: _status,
      assignedServices: widget.initialTechnician?.assignedServices ?? 0,
      completedServices: widget.initialTechnician?.completedServices ?? 0,
      address: _addressController.text.trim(),
      qualification: _qualificationController.text.trim(),
      experience: _experienceController.text.trim(),
      joinDate: _joinDate,
      rating: widget.initialTechnician?.rating ?? 4.8,
      monthlyEarnings: widget.initialTechnician?.monthlyEarnings ?? 25000.0,
    );

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);

    if (isEdit) {
      final success = await ref.read(technicianControllerProvider.notifier).updateTechnician(tech);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(success ? 'Technician updated in MySQL database successfully!' : 'Updated locally.'),
          backgroundColor: success ? AppColors.success : AppColors.warning,
        ),
      );
    } else {
      final success = await ref.read(technicianControllerProvider.notifier).addTechnician(
            tech,
            password: _passwordController.text.trim(),
          );
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(success ? 'Technician & user login saved to MySQL successfully!' : 'Saved locally.'),
          backgroundColor: success ? AppColors.success : AppColors.warning,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialTechnician != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Technician' : 'Add New Technician'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Technician Full Name *',
                hint: 'e.g. Vinoth Kumar',
                controller: _nameController,
                prefixIcon: Icons.person_outline,
                validator: (val) => AppValidators.requiredField(val, 'Name'),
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
                label: 'Work Email',
                hint: 'vinoth.tech@msservice.in',
                controller: _emailController,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: AppDimensions.base),

              if (!isEdit) ...[
                AppTextField(
                  label: 'Technician App Login Password *',
                  hint: 'Min 8 chars, uppercase, lowercase, digit, symbol',
                  controller: _passwordController,
                  prefixIcon: Icons.lock_outline,
                  validator: AppValidators.strongPassword,
                ),
                const SizedBox(height: 4),
                Text(
                  'Password required for technician to sign into the Technician Mobile App.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppDimensions.base),
              ],

              AppDropdown<String>(
                label: 'Role / Designation *',
                value: _role,
                items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _role = val);
                },
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Qualification *',
                hint: 'e.g. ITI Electrical / Diploma HVAC',
                controller: _qualificationController,
                prefixIcon: Icons.school_outlined,
                validator: (val) => AppValidators.requiredField(val, 'Qualification'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Experience (Years) *',
                hint: 'e.g. 5 Years',
                controller: _experienceController,
                prefixIcon: Icons.work_history_outlined,
                validator: (val) => AppValidators.requiredField(val, 'Experience'),
              ),
              const SizedBox(height: AppDimensions.base),

              AppTextField(
                label: 'Address *',
                hint: 'Residential address',
                controller: _addressController,
                prefixIcon: Icons.home_outlined,
                maxLines: 2,
                validator: (val) => AppValidators.requiredField(val, 'Address'),
              ),
              const SizedBox(height: AppDimensions.base),

              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _joinDate,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (picked != null) {
                    setState(() => _joinDate = picked);
                  }
                },
                child: AbsorbPointer(
                  child: AppTextField(
                    label: 'Joining Date',
                    controller: TextEditingController(
                      text: DateFormatter.formatDate(_joinDate),
                    ),
                    prefixIcon: Icons.calendar_today_outlined,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              AppDropdown<String>(
                label: 'Status',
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
                label: isEdit ? 'Update Technician' : 'Save Technician',
                isFullWidth: true,
                icon: Icons.check,
                onPressed: _saveTechnician,
              ),
              const SizedBox(height: AppDimensions.base),
            ],
          ),
        ),
      ),
    );
  }
}
