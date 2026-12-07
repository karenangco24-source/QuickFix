import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  final ProfileRepository profileRepository;
  final VoidCallback onReportTap;
  final VoidCallback onMyReportsTap;
  final VoidCallback onNotificationsTap;

  const HomeScreen({
    super.key,
    required this.profileRepository,
    required this.onReportTap,
    required this.onMyReportsTap,
    required this.onNotificationsTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        'A better campus starts here.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: widget.onNotificationsTap,
                  icon: const Icon(Icons.notifications_none_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.darkText,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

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
              'Notice something that needs fixing? '
              'Your report helps make our campus better.',
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppTheme.mutedText,
              ),
            ),

            const SizedBox(height: 24),

            Material(
              color: AppTheme.primaryYellow,
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onReportTap,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 25,
                              color: AppTheme.darkText,
                            ),
                          ),

                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.35),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.home_repair_service_rounded,
                              size: 43,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 17),

                      const Text(
                        'Something needs fixing?',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),

                      const SizedBox(height: 7),

                      const Text(
                        'From damaged chairs to broken lights, '
                        'let the maintenance team know.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppTheme.darkText,
                        ),
                      ),

                      const SizedBox(height: 19),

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
                              'Report an Issue',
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

            const SizedBox(height: 28),

            const Text(
              'Quick access',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _QuickAccessCard(
                    icon: Icons.assignment_outlined,
                    title: 'My Reports',
                    subtitle: 'Track your issues',
                    onTap: widget.onMyReportsTap,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: _QuickAccessCard(
                    icon: Icons.notifications_active_outlined,
                    title: 'Notifications',
                    subtitle: 'See updates',
                    onTap: widget.onNotificationsTap,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              'What can you report?',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Help us identify problems around campus.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.mutedText,
              ),
            ),

            const SizedBox(height: 15),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.65,
              children: const [
                _ReportTypeCard(
                  icon: Icons.chair_alt_rounded,
                  title: 'Damaged furniture',
                  description: 'Broken chairs and desks',
                ),
                _ReportTypeCard(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'Electrical issues',
                  description: 'Lights and outlets',
                ),
                _ReportTypeCard(
                  icon: Icons.water_drop_outlined,
                  title: 'Plumbing problems',
                  description: 'Leaks and water issues',
                ),
                _ReportTypeCard(
                  icon: Icons.cleaning_services_outlined,
                  title: 'Cleanliness',
                  description: 'Waste and sanitation',
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              'How CampusFix works',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFF4E7C3),
                ),
              ),
              child: const Column(
                children: [
                  _HowItWorksStep(
                    number: '01',
                    icon: Icons.edit_note_rounded,
                    title: 'Report an issue',
                    description:
                        'Describe the problem and provide its exact location.',
                  ),

                  SizedBox(height: 19),

                  _HowItWorksStep(
                    number: '02',
                    icon: Icons.manage_search_rounded,
                    title: 'The team reviews it',
                    description:
                        'Your concern is received and reviewed by the maintenance team.',
                  ),

                  SizedBox(height: 19),

                  _HowItWorksStep(
                    number: '03',
                    icon: Icons.task_alt_rounded,
                    title: 'Track the progress',
                    description:
                        'Check your reports for updates on their status.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AppTheme.darkText,
                    size: 25,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Small reports, better campus',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppTheme.darkText,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Include the exact location and a clear '
                          'description to help the maintenance team.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickAccessCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardWhite,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFEDE8DC),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 27, color: AppTheme.darkText),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _ReportTypeCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEDE8DC),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1C2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppTheme.darkText,
              size: 22,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppTheme.mutedText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksStep extends StatelessWidget {
  final String number;
  final IconData icon;
  final String title;
  final String description;

  const _HowItWorksStep({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppTheme.primaryYellow,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            icon,
            size: 23,
            color: AppTheme.darkText,
          ),
        ),

        const SizedBox(width: 13),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number  ·  $title',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
