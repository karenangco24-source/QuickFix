import 'package:flutter/material.dart';

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({
    super.key,
    required this.syncStatus,
  });

  final String syncStatus;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final IconData icon;
    late final Color color;

    switch (syncStatus) {
      case 'pending':
        label = 'Pending Sync';
        icon = Icons.cloud_upload_outlined;
        color = Colors.orange.shade800;
        break;

      case 'syncing':
        label = 'Syncing...';
        icon = Icons.sync;
        color = Colors.blue.shade800;
        break;

      case 'synced':
        label = 'Synced';
        icon = Icons.cloud_done_outlined;
        color = Colors.green.shade800;
        break;

      default:
        label = 'Pending Sync';
        icon = Icons.cloud_upload_outlined;
        color = Colors.orange.shade800;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
