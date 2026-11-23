enum JobStatus {
  assigned,
  onTheWay,
  inProgress,
  spareRequired,
  completed,
  cancelled;

  String get displayName {
    switch (this) {
      case JobStatus.assigned:
        return 'Assigned';
      case JobStatus.onTheWay:
        return 'On The Way';
      case JobStatus.inProgress:
        return 'In Progress';
      case JobStatus.spareRequired:
        return 'Spare Required';
      case JobStatus.completed:
        return 'Completed';
      case JobStatus.cancelled:
        return 'Cancelled';
    }
  }
}

enum DutyStatus {
  onDuty,
  offDuty,
  onBreak;

  String get displayName {
    switch (this) {
      case DutyStatus.onDuty:
        return 'On Duty';
      case DutyStatus.offDuty:
        return 'Off Duty';
      case DutyStatus.onBreak:
        return 'On Break';
    }
  }
}
