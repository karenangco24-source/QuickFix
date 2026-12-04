import 'package:flutter/material.dart';

import '../models/report.dart';
import '../models/report_status.dart';
import '../repositories/notification_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/staff_report_repository.dart';
import '../viewmodels/staff_reports_viewmodel.dart';
import '../widgets/filter_history_controller.dart';
import '../widgets/report_card.dart';
import '../widgets/scrollable_filter_bar.dart';
import '../widgets/tab_back_button.dart';
import 'staff_report_details_screen.dart';

class StaffReportsScreen extends StatefulWidget {
  const StaffReportsScreen({
    super.key,
    required this.reportRepository,
    required this.notificationRepository,
    required this.profileRepository,
    required this.filter,
    this.onBack,
  });

  final StaffReportRepository reportRepository;
  final NotificationRepository notificationRepository;
  final ProfileRepository profileRepository;

  /// Remembers the selected chip and the chips before it (for the back arrow).
  /// The Home boxes also use it to open this tab already filtered.
  final FilterHistoryController<ReportStatus> filter;

  /// Shows a back arrow that undoes chip taps, then returns to the previous tab.
  final VoidCallback? onBack;

  @override
  State<StaffReportsScreen> createState() => _StaffReportsScreenState();
}

class _StaffReportsScreenState extends State<StaffReportsScreen> {
  late final StaffReportsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = StaffReportsViewModel(widget.reportRepository);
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

  void _openDetails(Report report) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StaffReportDetailsScreen(
          report: report,
          reportRepository: widget.reportRepository,
          notificationRepository: widget.notificationRepository,
          profileRepository: widget.profileRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        leading: widget.onBack == null
            ? null
            : TabBackButton(onPressed: widget.onBack!),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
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
            return const _MessageView(
              message: 'No reports have been submitted yet.',
            );
          }

          final items = _viewModel.visibleReports;
          return Column(
            children: [
              ScrollableFilterBar<ReportStatus>(
                options: [
                  FilterOption<ReportStatus>(
                    label: 'All (${_viewModel.countFor(null)})',
                    value: null,
                  ),
                  for (final status in ReportStatus.values)
                    FilterOption<ReportStatus>(
                      label: '${status.label} (${_viewModel.countFor(status)})',
                      value: status,
                    ),
                ],
                selected: widget.filter.selected,
                onSelected: widget.filter.select,
              ),
              Expanded(
                child: items.isEmpty
                    ? const _MessageView(
                        message: 'No reports with this status.',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [
                          for (final report in items)
                            ReportCard(
                              report: report,
                              showReporter: true,
                              onTap: () => _openDetails(report),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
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