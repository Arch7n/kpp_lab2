import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/models/parcel.dart';
import '../../../core/theme/app_spacing.dart';
import '../parcels_controller.dart';

/// "Історія" tab: vertical timeline of tracking events and reactive action buttons
class ParcelHistoryTab extends StatelessWidget {
  const ParcelHistoryTab({super.key, required this.parcel});

  final Parcel parcel;

  void _share(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Трек-номер ${parcel.trackingNumber} (${parcel.carrier.title}) скопійовано'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleArchive(BuildContext context) {
    final ctrl = context.read<ParcelsController>();
    if (parcel.isArchived) {
      ctrl.unarchiveParcel(parcel.trackingNumber);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Посилку повернено з архіву в активні')),
      );
    } else {
      ctrl.archiveParcel(parcel.trackingNumber);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Посилку переміщено в архів')),
      );
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити відправлення?'),
        content: Text('Ви впевнені, що хочете видалити посилку «${parcel.title}»?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final ctrl = context.read<ParcelsController>();
      ctrl.deleteParcel(parcel.trackingNumber);
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Посилку «${parcel.title}» видалено'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Скасувати',
            onPressed: ctrl.restoreDeletedParcel,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const events = MockData.trackingHistory;
    final pillButton = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      side: BorderSide(color: scheme.primary),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    );

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen,
              AppSpacing.sm,
            ),
            itemCount: events.length,
            itemBuilder: (context, index) => _TimelineItem(
              event: events[index],
              isCurrent: index == 0,
              isLast: index == events.length - 1,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => _share(context),
                style: pillButton,
                icon: const Icon(Icons.share_outlined, size: 18),
                label: const Text('Поділитися'),
              ),
              OutlinedButton.icon(
                onPressed: () => _toggleArchive(context),
                style: pillButton,
                icon: Icon(
                  parcel.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  size: 18,
                ),
                label: Text(parcel.isArchived ? 'З архіву' : 'В архів'),
              ),
              TextButton.icon(
                onPressed: () => _confirmDelete(context),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.error,
                  minimumSize: const Size(0, 40),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Видалити'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.event,
    required this.isCurrent,
    required this.isLast,
  });

  final TrackingEvent event;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final dot = Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrent ? scheme.primary : scheme.surface,
        border: Border.all(
          color: isCurrent ? scheme.primaryContainer : scheme.outline,
          width: isCurrent ? 3 : 1.5,
        ),
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 2),
                dot,
                if (!isLast)
                  Expanded(
                    child: Container(width: 1.5, color: scheme.outlineVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        event.time,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
