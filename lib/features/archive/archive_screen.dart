import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/parcel.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../parcels/parcel_details_screen.dart';
import '../parcels/parcels_controller.dart';

/// Archive of received parcels managed by ParcelsController
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  void _openParcel(BuildContext context, Parcel parcel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParcelDetailsScreen(parcel: parcel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ParcelsController>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final parcels = controller.filteredArchivedParcels;

    return Scaffold(
      appBar: AppBar(title: const Text('Архів')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        children: [
          AppSearchField(
            hintText: 'Пошук в архіві',
            onChanged: controller.setArchiveSearchQuery,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Отримано посилок: ${controller.archivedCount}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final parcel in parcels)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ParcelCard(
                parcel: parcel,
                faded: true,
                onTap: () => _openParcel(context, parcel),
              ),
            ),
          if (parcels.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: Center(
                child: Text(
                  controller.archiveSearchQuery.isNotEmpty
                      ? 'Нічого не знайдено в архіві за запитом «${controller.archiveSearchQuery}»'
                      : 'В архіві немає посилок',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
