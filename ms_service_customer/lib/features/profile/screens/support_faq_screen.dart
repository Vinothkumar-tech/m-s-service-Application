import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

class SupportFaqScreen extends StatelessWidget {
  const SupportFaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Help & Warranty Info'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Warranty Assurance Banner
            Container(
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF047857), Color(0xFF059669)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user, color: Colors.white, size: 28),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        '90-Day Repair Warranty',
                        style: AppTextStyles.h3.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    'All appliance repairs executed through MS Service are backed by an unconditional 90-day re-service warranty on replaced spare parts and labor.',
                    style: AppTextStyles.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            Text(
              'FREQUENTLY ASKED QUESTIONS',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            _buildFaqItem(
              'How are service charges calculated?',
              'Our service pricing starts with a fixed diagnostic inspection visit fee (₹199). If you proceed with the repair work, standard fixed labor charges apply. Any spare parts needed are charged at transparent MRP rates with bill proof.',
            ),
            _buildFaqItem(
              'What happens if the issue reoccurs after repair?',
              'Under our 90-Day MS Service Guarantee, if the exact same problem recurs within 90 days, we dispatch a senior supervisor technician to inspect and fix it with zero inspection or labor fees.',
            ),
            _buildFaqItem(
              'Are the spare parts original and genuine?',
              'Yes, 100%. All technicians carry manufacturer-certified OEM replacement components with genuine manufacturer holograms and serial warranty codes.',
            ),
            _buildFaqItem(
              'Can I reschedule or cancel my booking?',
              'Yes, you can cancel or reschedule anytime before the technician starts work directly from the "My Orders" tab with zero cancellation penalty.',
            ),
            _buildFaqItem(
              'What payment options are accepted?',
              'We support instant UPI (Google Pay, PhonePe, Paytm, BHIM), Credit/Debit Cards, Net Banking, and direct Cash payment upon service completion.',
            ),
            const SizedBox(height: AppDimensions.lg),

            // Contact Care
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Still need assistance?', style: AppTextStyles.h4),
                  const SizedBox(height: 4),
                  const Text(
                    'Our dedicated customer support representatives are available 7 days a week, 8:00 AM to 9:00 PM.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Call Toll-Free',
                          icon: Icons.phone,
                          height: 40,
                          onPressed: () =>
                              SnackbarHelper.showInfo(context, 'Calling 1800-200-8899...'),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: AppButton(
                          label: 'WhatsApp Care',
                          icon: Icons.chat,
                          variant: AppButtonVariant.secondary,
                          height: 40,
                          onPressed: () =>
                              SnackbarHelper.showInfo(context, 'Opening WhatsApp chat...'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: ThemeData(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(
              question,
              style: AppTextStyles.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                answer,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
