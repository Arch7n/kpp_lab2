// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/parcel.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import 'parcels_controller.dart';

/// List of active parcels with filter chips, search and sorting (managed by ParcelsController)
class ParcelsScreen extends StatelessWidget {
  const ParcelsScreen({super.key, this.onOpenParcel});

  final ValueChanged<Parcel>? onOpenParcel;

  static const List<String> _filters = [
    'Усі',
    'Нова пошта',
    'Укрпошта',
    'Meest',
    'У дорозі',
    'У відділенні',
    'Проблемні',
  ];

  void _showSortSheet(BuildContext context, ParcelsController controller) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Сортування посилок',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              for (final option in ParcelSortOption.values)
                RadioListTile<ParcelSortOption>(
                  value: option,
                  groupValue: controller.sortOption,
                  title: Text(option.label),
                  onChanged: (val) {
                    if (val != null) {
                      controller.setSortOption(val);
                      Navigator.of(ctx).pop();
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ParcelsController>();
    final parcels = controller.filteredActiveParcels;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Посилки'),
        actions: [
          IconButton(
            onPressed: () => _showSortSheet(context, controller),
            tooltip: 'Сортування',
            icon: const Icon(Icons.sort),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        children: [
          AppSearchField(
            hintText: 'Пошук за номером або назвою',
            onChanged: controller.setSearchQuery,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < _filters.length; i++)
                FilterChip(
                  label: Text(_filters[i]),
                  selected: i == controller.selectedFilterIndex,
                  onSelected: (_) => controller.setFilterIndex(i),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final parcel in parcels)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ParcelCard(
                parcel: parcel,
                onTap: onOpenParcel == null ? null : () => onOpenParcel!(parcel),
              ),
            ),
          if (parcels.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxl),
              child: Center(
                child: Text(
                  controller.searchQuery.isNotEmpty
                      ? 'Нічого не знайдено за запитом «${controller.searchQuery}»'
                      : 'Посилок не знайдено',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
