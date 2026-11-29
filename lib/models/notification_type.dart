/// The kinds of notification the app shows.
/// STUDENTS receive: reportReceived ("Report Submitted"), statusUpdate,
///                   issueResolved.
/// STAFF receive:    newReport (a student just sent a report).
/// No Flutter/UI imports here: icons and colors live in
/// widgets/notification_style.dart.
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