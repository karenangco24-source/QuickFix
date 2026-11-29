import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/campus_locations.dart';
import '../models/report.dart';
import '../repositories/notification_repository.dart';
import '../repositories/report_repository.dart';
import '../repositories/profile_repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/report_issue_viewmodel.dart';
import '../widgets/status_chip.dart';

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({
    super.key,
    required this.reportRepository,
    required this.notificationRepository,
    required this.profileRepository,
  });

  final ReportRepository reportRepository;
  final NotificationRepository notificationRepository;
  final ProfileRepository profileRepository;

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _locationDetailController = TextEditingController();
  final _descriptionController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();
  late final ReportIssueViewModel _viewModel;

  String? _selectedIssueType;
  XFile? _selectedImage;

  @override
  void initState() {
    super.initState();
    _viewModel = ReportIssueViewModel(
      reportRepository: widget.reportRepository,
      notificationRepository: widget.notificationRepository,
      profileRepository: widget.profileRepository,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _locationDetailController.dispose();
    _descriptionController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    FocusScope.of(context).unfocus();
    final current = _locationController.text.trim();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _LocationPickerSheet(
        selected: current.isEmpty ? null : current,
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      _locationController.text = chosen;
    });
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (!mounted || image == null) return;

      setState(() {
        _selectedImage = image;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select a photo. Please try again.'),
        ),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  Future<void> _submitReport() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final report = await _viewModel.submit(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _selectedIssueType!,
      location: CampusLocations.compose(
        _locationController.text.trim(),
        _locationDetailController.text,
      ),
      photoPath: _selectedImage?.path,
    );

    if (!mounted) return;

    if (report == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit your report. Please try again.'),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SubmissionConfirmationScreen(report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Report an Issue',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'What needs fixing?',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tell us about the problem so the right team can address it.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 28),

              _buildLabel('Issue Type *'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedIssueType,
                isExpanded: true,
                decoration: _inputDecoration(
                  hint: 'Select the type of issue',
                  icon: Icons.category_outlined,
                ),
                items: ReportIssueViewModel.issueTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedIssueType = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select an issue type.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 22),

              _buildLabel('Title *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  hint: 'e.g. Broken light in hallway',
                  icon: Icons.title_rounded,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a short title.';
                  }
                  if (value.trim().length < 3) {
                    return 'Please enter at least 3 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              _buildLabel('Location *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationController,
                readOnly: true,
                onTap: _pickLocation,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: _inputDecoration(
                  hint: 'Tap to choose a location',
                  icon: Icons.location_on_outlined,
                ).copyWith(suffixIcon: const Icon(Icons.arrow_drop_down)),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please choose the location.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap to see the full list. You can also search inside it.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 14),

              _buildLabel('Specific spot (Optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _locationDetailController,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  hint: 'e.g. near the door, beside the elevator',
                  icon: Icons.pin_drop_outlined,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Add a landmark if it helps staff find the problem.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 22),

              _buildLabel('Description *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 6,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  hint: 'Describe the problem and where it is happening...',
                  icon: Icons.description_outlined,
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please describe the issue.';
                  }
                  if (value.trim().length < 10) {
                    return 'Please provide at least 10 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              _buildLabel('Photo (Optional)'),
              const SizedBox(height: 8),
              if (_selectedImage == null)
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Attach a Photo'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.darkText,
                    minimumSize: const Size(double.infinity, 52),
                    side: BorderSide(
                      color: AppTheme.darkText.withValues(alpha: 0.2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppTheme.darkText.withValues(alpha: 0.15),
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_selectedImage!.path),
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Photo attached',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove photo',
                        onPressed: _removeImage,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 32),

              ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  final isSubmitting = _viewModel.isSubmitting;
                  return SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: isSubmitting ? null : _submitReport,
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(
                        isSubmitting ? 'Submitting...' : 'Submit Report',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryYellow,
                        foregroundColor: AppTheme.darkText,
                        disabledBackgroundColor:
                            AppTheme.primaryYellow.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text(
                '* Required fields',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppTheme.darkText,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      alignLabelWithHint: alignLabelWithHint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppTheme.darkText.withValues(alpha: 0.15),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppTheme.darkText.withValues(alpha: 0.15),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppTheme.primaryYellow,
          width: 2,
        ),
      ),
    );
  }
}

/// The full list of places, grouped by floor, with a search box on top.
/// Returns the chosen place when the student taps one.
class _LocationPickerSheet extends StatefulWidget {
  const _LocationPickerSheet({this.selected});

  final String? selected;

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _placeTile(String place) {
    final isSelected = place == widget.selected;
    return ListTile(
      title: Text(
        place,
        style: TextStyle(
          fontSize: 16,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: AppTheme.darkText,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppTheme.darkText)
          : null,
      onTap: () => Navigator.of(context).pop(place),
    );
  }

  Widget _buildList() {
    final searching = _query.trim().isNotEmpty;

    if (searching) {
      final results = CampusLocations.search(_query);
      if (results.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No locations match "${_query.trim()}".',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppTheme.mutedText),
            ),
          ),
        );
      }
      return ListView(
        children: [for (final place in results) _placeTile(place)],
      );
    }

    return ListView(
      children: [
        for (final entry in CampusLocations.groups.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              entry.key.toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                color: AppTheme.mutedText,
              ),
            ),
          ),
          for (final place in entry.value) _placeTile(place),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.viewInsets.bottom) * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.darkText.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Choose the location',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search, e.g. 1005 or restroom',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }
}

class SubmissionConfirmationScreen extends StatelessWidget {
  final Report report;

  const SubmissionConfirmationScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The back arrow is shown automatically, so the student can always
      // go back to where they came from.
      appBar: AppBar(
        title: const Text(
          'Submission Confirmation',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 68,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Report Submitted!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Thank you for helping improve our campus. '
                  'You can follow it in the My Reports tab.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppTheme.mutedText,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.darkText.withValues(alpha: 0.12),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REPORT NUMBER',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.mutedText,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        report.id,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const Divider(height: 30),
                      const Text(
                        'INITIAL STATUS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.mutedText,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StatusChip(status: report.status),
                      const SizedBox(height: 24),
                      const Text(
                        'REPORT DETAILS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.mutedText,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _detailRow(Icons.title_rounded, report.title),
                      const SizedBox(height: 10),
                      _detailRow(Icons.category_outlined, report.category),
                      const SizedBox(height: 10),
                      _detailRow(
                        Icons.location_on_outlined,
                        report.location,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryYellow,
                      foregroundColor: AppTheme.darkText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: AppTheme.mutedText,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.darkText,
            ),
          ),
        ),
      ],
    );
  }
}