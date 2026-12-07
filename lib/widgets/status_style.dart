import 'package:flutter/material.dart';

import '../models/report_status.dart';

extension ReportStatusStyle on ReportStatus {
  IconData get icon {
    switch (this) {
      case ReportStatus.submitted:
        return Icons.inbox_outlined;
      case ReportStatus.inReview:
        return Icons.search;
      case ReportStatus.inProgress:
        return Icons.build_outlined;
      case ReportStatus.resolved:
        return Icons.check_circle_outline;
    }
  }

  Color get color {
    switch (this) {
      case ReportStatus.submitted:
        return Colors.blue.shade800;
      case ReportStatus.inReview:
        return Colors.indigo.shade700;
      case ReportStatus.inProgress:
        return const Color(0xFFB34700);
      case ReportStatus.resolved:
        return Colors.green.shade900;
    }
  }
}
