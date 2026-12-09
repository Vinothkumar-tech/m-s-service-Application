import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/booking_controller.dart';
import '../models/booking_model.dart';

class BookingListScreen extends ConsumerStatefulWidget {
  const BookingListScreen({super.key});

  @override
  ConsumerState<BookingListScreen> createState() => _BookingListScreenState();
}

class _BookingListScreenState extends ConsumerState<BookingListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  final List<String> _filters = [
    'All',
    'Confirmed',
    'Pending',
    'Rescheduled',
    'Cancelled',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showBookingDetails(BookingModel booking) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(booking.id, style: AppTextStyles.h3),
                StatusChip(status: booking.status),
              ],
            ),
            const Divider(height: AppDimensions.base),
            Text('Customer: ${booking.customerName}', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
            Text('Mobile: ${booking.customerMobile}', style: AppTextStyles.bodyMedium),
            Text('Service Type: ${booking.serviceType}', style: AppTextStyles.bodyMedium),
            Text('Address: ${booking.address}', style: AppTextStyles.bodySmall),
            const SizedBox(height: AppDimensions.sm),
            Text(
              'Scheduled Date: ${DateFormatter.formatDate(booking.bookingDate)} at ${booking.bookingTime}',
              style: AppTextStyles.subtitle2.copyWith(color: AppColors.primary),
            ),
            if (booking.notes.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.xs),
              Text('Notes: ${booking.notes}', style: AppTextStyles.caption),
            ],
            const SizedBox(height: AppDimensions.lg),
            Row(
              children: [
                if (booking.status != 'Cancelled' && booking.status != 'Confirmed')
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        ref.read(bookingControllerProvider.notifier).confirmBooking(booking.id);
                        Navigator.pop(ctx);
                        SnackbarHelper.showSuccess(context, 'Booking confirmed');
                      },
                      child: const Text('Confirm'),
                    ),
                  ),
                if (booking.status != 'Cancelled') ...[
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _rescheduleDialog(booking);
                      },
                      child: const Text('Reschedule'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _rescheduleDialog(BookingModel booking) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: booking.bookingDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );

    if (pickedDate != null && mounted) {
      ref.read(bookingControllerProvider.notifier).rescheduleBooking(
            booking.id,
            pickedDate,
            '11:00 AM',
          );
      SnackbarHelper.showSuccess(
        context,
        'Booking rescheduled to ${DateFormatter.formatDate(pickedDate)}',
      );
    }
  }

  void _confirmCancel(BookingModel booking) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Cancel Booking',
      message: 'Are you sure you want to cancel booking ${booking.id} for ${booking.customerName}?',
      confirmLabel: 'Cancel Booking',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      ref.read(bookingControllerProvider.notifier).cancelBooking(booking.id);
      SnackbarHelper.showSuccess(context, 'Booking cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final allBookings = ref.watch(bookingControllerProvider);

    final filtered = allBookings.where((b) {
      final matchesSearch = _searchQuery.isEmpty ||
          b.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.serviceType.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'All') return true;
      return b.status.toLowerCase() == _selectedFilter.toLowerCase();
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Booking Management'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.sm + 2,
            ),
            child: Column(
              children: [
                AppSearchBar(
                  controller: _searchController,
                  hintText: 'Search bookings by ID, customer, service...',
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
                const SizedBox(height: AppDimensions.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((f) {
                      return AppFilterButton(
                        label: f,
                        isSelected: _selectedFilter == f,
                        onTap: () {
                          setState(() {
                            _selectedFilter = f;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: filtered.isEmpty
                ? const AppEmptyState(
                    title: 'No Bookings Found',
                    description: 'No bookings match current filter.',
                    icon: Icons.calendar_today_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return AppCard(
                        onTap: () => _showBookingDetails(item),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.id,
                                    style: AppTextStyles.h4,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                StatusChip(status: item.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.customerName,
                              style: AppTextStyles.h4,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              item.serviceType,
                              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.event_outlined, size: 14, color: AppColors.textMuted),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${DateFormatter.formatDate(item.bookingDate)} at ${item.bookingTime}',
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: AppDimensions.base),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.technicianName != null
                                        ? 'Tech: ${item.technicianName}'
                                        : 'Tech: Unassigned',
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (item.status != 'Cancelled') ...[
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => _rescheduleDialog(item),
                                        child: const Text('Reschedule'),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        icon: const Icon(Icons.cancel_outlined, size: 18, color: AppColors.error),
                                        tooltip: 'Cancel Booking',
                                        padding: const EdgeInsets.all(4),
                                        constraints: const BoxConstraints(),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _confirmCancel(item),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
