import 'package:flutter/material.dart';

import '../models/notification_type.dart';
import '../repositories/notification_repository.dart';
import '../viewmodels/notifications_viewmodel.dart';
import '../widgets/filter_history_controller.dart';
import '../widgets/notification_tile.dart';
import '../widgets/scrollable_filter_bar.dart';
import '../widgets/tab_back_button.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.repository,
    required this.filter,
    this.filterTypes = studentTypes,
    this.onBack,
  });

  final NotificationRepository repository;

  /// Remembers the selected chip and the chips before it (for the back arrow).
  final FilterHistoryController<NotificationType> filter;

  /// Which categories appear as filter chips (besides "All").
  /// With only one category, the filter bar is hidden.
  final List<NotificationType> filterTypes;

  /// Shows a back arrow that undoes chip taps, then returns to the previous tab.
  final VoidCallback? onBack;

  /// Students: submitted, status updates and resolved issues.
  static const List<NotificationType> studentTypes = [
    NotificationType.reportReceived,
    NotificationType.statusUpdate,
    NotificationType.issueResolved,
  ];

  /// Staff: new reports from students.
  static const List<NotificationType> staffTypes = [
    NotificationType.newReport,
  ];

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = NotificationsViewModel(widget.repository);
    _viewModel.selectFilter(widget.filter.selected);
    widget.filter.addListener(_syncFilter);
    _viewModel.load();
  }

  @override
  void dispose() {
    widget.filter.removeListener(_syncFilter);
    _viewModel.dispose();
    super.dispose();
  }

  /// Keeps the list in step with the chip chosen (or undone) in the controller.
  void _syncFilter() {
    _viewModel.selectFilter(widget.filter.selected);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            leading: widget.onBack == null
                ? null
                : TabBackButton(onPressed: widget.onBack!),
            actions: [
              TextButton(
                onPressed:
                    _viewModel.unreadCount == 0 ? null : _viewModel.markAllAsRead,
                child: const Text('Mark all read'),
              ),
            ],
          ),
          body: _buildBody(context),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_viewModel.errorMessage != null) {
      return _MessageView(
        message: _viewModel.errorMessage!,
        actionLabel: 'Try again',
        onAction: _viewModel.load,
      );
    }
    if (_viewModel.isEmpty) {
      return const _MessageView(message: 'You have no notifications yet.');
    }

    final items = _viewModel.visibleNotifications;
    final unread = _viewModel.unreadCount;

    return Column(
      children: [
        if (widget.filterTypes.length > 1)
          ScrollableFilterBar<NotificationType>(
            options: [
              const FilterOption<NotificationType>(label: 'All', value: null),
              for (final type in widget.filterTypes)
                FilterOption<NotificationType>(label: type.label, value: type),
            ],
            selected: widget.filter.selected,
            onSelected: widget.filter.select,
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              unread == 0 ? 'You are all caught up.' : '$unread unread',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const _MessageView(message: 'No notifications in this category.')
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    for (final notification in items)
                      NotificationTile(
                        notification: notification,
                        timeText: _viewModel.timeText(notification),
                        onTap: () => _viewModel.markAsRead(notification.id),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}