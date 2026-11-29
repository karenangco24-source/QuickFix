import 'package:flutter/material.dart';

import '../models/report.dart';
import '../models/report_status.dart';
import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../theme/app_theme.dart';

/// The staff Home tab: a welcome banner, a report overview (each box opens
/// the Reports list for that status) and the newest reports to look at.
class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({
    super.key,
    required this.profileRepository,
    required this.reports,
    required this.unreadCount,
    required this.onOpenReports,
    required this.onOpenNotifications,
    required this.onOpenReport,
  });

  final ProfileRepository profileRepository;
  final Stream<List<Report>> reports;
  final Stream<int> unreadCount;

  /// Opens the Reports tab. A null filter means "all reports".
  final void Function(ReportStatus? filter) onOpenReports;
  final VoidCallback onOpenNotifications;
  final void Function(Report report) onOpenReport;

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  late final Stream<UserProfile?> _profileStream;

  @override
  void initState() {
    super.initState();
    _profileStream = widget.profileRepository.watchProfile();
  }

  String? _firstName(String? fullName) {
    final parts = (fullName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- Header ----
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    size: 28,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CampusFix',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                      Text(
                        'Campus maintenance, made easier.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                StreamBuilder<int>(
                  stream: widget.unreadCount,
                  initialData: 0,
                  builder: (context, snapshot) {
                    final unread = snapshot.data ?? 0;
                    return IconButton(
                      tooltip: 'Notifications',
                      onPressed: widget.onOpenNotifications,
                      icon: Badge.count(
                        count: unread,
                        isLabelVisible: unread > 0,
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.darkText,
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ---- Greeting ----
            StreamBuilder<UserProfile?>(
              stream: _profileStream,
              builder: (context, snapshot) {
                final firstName = _firstName(snapshot.data?.fullName);
                return Text(
                  firstName == null
                      ? 'Hello, there! 👋'
                      : 'Hello, $firstName! 👋',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                    letterSpacing: -0.7,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              "Here's what's happening on campus today.",
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppTheme.mutedText,
              ),
            ),
            const SizedBox(height: 25),

            // ---- Banner ----
            Material(
              color: AppTheme.primaryYellow,
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => widget.onOpenReports(null),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.fact_check_outlined,
                          size: 25,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Keep campus running smoothly',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Review reports and help resolve campus issues.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.darkText,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View reports',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // ---- Report overview + Needs your attention ----
            const Text(
              'Report overview',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 14),
            StreamBuilder<List<Report>>(
              stream: widget.reports,
              builder: (context, snapshot) {
                final reports = snapshot.data;
                if (reports == null) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return _buildOverview(reports);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverview(List<Report> reports) {
    int count(ReportStatus status) =>
        reports.where((r) => r.status == status).length;

    final newReports = reports
        .where((r) => r.status == ReportStatus.submitted)
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _OverviewTile(
                icon: Icons.description_outlined,
                count: count(ReportStatus.submitted),
                label: 'New',
                onTap: () => widget.onOpenReports(ReportStatus.submitted),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: _OverviewTile(
                icon: Icons.search_rounded,
                count: count(ReportStatus.inReview),
                label: 'In Review',
                onTap: () => widget.onOpenReports(ReportStatus.inReview),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: _OverviewTile(
                icon: Icons.build_outlined,
                count: count(ReportStatus.inProgress),
                label: 'In Progress',
                onTap: () => widget.onOpenReports(ReportStatus.inProgress),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: _OverviewTile(
                icon: Icons.check_circle_outline_rounded,
                count: count(ReportStatus.resolved),
                label: 'Resolved',
                onTap: () => widget.onOpenReports(ReportStatus.resolved),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        const Text(
          'Needs your attention',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkText,
          ),
        ),
        const SizedBox(height: 14),
        if (newReports.isEmpty)
          const _CaughtUpCard()
        else ...[
          for (final report in newReports.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AttentionTile(
                report: report,
                onTap: () => widget.onOpenReport(report),
              ),
            ),
          if (newReports.length > 3)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => widget.onOpenReports(ReportStatus.submitted),
                child: Text('View all ${newReports.length} new reports'),
              ),
            ),
        ],
      ],
    );
  }
}

/// A tappable box showing how many reports have one status.
class _OverviewTile extends StatelessWidget {
  const _OverviewTile({
    required this.icon,
    required this.count,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '$count $label reports. Double tap to view them.',
      child: Material(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEDE8DC)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 30, color: AppTheme.darkText),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A newly submitted report that has not been looked at yet.
class _AttentionTile extends StatelessWidget {
  const _AttentionTile({required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEDE8DC)),
          ),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.orange.shade400,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${report.location} • ${report.reporterName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'New',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaughtUpCard extends StatelessWidget {
  const _CaughtUpCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CE),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded, color: AppTheme.darkText),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'No new reports right now. You are all caught up!',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}