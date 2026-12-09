import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../services/controllers/service_controller.dart';
import '../../billing/controllers/billing_controller.dart';
import '../../complaints/controllers/complaint_controller.dart';
import '../models/customer_model.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  final CustomerModel customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    final allServices = ref.watch(serviceControllerProvider);
    final customerServices = allServices.where((s) => s.customerId == customer.id).toList();

    final allBills = ref.watch(billingControllerProvider);
    final customerBills = allBills.where((b) => b.customerId == customer.id).toList();

    final allComplaints = ref.watch(complaintControllerProvider);
    final customerComplaints = allComplaints.where((c) => c.customerId == customer.id).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(customer.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Customer',
            onPressed: () => Navigator.pushNamed(
              context,
              RouteNames.customerEdit,
              arguments: customer,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: theme.colorScheme.primary,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Profile'),
            Tab(text: 'Service History'),
            Tab(text: 'Bills & Invoices'),
            Tab(text: 'Complaints'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Profile Tab
          SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          customer.name.substring(0, 1),
                          style: AppTextStyles.h2.copyWith(color: theme.colorScheme.primary),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.base),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(customer.name, style: AppTextStyles.h3),
                            const SizedBox(height: 2),
                            Text('Customer ID: ${customer.id}', style: AppTextStyles.caption),
                            const SizedBox(height: 4),
                            StatusChip(status: customer.status),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.base),

                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contact & Address', style: AppTextStyles.h4),
                      const Divider(height: AppDimensions.base),
                      _buildInfoRow(Icons.phone_outlined, 'Mobile Number', customer.mobile),
                      _buildInfoRow(Icons.email_outlined, 'Email Address', customer.email),
                      _buildInfoRow(Icons.location_on_outlined, 'Service Address', customer.address),
                      _buildInfoRow(Icons.location_city_outlined, 'City', customer.city),
                      const SizedBox(height: AppDimensions.sm),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.phone, size: 16),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Call Customer'),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => AppLinkHelper.makePhoneCall(customer.mobile),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.chat, size: 16),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('WhatsApp'),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => AppLinkHelper.openWhatsApp(
                                customer.mobile,
                                'Hello ${customer.name}, greeting from MS Service Admin regarding your service account.',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.base),

                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current Complaint Information', style: AppTextStyles.h4),
                      const Divider(height: AppDimensions.base),
                      _buildInfoRow(Icons.category_outlined, 'Complaint Type', customer.complaintType),
                      _buildInfoRow(Icons.description_outlined, 'Description', customer.complaintDescription),
                      _buildInfoRow(Icons.event_outlined, 'Service Date', DateFormatter.formatDate(customer.serviceDate)),
                      _buildInfoRow(Icons.star_outline, 'Customer Rating', '${customer.feedbackRating} / 5.0'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Service History Tab
          customerServices.isEmpty
              ? const Center(child: Text('No service history available.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: customerServices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final srv = customerServices[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.serviceDetail,
                        arguments: srv,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  srv.id,
                                  style: AppTextStyles.h4,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              StatusChip(status: srv.status),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.xs),
                          Text(srv.serviceType, style: AppTextStyles.bodyMedium),
                          Text(
                            'Scheduled: ${DateFormatter.formatDate(srv.scheduledDate)} at ${srv.scheduledTime}',
                            style: AppTextStyles.caption,
                          ),
                          if (srv.technicianName != null) ...[
                            const SizedBox(height: 4),
                            Text('Technician: ${srv.technicianName}', style: AppTextStyles.caption),
                          ],
                        ],
                      ),
                    );
                  },
                ),

          // 3. Bills & Invoices Tab
          customerBills.isEmpty
              ? const Center(child: Text('No bills recorded for this customer.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: customerBills.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final bill = customerBills[index];
                    return AppCard(
                      onTap: () {
                        final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${bill.id}/pdf/';
                        AppLinkHelper.launchExternalUrl(pdfUrl);
                        SnackbarHelper.showSuccess(context, 'Opening official PDF invoice for #${bill.id}...');
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.picture_as_pdf, size: 16, color: AppColors.error),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        bill.id,
                                        style: AppTextStyles.h4,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  bill.serviceType,
                                  style: AppTextStyles.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  DateFormatter.formatDate(bill.invoiceDate),
                                  style: AppTextStyles.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(bill.totalAmount),
                                style: AppTextStyles.h4.copyWith(color: AppColors.success),
                              ),
                              const SizedBox(height: 4),
                              StatusChip(status: bill.paymentStatus),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

          // 4. Complaints Tab
          customerComplaints.isEmpty
              ? const Center(child: Text('No complaints registered.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: customerComplaints.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final cmp = customerComplaints[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.complaintDetail,
                        arguments: cmp,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  cmp.id,
                                  style: AppTextStyles.h4,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              StatusChip(status: cmp.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(cmp.complaintType, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(cmp.description, style: AppTextStyles.bodySmall),
                          const SizedBox(height: 4),
                          Text(DateFormatter.formatDate(cmp.createdAt), style: AppTextStyles.caption),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
