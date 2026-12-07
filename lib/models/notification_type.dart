enum NotificationType {
  reportReceived,
  statusUpdate,
  issueResolved,
  newReport;

  String get label {
    switch (this) {
      case NotificationType.reportReceived:
        return 'Report Submitted';
      case NotificationType.statusUpdate:
        return 'Status Update';
      case NotificationType.issueResolved:
        return 'Issue Resolved';
      case NotificationType.newReport:
        return 'New Report';
    }
  }
}