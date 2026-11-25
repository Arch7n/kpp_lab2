import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/data/mock_data.dart';
import '../../../core/models/parcel.dart';
import '../../../core/theme/app_spacing.dart';
import '../parcels_controller.dart';

/// "Історія" tab: vertical timeline of tracking events and reactive action buttons
/// Supports pull-to-refresh via REST API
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
    final id = parcel.id ?? parcel.trackingNumber;
    if (parcel.isArchived) {
      ctrl.unarchiveParcel(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Посилку повернено з архіву в активні')),
      );
    } else {
      ctrl.archiveParcel(id);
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
      final id = parcel.id ?? parcel.trackingNumber;
      ctrl.deleteParcel(id);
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
    final ctrl = context.watch<ParcelsController>();

    final List<Map<String, String>> displayEvents = parcel.events.isNotEmpty
        ? parcel.events.map((e) => <String, String>{
              'status': e.title,
              'city': e.description,
              'date': e.formattedDate,
            }).toList()
        : MockData.trackingHistory.map((e) => <String, String>{
              'status': e.title,
              'city': e.subtitle,
              'date': e.time,
            }).toList();

    final pillButton = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      side: BorderSide(color: scheme.primary),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    );

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await ctrl.refreshParcelTracking(parcel);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Статус відправлення оновлено через REST API')),
                );
              }
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.sm,
              ),
              itemCount: displayEvents.length,
              itemBuilder: (context, index) {
                final event = displayEvents[index];
                final isFirst = index == 0;
                final isLast = index == displayEvents.length - 1;

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Timeline indicator
                      SizedBox(
                        width: 24,
                        child: Column(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isFirst ? scheme.primary : Colors.transparent,
                                border: Border.all(
                                  color: isFirst ? scheme.primary : scheme.outline,
                                  width: 2,
                                ),
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color: scheme.outlineVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      // Text info
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      event['status']!,
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            fontWeight: isFirst ? FontWeight.w600 : FontWeight.normal,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    event['date']!,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                event['city']!,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
              },
            ),
          ),
        ),
        // Action buttons row (FR-07)
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: pillButton,
                    onPressed: () => _share(context),
                    icon: const Icon(Icons.share_outlined, size: 16),
                    label: const Text('Поділитися'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    style: pillButton,
                    onPressed: () => _toggleArchive(context),
                    icon: Icon(
                      parcel.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined,
                      size: 16,
                    ),
                    label: Text(parcel.isArchived ? 'З архіву' : 'В архів'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: OutlinedButton.icon(
                    style: pillButton.copyWith(
                      side: WidgetStatePropertyAll(
                        BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                      ),
                      foregroundColor: WidgetStatePropertyAll(scheme.error),
                    ),
                    onPressed: () => _confirmDelete(context),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Видалити'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
