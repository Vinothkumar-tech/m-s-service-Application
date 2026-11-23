import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/order_controller.dart';
import '../models/order_model.dart';
import '../../billing/controllers/billing_controller.dart';
import '../../billing/models/bill_model.dart';

class OrderTrackingScreen extends ConsumerStatefulWidget {
  final OrderModel order;

  const OrderTrackingScreen({super.key, required this.order});

  @override
  ConsumerState<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends ConsumerState<OrderTrackingScreen> {
  late OrderModel _currentOrder;
  bool _isResendingOtp = false;

  @override
  void initState() {
    super.initState();
    _currentOrder = widget.order;
    // Sync latest status & auto-generated bills safely AFTER first frame renders
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(orderControllerProvider.notifier).loadOrders();
      if (!mounted) return;
      await ref.read(billingControllerProvider.notifier).loadBills();
    });
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hrs = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final mins = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  void _showRatingDialog() {
    double selectedStars = 5.0;
    final feedbackController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          ),
          title: const Text('Rate Your Experience', style: AppTextStyles.h3),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'How satisfied are you with the technician\'s repair work?',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppDimensions.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1.0;
                  return IconButton(
                    icon: Icon(
                      starVal <= selectedStars ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () {
                      setDialogState(() => selectedStars = starVal);
                    },
                  );
                }),
              ),
              const SizedBox(height: AppDimensions.sm),
              TextField(
                controller: feedbackController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Share optional comments or suggestions...',
                  hintStyle: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Later'),
            ),
            AppButton(
              label: 'Submit Feedback',
              height: 38,
              onPressed: () {
                ref.read(orderControllerProvider.notifier).submitRating(
                      orderId: _currentOrder.id,
                      rating: selectedStars,
                      feedback: feedbackController.text.trim(),
                    );
                setState(() {
                  _currentOrder = _currentOrder.copyWith(
                    customerRating: selectedStars,
                    customerFeedback: feedbackController.text.trim(),
                  );
                });
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Thank you for your rating!');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _cancelOrderPrompt() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Cancel Service Request?',
      message: 'Are you sure you want to cancel this booking? This action cannot be undone.',
      confirmLabel: 'Yes, Cancel Request',
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      ref.read(orderControllerProvider.notifier).cancelOrder(_currentOrder.id);
      setState(() {
        _currentOrder = _currentOrder.copyWith(status: 'Cancelled');
      });
      SnackbarHelper.showInfo(context, 'Service request cancelled.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep order synced with global state
    final orders = ref.watch(orderControllerProvider);
    try {
      _currentOrder = orders.firstWhere((o) => o.id == _currentOrder.id);
    } catch (_) {}

    final canCancel = _currentOrder.status == 'Request Submitted' ||
        _currentOrder.status == 'Approved' ||
        _currentOrder.status == 'Pending';

    final isCompleted = _currentOrder.status == 'Completed' ||
        _currentOrder.status == 'Paid' ||
        _currentOrder.status == 'Closed';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Order ${_currentOrder.id}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Live Status',
            onPressed: () async {
              await ref.read(orderControllerProvider.notifier).loadOrders();
              await ref.read(billingControllerProvider.notifier).loadBills();
              if (context.mounted) {
                SnackbarHelper.showSuccess(context, 'Live repair status updated from backend!');
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share',
            onPressed: () => SnackbarHelper.showInfo(context, 'Order details copied to clipboard'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _currentOrder.serviceType,
                        style: AppTextStyles.h3,
                      ),
                      StatusChip(status: _currentOrder.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(_currentOrder.description, style: AppTextStyles.bodyMedium),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 14, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        'Scheduled for ${DateFormatter.formatDate(_currentOrder.scheduledDate)} at ${_currentOrder.scheduledTime}',
                        style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Live Tracking Timeline
            Text(
              'LIVE REPAIR PROGRESS',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            _buildTimelineCard(),
            const SizedBox(height: AppDimensions.lg),

            // Assigned Technician Card
            if (_currentOrder.technicianName != null) ...[
              Text(
                'ASSIGNED SERVICE SPECIALIST',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              _buildTechnicianCard(),
              const SizedBox(height: AppDimensions.lg),
            ],

            // Doorstep Service Verification Code & Live Work Timer Card
            if ((_currentOrder.serviceOtp != null && _currentOrder.serviceOtp!.isNotEmpty) ||
                _currentOrder.isServiceOtpVerified ||
                _currentOrder.status == 'In Progress' ||
                (_currentOrder.status == 'Completed' && _currentOrder.workStartedAt != null)) ...[
              Text(
                _currentOrder.isServiceOtpVerified || _currentOrder.status == 'In Progress'
                    ? 'DOORSTEP VERIFICATION & WORK TIMER'
                    : 'DOORSTEP 10-MIN SERVICE OTP',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              _PeriodicRebuildWidget(
                active: !_currentOrder.isServiceOtpVerified || _currentOrder.status == 'In Progress',
                builder: (_) => _buildServiceOtpCard(),
              ),
              const SizedBox(height: AppDimensions.lg),
            ],

            // Spare Parts Transparency
            if (_currentOrder.spareParts.isNotEmpty) ...[
              Text(
                'SPARE PARTS & MATERIALS USED',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              _buildSparesCard(),
              const SizedBox(height: AppDimensions.lg),
            ],

            // Billing Summary Card
            Text(
              'PAYMENT & INVOICE SUMMARY',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            _buildBillingCard(),
            const SizedBox(height: AppDimensions.lg),

            // Customer Rating Section
            if (isCompleted) ...[
              if (_currentOrder.customerRating != null) ...[
                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  color: Colors.amber.withValues(alpha: 0.08),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Your Rating & Feedback', style: TextStyle(fontWeight: FontWeight.bold)),
                          Row(
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 16),
                              const SizedBox(width: 4),
                              Text('${_currentOrder.customerRating}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                      if (_currentOrder.customerFeedback != null && _currentOrder.customerFeedback!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('"${_currentOrder.customerFeedback}"', style: AppTextStyles.caption),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                AppButton(
                  label: 'Rate Service & Technician',
                  icon: Icons.star_rate,
                  isFullWidth: true,
                  variant: AppButtonVariant.outline,
                  onPressed: _showRatingDialog,
                ),
              ],
              const SizedBox(height: AppDimensions.md),
            ],

            // Cancel action
            if (canCancel) ...[
              AppButton(
                label: 'Cancel Service Request',
                variant: AppButtonVariant.danger,
                icon: Icons.cancel_outlined,
                isFullWidth: true,
                onPressed: _cancelOrderPrompt,
              ),
              const SizedBox(height: AppDimensions.md),
            ],

            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineCard() {
    final status = _currentOrder.status.toLowerCase();

    final steps = [
      {'title': 'Request Submitted', 'desc': 'Booking received by MS Service dispatch', 'done': true},
      {
        'title': 'Technician Assigned',
        'desc': _currentOrder.technicianName != null ? 'Assigned to ${_currentOrder.technicianName}' : 'Assigning certified technician',
        'done': _currentOrder.technicianName != null && status != 'open' && status != 'request submitted' && status != 'pending' && status != 'cancelled',
      },
      {
        'title': 'Technician Accepted & On The Way',
        'desc': 'Specialist accepted complaint & heading to your place',
        'done': status.contains('on the way') || status.contains('arrived') || status.contains('in progress') || status.contains('completed') || status.contains('paid') || status.contains('closed'),
      },
      {
        'title': 'Reached Your Place (10-Min OTP)',
        'desc': 'Share 4-digit OTP with technician to verify identity',
        'done': status.contains('arrived') || status.contains('in progress') || status.contains('completed') || status.contains('paid') || status.contains('closed'),
      },
      {
        'title': 'OTP Verified • Work In Progress',
        'desc': 'Correct technician verified & live work timer running',
        'done': status.contains('in progress') || status.contains('completed') || status.contains('paid') || status.contains('closed'),
      },
      {
        'title': 'Work Completed & Auto Bill Ready',
        'desc': 'Service finished & official PDF bill created in app',
        'done': status.contains('completed') || status.contains('paid') || status.contains('closed'),
      },
    ];

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      child: Column(
        children: List.generate(steps.length, (index) {
          final step = steps[index];
          final isDone = step['done'] as bool;
          final isLast = index == steps.length - 1;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.primary : AppColors.border,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : Text('${index + 1}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 38,
                      color: isDone ? AppColors.primary : AppColors.border,
                    ),
                ],
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step['title'] as String,
                        style: AppTextStyles.label.copyWith(
                          fontWeight: isDone ? FontWeight.bold : FontWeight.w500,
                          color: isDone ? AppColors.textPrimary : AppColors.textMuted,
                        ),
                      ),
                      Text(
                        step['desc'] as String,
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildTechnicianCard() {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primaryContainer,
            child: Text(
              _currentOrder.technicianName!.substring(0, 1),
              style: AppTextStyles.h3.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(_currentOrder.technicianName!, style: AppTextStyles.h4),
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, size: 16, color: AppColors.primary),
                  ],
                ),
                Text(
                  '${_currentOrder.technicianRating ?? 4.85} ★ Verified Appliance Engineer',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
                Text(
                  'Contact: ${_currentOrder.technicianPhone ?? '9876543210'}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          IconButton.filled(
            icon: const Icon(Icons.phone, size: 18),
            style: IconButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => SnackbarHelper.showInfo(
              context,
              'Calling ${_currentOrder.technicianName}...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceOtpCard() {
    final otp = _currentOrder.serviceOtp ?? '';
    final isVerified = _currentOrder.isServiceOtpVerified ||
        _currentOrder.status == 'In Progress' ||
        _currentOrder.status == 'Completed' ||
        _currentOrder.status == 'Closed';

    if (otp.isEmpty && !isVerified) {
      return const SizedBox.shrink();
    }

    // 10-minute OTP validity countdown
    final expiresAt = _currentOrder.serviceOtpExpiresAt;
    final remainingOtp = expiresAt != null ? expiresAt.difference(DateTime.now()) : const Duration(minutes: 10);
    final isOtpExpired = !isVerified && expiresAt != null && remainingOtp.inSeconds <= 0;
    final remMins = isOtpExpired ? '00' : (remainingOtp.inSeconds ~/ 60).toString().padLeft(2, '0');
    final remSecs = isOtpExpired ? '00' : (remainingOtp.inSeconds % 60).toString().padLeft(2, '0');

    // Live Work Duration Timer (after OTP verification)
    final workStart = _currentOrder.workStartedAt;
    final isWorkRunning = _currentOrder.status == 'In Progress';
    final workEnd = isWorkRunning
        ? DateTime.now()
        : (_currentOrder.workCompletedAt ?? DateTime.now());
    final workElapsed = workStart != null
        ? workEnd.difference(workStart)
        : Duration(seconds: _currentOrder.workDurationSeconds);

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      border: Border.all(
        color: isVerified
            ? AppColors.success.withValues(alpha: 0.6)
            : (isOtpExpired
                ? AppColors.error.withValues(alpha: 0.6)
                : AppColors.primary.withValues(alpha: 0.5)),
        width: 1.5,
      ),
      color: isVerified
          ? AppColors.successLight
          : (isOtpExpired ? AppColors.errorLight : AppColors.primaryLight.withValues(alpha: 0.2)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isVerified
                      ? AppColors.success
                      : (isOtpExpired ? AppColors.error : AppColors.primary),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isVerified
                      ? Icons.verified_user_rounded
                      : (isOtpExpired ? Icons.timer_off_rounded : Icons.security_rounded),
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVerified
                          ? 'Correct Technician Verified ✅'
                          : (isOtpExpired ? 'Service OTP Expired (10 Min)' : 'Doorstep Service Start OTP'),
                      style: AppTextStyles.h4.copyWith(
                        color: isVerified
                            ? AppColors.success
                            : (isOtpExpired ? AppColors.error : AppColors.primary),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      isVerified
                          ? '${_currentOrder.technicianName ?? "Technician"} verified on-site'
                          : (isOtpExpired
                              ? '10 minutes passed. Tap Resend OTP below.'
                              : 'Tell this 4-digit OTP to technician at your doorstep'),
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isVerified
                      ? AppColors.success.withValues(alpha: 0.2)
                      : (isOtpExpired ? AppColors.error.withValues(alpha: 0.15) : AppColors.warningLight),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Text(
                  isVerified
                      ? 'VERIFIED'
                      : (isOtpExpired ? 'EXPIRED' : '⏱️ $remMins:$remSecs'),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isVerified
                        ? AppColors.success
                        : (isOtpExpired ? AppColors.error : AppColors.warning),
                  ),
                ),
              ),
            ],
          ),

          // Live Ticking Work Duration Box (when OTP verified!)
          if (isVerified && (workStart != null || _currentOrder.workDurationSeconds > 0)) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_rounded, color: AppColors.success, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        isWorkRunning ? 'Live Work Duration' : 'Total Service Duration',
                        style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Text(
                    _formatDuration(workElapsed),
                    style: AppTextStyles.h3.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Active 10-Min OTP Digits Box
          if (!isVerified && otp.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.md),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: isOtpExpired ? AppColors.error : AppColors.primary,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < otp.length; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: (isOtpExpired ? AppColors.error : AppColors.primaryLight).withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                        ),
                        child: Text(
                          otp[i],
                          style: AppTextStyles.h2.copyWith(
                            color: isOtpExpired ? AppColors.error : AppColors.primary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            decoration: isOtpExpired ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Center(
              child: isOtpExpired
                  ? ElevatedButton.icon(
                      icon: _isResendingOtp
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.refresh, size: 16),
                      label: Text(_isResendingOtp ? 'Generating New OTP...' : 'Resend 10-Min OTP'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isResendingOtp
                          ? null
                          : () async {
                              setState(() => _isResendingOtp = true);
                              final res = await ref
                                  .read(orderControllerProvider.notifier)
                                  .resendServiceOtp(_currentOrder.id);
                              if (!context.mounted) return;
                              setState(() => _isResendingOtp = false);
                              if (res['success'] == true) {
                                SnackbarHelper.showSuccess(
                                  context,
                                  'Fresh 10-minute Service OTP generated!',
                                );
                              } else {
                                SnackbarHelper.showError(
                                  context,
                                  res['message']?.toString() ?? 'Could not resend OTP.',
                                );
                              }
                            },
                    )
                  : Text(
                      '🔒 Valid for 10 mins ($remMins:$remSecs left) — Tell this OTP to ${_currentOrder.technicianName ?? "technician"}',
                      style: AppTextStyles.caption.copyWith(
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSparesCard() {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      child: Column(
        children: [
          ..._currentOrder.spareParts.map((spare) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${spare.name} (x${spare.quantity})',
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(spare.totalPrice),
                    style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Spares Subtotal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(
                CurrencyFormatter.format(_currentOrder.sparesTotal),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillingCard() {
    final status = _currentOrder.status.toLowerCase().trim();
    final isCompleted = status.contains('completed') ||
        status.contains('paid') ||
        status.contains('closed') ||
        status.contains('resolved');

    if (!isCompleted) {
      return AppCard(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined, color: AppColors.info, size: 20),
                const SizedBox(width: 8),
                Text('Bill Generation Pending', style: AppTextStyles.h4),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Your service is currently ${_currentOrder.status}. The official tax invoice and final bill amount will be generated automatically once our technician completes the inspection and service work.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final bills = ref.watch(billingControllerProvider);
    final relatedBill = bills.cast<BillModel?>().firstWhere(
      (b) => b?.orderId == _currentOrder.id || b?.id == _currentOrder.billId,
      orElse: () => null,
    );

    if (relatedBill == null) {
      return AppCard(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Text('Service Completed - Finalizing Invoice', style: AppTextStyles.h4),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Your service has been marked completed by the technician. Official invoice is synced to your account. Pull down to refresh.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Service Charge', style: AppTextStyles.bodySmall),
              Text(CurrencyFormatter.format(relatedBill.serviceCharge), style: AppTextStyles.bodySmall),
            ],
          ),
          if (relatedBill.sparesTotal > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Spare Parts', style: AppTextStyles.bodySmall),
                Text(CurrencyFormatter.format(relatedBill.sparesTotal), style: AppTextStyles.bodySmall),
              ],
            ),
          ],
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('GST (18%)', style: AppTextStyles.bodySmall),
              Text(CurrencyFormatter.format(relatedBill.taxAmount), style: AppTextStyles.bodySmall),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(
                CurrencyFormatter.format(relatedBill.grandTotal),
                style: AppTextStyles.h3.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.receipt, size: 16),
                  label: const Text('View Full Receipt', style: TextStyle(fontSize: 12)),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    RouteNames.invoiceReceipt,
                    arguments: relatedBill,
                  ),
                ),
              ),
              if (relatedBill.paymentStatus.toLowerCase() == 'pending' || relatedBill.paymentStatus.toLowerCase() == 'unpaid') ...[
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.payment, size: 16),
                    label: const Text('Pay Now', style: TextStyle(fontSize: 12)),
                    onPressed: () => Navigator.pushNamed(
                      context,
                      RouteNames.invoiceReceipt,
                      arguments: relatedBill,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodicRebuildWidget extends StatefulWidget {
  final bool active;
  final WidgetBuilder builder;

  const _PeriodicRebuildWidget({
    required this.active,
    required this.builder,
  });

  @override
  State<_PeriodicRebuildWidget> createState() => _PeriodicRebuildWidgetState();
}

class _PeriodicRebuildWidgetState extends State<_PeriodicRebuildWidget> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant _PeriodicRebuildWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && _timer == null) {
      _start();
    } else if (!widget.active && _timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
