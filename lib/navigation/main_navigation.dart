import 'package:flutter/material.dart';

import '../models/notification_type.dart';
import '../models/report_status.dart';
import '../screens/home_screen.dart';
import '../screens/my_reports_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/report_issue_screen.dart';
import '../services/app_services.dart';
import '../widgets/filter_history_controller.dart';

/// The student app.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key, required this.services});

  final AppServices services;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  /// The tabs the person came from, so the back arrow can return to them.
  final List<int> _history = [];

  /// Remember the filter chips of each tab so back can undo them one by one.
  final _myReportsFilter = FilterHistoryController<ReportStatus>();
  final _notificationsFilter = FilterHistoryController<NotificationType>();

  late final Stream<int> _unreadCount;

  @override
  void initState() {
    super.initState();
    _unreadCount = widget.services.notifications
        .watchNotifications()
        .map((items) => items.where((n) => !n.isRead).length);
  }

  @override
  void dispose() {
    _myReportsFilter.dispose();
    _notificationsFilter.dispose();
    super.dispose();
  }

  UndoableFilter? _filterFor(int tabIndex) {
    switch (tabIndex) {
      case 1:
        return _myReportsFilter;
      case 2:
        return _notificationsFilter;
      default:
        return null;
    }
  }

  void _openReportForm() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportIssueScreen(
          reportRepository: widget.services.reports,
          notificationRepository: widget.services.notifications,
          profileRepository: widget.services.profile,
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    // Leaving a tab: it starts fresh on "All" next time.
    _filterFor(_selectedIndex)?.clear();
    setState(() {
      _history.add(_selectedIndex);
      if (_history.length > 10) _history.removeAt(0);
      _selectedIndex = index;
    });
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

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    final screens = [
      HomeScreen(
        profileRepository: services.profile,
        onReportTap: _openReportForm,
        onMyReportsTap: () => _selectTab(1),
        onNotificationsTap: () => _selectTab(2),
      ),
      MyReportsScreen(
        repository: services.reports,
        filter: _myReportsFilter,
        onBack: _goBack,
      ),
      NotificationsScreen(
        repository: services.notifications,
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
        body: IndexedStack(
          index: _selectedIndex,
          children: screens,
        ),
        bottomNavigationBar: StreamBuilder<int>(
          stream: _unreadCount,
          initialData: 0,
          builder: (context, snapshot) {
            final unread = snapshot.data ?? 0;
            return NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment_rounded),
                  label: 'My Reports',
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
        ),
      ),
    );
  }
}