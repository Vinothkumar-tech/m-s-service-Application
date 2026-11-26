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
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../orders/controllers/order_controller.dart';
import '../../notifications/controllers/notification_controller.dart';

class CustomerHomeScreen extends ConsumerWidget {
  final void Function(int tabIndex)? onTabSwitch;

  const CustomerHomeScreen({super.key, this.onTabSwitch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final userName = user?.name ?? AppConstants.demoCustomerName;
    final userAddress = user?.defaultAddress ?? AppConstants.demoDefaultAddress;

    final activeOrders = ref.watch(activeOrdersProvider);
    final latestActiveOrder = activeOrders.isNotEmpty ? activeOrders.first : null;

    final unreadNotifs = ref.watch(unreadCustomerNotificationCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: AppDimensions.base,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    userAddress,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              'Hello, $userName 👋',
              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_outlined),
                tooltip: 'Notifications',
                onPressed: () => Navigator.pushNamed(context, RouteNames.notifications),
              ),
              if (unreadNotifs > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$unreadNotifs',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppDimensions.xs),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => await Future.delayed(const Duration(milliseconds: 300)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Promo / Trust Banner
              _buildPromotionCard(context),
              const SizedBox(height: AppDimensions.lg),

              // Active Service Tracker Card (if an active order exists)
              if (latestActiveOrder != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ACTIVE REPAIR IN PROGRESS',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: AppColors.primary,
                      ),
                    ),
                    InkWell(
                      onTap: () => onTabSwitch?.call(2), // switch to My Orders tab
                      child: Text(
                        'View All',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                _buildActiveOrderCard(context, latestActiveOrder),
                const SizedBox(height: AppDimensions.xl),
              ],

              // Appliance Services Section Header
              AppSectionHeader(
                title: 'Book Appliance Service',
                actionLabel: 'See All (5)',
                onActionTap: () => onTabSwitch?.call(1), // switch to Book Service tab
              ),
              const SizedBox(height: AppDimensions.xs),

              // Categories Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kServiceCatalog.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppDimensions.md,
                  mainAxisSpacing: AppDimensions.md,
                  childAspectRatio: MediaQuery.sizeOf(context).width < 360 ? 1.15 : 1.2,
                ),
                itemBuilder: (context, index) {
                  final cat = kServiceCatalog[index];
                  return _buildCategoryCard(context, cat);
                },
              ),
              const SizedBox(height: AppDimensions.xl),

              // Quick Action Tiles (Bills, History, Support Helpline)
              AppSectionHeader(title: 'Quick Actions'),
              Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      icon: Icons.receipt_long,
                      title: 'Bills & Pay',
                      subtitle: 'Invoices',
                      color: AppColors.primary,
                      onTap: () => onTabSwitch?.call(3), // Bills tab
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: _buildActionTile(
                      icon: Icons.history,
                      title: 'Past Orders',
                      subtitle: 'History',
                      color: AppColors.secondary,
                      onTap: () => onTabSwitch?.call(2), // Orders tab
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: _buildActionTile(
                      icon: Icons.headset_mic_outlined,
                      title: 'Helpline',
                      subtitle: '24/7 Care',
                      color: const Color(0xFF8B5CF6),
                      onTap: () => Navigator.pushNamed(context, RouteNames.supportFaq),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xl),

              // Trust Badges Footer
              _buildTrustPillarsCard(),
              const SizedBox(height: AppDimensions.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromotionCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            ),
            child: const Text(
              'SUMMER SPECIAL OFFER',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          const Text(
            'Flat ₹100 Off on AC Jet Foam Service',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Includes deep pressure coil wash + gas pressure test + 30-day guarantee.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
            ),
            onPressed: () => onTabSwitch?.call(1),
            child: const Text(
              'Book AC Service Now',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderCard(BuildContext context, dynamic order) {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      onTap: () => Navigator.pushNamed(context, RouteNames.orderTracking, arguments: order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                    ),
                    child: Text(
                      order.id,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormatter.formatShortDate(order.scheduledDate),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(order.serviceType, style: AppTextStyles.h4),
          const SizedBox(height: 2),
          Text(
            order.description,
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.md),

          // Visual 4-Step Progress Bar
          _buildLiveStepProgress(order.status),
          const SizedBox(height: AppDimensions.md),

          const Divider(),
          const SizedBox(height: AppDimensions.sm),

          // Technician Preview & Action
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryContainer,
                child: Text(
                  order.technicianName != null
                      ? order.technicianName!.substring(0, 1)
                      : 'T',
                  style: AppTextStyles.label.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.technicianName ?? 'Technician Assigning...',
                      style: AppTextStyles.label.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 12),
                        const SizedBox(width: 2),
                        Text(
                          '${order.technicianRating ?? 4.8} Verified Specialist',
                          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if ((order.billId != null && order.billId.isNotEmpty || order.status.toLowerCase().contains('completed')) && !order.isPaid)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 32),
                    elevation: 1,
                  ),
                  icon: const Icon(Icons.flash_on_rounded, size: 14),
                  label: const Text('Pay Now', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    RouteNames.orderTracking,
                    arguments: order,
                  ),
                )
              else
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary, width: 1.2),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: const Size(0, 32),
                  ),
                  icon: const Icon(Icons.navigation, size: 14),
                  label: const Text('Track', style: TextStyle(fontSize: 12)),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    RouteNames.orderTracking,
                    arguments: order,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveStepProgress(String status) {
    int currentStep = 2; // Default in progress
    if (status.toLowerCase().contains('assigned')) currentStep = 1;
    if (status.toLowerCase().contains('on the way')) currentStep = 2;
    if (status.toLowerCase().contains('in progress')) currentStep = 3;
    if (status.toLowerCase().contains('completed') || status.toLowerCase().contains('paid')) {
      currentStep = 4;
    }

    final steps = ['Booked', 'Assigned', 'On The Way', 'Repairs'];

    return Column(
      children: [
        Row(
          children: List.generate(steps.length, (i) {
            final isDone = i <= currentStep - 1;
            return Expanded(
              child: Container(
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isDone ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length, (i) {
            final isDone = i <= currentStep - 1;
            return Text(
              steps[i],
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                color: isDone ? AppColors.primary : AppColors.textMuted,
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, ServiceCatalogItem cat) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () {
        onTabSwitch?.call(1); // Book Service tab
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: cat.themeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Icon(cat.icon, color: cat.themeColor, size: 22),
              ),
              const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textMuted),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cat.title,
                style: AppTextStyles.label.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Starts at ${CurrencyFormatter.format(cat.startingPrice)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.md, horizontal: 6),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: AppTextStyles.label.copyWith(fontSize: 12, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              subtitle,
              style: AppTextStyles.caption.copyWith(fontSize: 10),
              textAlign: TextAlign.center,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustPillarsCard() {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppDimensions.base),
      color: AppColors.primaryContainer.withValues(alpha: 0.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(child: _buildPillarItem(Icons.verified, '90-Day', 'Warranty')),
          Container(height: 32, width: 1, color: AppColors.border),
          Expanded(child: _buildPillarItem(Icons.currency_rupee, 'Fixed Rate', 'Transparent')),
          Container(height: 32, width: 1, color: AppColors.border),
          Expanded(child: _buildPillarItem(Icons.engineering, '100% Certified', 'Technicians')),
        ],
      ),
    );
  }

  Widget _buildPillarItem(IconData icon, String line1, String line2) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(line1, style: AppTextStyles.label.copyWith(fontSize: 11, fontWeight: FontWeight.bold)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(line2, style: AppTextStyles.caption.copyWith(fontSize: 9.5)),
        ),
      ],
    );
  }
}
