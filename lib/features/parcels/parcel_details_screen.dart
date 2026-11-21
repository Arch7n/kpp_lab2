import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/parcel.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import 'parcels_controller.dart';
import 'widgets/parcel_files_tab.dart';
import 'widgets/parcel_history_tab.dart';

/// Parcel card with two tabs: history and files, reactive CRUD support and Analytics logging
class ParcelDetailsScreen extends StatefulWidget {
  const ParcelDetailsScreen({super.key, required this.parcel});

  final Parcel parcel;

  @override
  State<ParcelDetailsScreen> createState() => _ParcelDetailsScreenState();
}

class _ParcelDetailsScreenState extends State<ParcelDetailsScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreen('parcel_details');
    AnalyticsService.instance.logParcelOpened(status: widget.parcel.status.name);
  }

  Future<void> _editParcel(BuildContext context, Parcel parcel) async {
    final titleCtrl = TextEditingController(text: parcel.title);
    final shopCtrl = TextEditingController(text: parcel.shop ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редагувати відправлення'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: titleCtrl,
              label: 'Назва посилки',
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: shopCtrl,
              label: 'Магазин',
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      final updated = parcel.copyWith(
        title: titleCtrl.text.trim().isNotEmpty ? titleCtrl.text.trim() : parcel.title,
        shop: shopCtrl.text.trim().isNotEmpty ? shopCtrl.text.trim() : null,
      );
      context.read<ParcelsController>().updateParcel(updated);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Дані посилки оновлено')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ParcelsController>();

    // Знаходимо актуальний екземпляр посилки в контролері
    final currentParcel = controller.activeParcels.firstWhere(
      (p) => p.trackingNumber == widget.parcel.trackingNumber,
      orElse: () => controller.archivedParcels.firstWhere(
        (p) => p.trackingNumber == widget.parcel.trackingNumber,
        orElse: () => widget.parcel,
      ),
    );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(currentParcel.title),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Опції',
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    _editParcel(context, currentParcel);
                    break;
                  case 'archive':
                    if (currentParcel.isArchived) {
                      controller.unarchiveParcel(currentParcel.trackingNumber);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Відновлено з архіву')),
                      );
                    } else {
                      controller.archiveParcel(currentParcel.trackingNumber);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Переміщено в архів')),
                      );
                    }
                    Navigator.of(context).pop();
                    break;
                  case 'delete':
                    controller.deleteParcel(currentParcel.trackingNumber);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Посилку «${currentParcel.title}» видалено'),
                        duration: const Duration(seconds: 5),
                        action: SnackBarAction(
                          label: 'Скасувати',
                          onPressed: controller.restoreDeletedParcel,
                        ),
                      ),
                    );
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Редагувати'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'archive',
                  child: Row(
                    children: [
                      Icon(
                        currentParcel.isArchived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(currentParcel.isArchived ? 'З архіву' : 'В архів'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      SizedBox(width: 12),
                      Text('Видалити', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.sm,
                ),
                child: _SummaryCard(parcel: currentParcel),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Історія'),
                  Tab(text: 'Файли (3)'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ParcelHistoryTab(parcel: currentParcel),
                    const ParcelFilesTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.parcel});

  final Parcel parcel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(status: parcel.status),
              const Spacer(),
              Text(parcel.trackingNumber, style: textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            parcel.branchTitle ?? MockData.branchTitle,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(parcel.branchAddress ?? MockData.branchAddress, style: muted),
          if (parcel.shop != null && parcel.shop!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(Icons.storefront, size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Text('Магазин: ${parcel.shop}', style: textTheme.bodySmall),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                parcel.storageNote ?? MockData.storageNote,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
