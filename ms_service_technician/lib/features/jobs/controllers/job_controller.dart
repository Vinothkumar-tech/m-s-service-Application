import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_technician_jobs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/job_model.dart';

final jobControllerProvider =
    StateNotifierProvider<JobController, List<JobModel>>((ref) {
  return JobController();
});

class JobController extends StateNotifier<List<JobModel>> {
  JobController() : super(MockTechnicianJobs.initialJobs) {
    loadJobs();
  }

  Future<void> loadJobs() async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.jobs);
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res
            .map((item) => JobModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = parsed;
        debugPrint('[JobController] Loaded ${parsed.length} jobs from backend.');
      }
    } catch (e) {
      debugPrint('[JobController] loadJobs error: $e');
    }
  }

  Future<void> startTravel(String jobId) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            status: 'On The Way',
            technicianNotes: job.technicianNotes.isEmpty
                ? 'Dispatched to customer location.'
                : '${job.technicianNotes}\nDispatched to location.',
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/travel/', {});
    } catch (e) {
      debugPrint('[JobController] startTravel error: $e');
    }
  }

  Future<Map<String, dynamic>> requestArrivalOtp(String jobId, {bool resend = false}) async {
    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.jobs}$jobId/request-arrival-otp/',
        {'resend': resend, 'force_regenerate': resend},
      );
      DateTime? expiresAt;
      if (res is Map && res['otpExpiresAt'] != null) {
        expiresAt = DateTime.tryParse(res['otpExpiresAt'].toString())?.toLocal();
      }
      expiresAt ??= DateTime.now().add(const Duration(minutes: 10));

      state = [
        for (final job in state)
          if (job.id == jobId)
            job.copyWith(
              status: job.status == 'In Progress' || job.status == 'Completed' ? job.status : 'Arrived',
              serviceOtpRequired: true,
              serviceOtpExpiresAt: expiresAt,
            )
          else
            job,
      ];
      return {
        'success': true,
        'message': (res is Map && res['message'] != null)
            ? res['message'].toString()
            : 'Reached customer place! 10-min Service OTP sent to Customer App.',
        'otpExpiresAt': expiresAt,
      };
    } catch (e) {
      debugPrint('[JobController] requestArrivalOtp error: $e');
      return {'success': false, 'message': e.toString().replaceAll('Exception:', '').trim()};
    }
  }

  Future<Map<String, dynamic>> verifyServiceOtp(String jobId, String otp) async {
    try {
      final res = await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/verify-service-otp/', {'otp': otp});
      if (res != null && res is Map && res['error'] != null) {
        return {'success': false, 'message': res['error'].toString()};
      }
      DateTime startedAt = DateTime.now();
      if (res is Map && res['workStartedAt'] != null) {
        startedAt = DateTime.tryParse(res['workStartedAt'].toString())?.toLocal() ?? startedAt;
      }
      state = [
        for (final job in state)
          if (job.id == jobId)
            job.copyWith(
              status: 'In Progress',
              isServiceOtpVerified: true,
              serviceOtpRequired: false,
              workStartedAt: startedAt,
              technicianNotes: job.technicianNotes.isEmpty
                  ? 'Doorstep OTP verified. Correct customer confirmed. Work timer started.'
                  : '${job.technicianNotes}\nDoorstep OTP verified. Work timer started.',
            )
          else
            job,
      ];
      return {
        'success': true,
        'message': (res is Map && res['message'] != null)
            ? res['message'].toString()
            : 'Correct Customer Verified OK! Live work duration timer started.',
        'workStartedAt': startedAt,
      };
    } catch (e) {
      debugPrint('[JobController] verifyServiceOtp error: $e');
      return {'success': false, 'message': e.toString().replaceAll('Exception:', '').trim()};
    }
  }

  Future<void> startWork(String jobId) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            status: 'In Progress',
            technicianNotes: job.technicianNotes.isEmpty
                ? 'Arrived on site. Diagnostic examination in progress.'
                : '${job.technicianNotes}\nArrived on site. Work started.',
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/start-work/', {});
    } catch (e) {
      debugPrint('[JobController] startWork error: $e');
    }
  }

  Future<void> markSpareRequired(String jobId, String reason) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            status: 'Spare Required',
            technicianNotes: '${job.technicianNotes}\n[Spare Part Requisition]: $reason',
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/spare-required/', {
        'reason': reason,
      });
    } catch (e) {
      debugPrint('[JobController] markSpareRequired error: $e');
    }
  }

  Future<void> addSparePart(String jobId, SparePartModel part) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            spareParts: [...job.spareParts, part],
            status: job.status == 'Spare Required' ? 'In Progress' : job.status,
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/add-spare/', part.toJson());
    } catch (e) {
      debugPrint('[JobController] addSparePart error: $e');
    }
  }

  Future<void> removeSparePart(String jobId, int index) async {
    final currentJob = state.firstWhere((j) => j.id == jobId, orElse: () => state.first);
    final partToRemove = (index >= 0 && index < currentJob.spareParts.length)
        ? currentJob.spareParts[index]
        : null;

    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            spareParts: [
              for (int i = 0; i < job.spareParts.length; i++)
                if (i != index) job.spareParts[i],
            ],
          )
        else
          job,
    ];

    if (partToRemove != null) {
      try {
        await ApiClient.instance.delete('${ApiEndpoints.jobs}$jobId/remove-spare/', {
          'name': partToRemove.name,
        });
      } catch (e) {
        debugPrint('[JobController] removeSparePart error: $e');
      }
    }
  }

  Future<void> updateNotes(String jobId, String notes) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(technicianNotes: notes)
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/update-notes/', {
        'notes': notes,
      });
    } catch (e) {
      debugPrint('[JobController] updateNotes error: $e');
    }
  }

  Future<void> completeJob({
    required String jobId,
    required String paymentMode,
    required bool isPaid,
    String? finalNotes,
  }) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            status: 'Completed',
            paymentMode: paymentMode,
            paymentStatus: isPaid ? 'Paid' : 'Pending',
            completedAt: DateTime.now(),
            technicianNotes: finalNotes != null && finalNotes.isNotEmpty
                ? '${job.technicianNotes}\n[Completion Note]: $finalNotes'
                : job.technicianNotes,
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/complete/', {
        'paymentMode': paymentMode,
        'isPaid': isPaid,
        'finalNotes': finalNotes ?? '',
      });
    } catch (e) {
      debugPrint('[JobController] completeJob error: $e');
    }
  }

  Future<void> recordPayment(String jobId, String paymentMode) async {
    state = [
      for (final job in state)
        if (job.id == jobId)
          job.copyWith(
            paymentStatus: 'Paid',
            paymentMode: paymentMode,
          )
        else
          job,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.jobs}$jobId/record-payment/', {
        'paymentMode': paymentMode,
      });
    } catch (e) {
      debugPrint('[JobController] recordPayment error: $e');
    }
  }

  Future<Map<String, dynamic>?> getBill(String jobId) async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.jobBill(jobId));
      if (res is Map<String, dynamic>) {
        return res;
      }
    } catch (e) {
      debugPrint('[JobController] getBill error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> generateBill(String jobId, Map<String, dynamic> billData) async {
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.generateBill(jobId), billData);
      if (res is Map<String, dynamic>) {
        debugPrint('[JobController] Bill generated successfully for $jobId: ${res['invoiceNumber']}');
        return res;
      }
    } catch (e) {
      debugPrint('[JobController] generateBill error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> shareBill(String jobId) async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.shareBill(jobId));
      if (res is Map<String, dynamic>) {
        return res;
      }
    } catch (e) {
      debugPrint('[JobController] shareBill error: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> sendBillEmailPdf(String jobId, {String? email}) async {
    try {
      final res = await ApiClient.instance.post(
        ApiEndpoints.sendBillEmail(jobId),
        {if (email != null && email.isNotEmpty) 'email': email},
      );
      if (res is Map && res['status'] == 'success') {
        return {'success': true, 'message': res['message']?.toString() ?? 'PDF invoice emailed!'};
      }
      return {'success': false, 'message': (res is Map ? res['error']?.toString() : null) ?? 'Could not send email'};
    } catch (e) {
      debugPrint('[JobController] sendBillEmailPdf error: $e');
      return {'success': false, 'message': e.toString().replaceAll('Exception:', '').trim()};
    }
  }

  Future<bool> notifyAdmin(String jobId, {String? notes}) async {
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.notifyAdmin(jobId), {
        'notes': notes ?? '',
      });
      return res != null && res['status'] == 'success';
    } catch (e) {
      debugPrint('[JobController] notifyAdmin error: $e');
      return false;
    }
  }
}

