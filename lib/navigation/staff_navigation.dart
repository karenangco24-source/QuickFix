import 'package:flutter/material.dart';

import '../models/notification_type.dart';
import '../models/report.dart';
import '../models/report_status.dart';
import '../screens/notifications_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/staff_home_screen.dart';
import '../screens/staff_report_details_screen.dart';
import '../screens/staff_reports_screen.dart';
import '../services/app_services.dart';
import '../widgets/filter_history_controller.dart';

/// The staff app.
class StaffNavigation extends StatefulWidget {
  const StaffNavigation({super.key, required this.services});

  final AppServices services;

  @override
  State<StaffNavigation> createState() => _StaffNavigationState();
}

class _StaffNavigationState extends State<StaffNavigation> {
  int _selectedIndex = 0;

  /// The tabs the person came from, so the back arrow can return to them.
  final List<int> _history = [];

  /// Remember the filter chips of each tab so back can undo them one by one.
  final _reportsFilter = FilterHistoryController<ReportStatus>();
  final _notificationsFilter = FilterHistoryController<NotificationType>();

  late final Stream<List<Report>> _reports;
  late final Stream<int> _newReportsCount;
  late final Stream<int> _unreadNotifications;

  @override
  void initState() {
    super.initState();
    _reports =
        widget.services.staffReports.watchAllReports().asBroadcastStream();
    _newReportsCount = _reports.map(
      (reports) =>
          reports.where((r) => r.status == ReportStatus.submitted).length,
    );
    _unreadNotifications = widget.services.notifications
        .watchNotifications()
        .map((items) => items.where((n) => !n.isRead).length)
        .asBroadcastStream();
  }

  @override
  void dispose() {
    _reportsFilter.dispose();
    _notificationsFilter.dispose();
    super.dispose();
  }

  UndoableFilter? _filterFor(int tabIndex) {
    switch (tabIndex) {
      case 1:
        return _reportsFilter;
      case 2:
        return _notificationsFilter;
      default:
        return null;
    }
  }

  void _pushHistory() {
    _history.add(_selectedIndex);
    if (_history.length > 10) _history.removeAt(0);
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    if (index == 1) {
      _openReports(null);
      return;
    }
    // Leaving a tab: it starts fresh on "All" next time.
    _filterFor(_selectedIndex)?.clear();
    setState(() {
      _pushHistory();
      _selectedIndex = index;
    });
  }

  /// Opens the Reports tab, optionally already filtered to one status.
  void _openReports(ReportStatus? filter) {
    if (_selectedIndex != 1) {
      _filterFor(_selectedIndex)?.clear();
      setState(() {
        _pushHistory();
        _selectedIndex = 1;
      });
    }
    // Back from here returns to where the person came from (e.g. Home).
    _reportsFilter.reset(filter);
  }

  /// Back arrow and phone back button:
  /// 1) undo the last filter-chip tap on this tab, if there is one;
  /// 2) otherwise return to the previous tab.
  void _goBack() {
    if (_filterFor(_selectedIndex)?.undo() ?? false) return;
    _filterFor(_selectedIndex)?.clear();
    setState(() {
      _selectedIndex = _history.isNotEmpty ? _history.removeLast() : 0;
    });
  }

  void _openReportDetails(Report report) {
    final services = widget.services;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StaffReportDetailsScreen(
          report: report,
          reportRepository: services.staffReports,
          notificationRepository: services.notifications,
          profileRepository: services.profile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    final screens = [
      StaffHomeScreen(
        profileRepository: services.profile,
        reports: _reports,
        unreadCount: _unreadNotifications,
        onOpenReports: _openReports,
        onOpenNotifications: () => _selectTab(2),
        onOpenReport: _openReportDetails,
      ),
      StaffReportsScreen(
        reportRepository: services.staffReports,
        notificationRepository: services.notifications,
        profileRepository: services.profile,
        filter: _reportsFilter,
        onBack: _goBack,
      ),
      NotificationsScreen(
        repository: services.notifications,
        filterTypes: NotificationsScreen.staffTypes,
        filter: _notificationsFilter,
        onBack: _goBack,
      ),
      ProfileScreen(
        profileRepository: services.profile,
        helpRepository: services.help,
        notificationPreferences: services.notificationPreferences,
        onSignOut: services.auth.signOut,
        onBack: _goBack,
      ),
    ];

    return PopScope(
      // On Home the phone's back button leaves the app as usual; on any other
      // tab it goes back (undoing chips first, then the previous tab).
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _goBack();
      },
      child: Scaffold(
        body: IndexedStack(index: _selectedIndex, children: screens),
        bottomNavigationBar: StreamBuilder<int>(
          stream: _newReportsCount,
          initialData: 0,
          builder: (context, reportsSnapshot) {
            final reportCount = reportsSnapshot.data ?? 0;
            return StreamBuilder<int>(
              stream: _unreadNotifications,
              initialData: 0,
              builder: (context, notificationsSnapshot) {
                final unread = notificationsSnapshot.data ?? 0;
                return NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  destinations: [
                    const NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Badge.count(
                        count: reportCount,
                        isLabelVisible: reportCount > 0,
                        child: const Icon(Icons.assignment_outlined),
                      ),
                      selectedIcon: Badge.count(
                        count: reportCount,
                        isLabelVisible: reportCount > 0,
                        child: const Icon(Icons.assignment_rounded),
                      ),
                      label: 'Reports',
                    ),
                    NavigationDestination(
                      icon: Badge.count(
                        count: unread,
                        isLabelVisible: unread > 0,
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                      selectedIcon: Badge.count(
                        count: unread,
                        isLabelVisible: unread > 0,
                        child: const Icon(Icons.notifications_rounded),
                      ),
                      label: 'Notifications',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: 'Profile',
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}