import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/parcel.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import '../auth/data/auth_repository.dart';
import '../parcels/parcels_controller.dart';

/// Home screen: greeting, parcel summary and the latest status changes
///
/// Managed reactively via Provider (AuthRepository and ParcelsController)
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onSeeAll,
    this.onAddParcel,
    this.onOpenParcel,
  });

  final VoidCallback? onSeeAll;
  final VoidCallback? onAddParcel;
  final ValueChanged<Parcel>? onOpenParcel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final openParcel = onOpenParcel;

    final user = context.watch<AuthRepository>().currentUser;
    final userName = (user?.displayName?.isNotEmpty == true)
        ? user!.displayName!
        : (user?.email?.split('@').first ?? MockData.userGreetingName);
    final userInitial = user?.initial ?? MockData.userInitial;

    final parcelsCtrl = context.watch<ParcelsController>();
    final recentParcels = parcelsCtrl.activeParcels.take(3);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Головна'),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Сповіщення',
            icon: const Icon(Icons.notifications_none),
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              right: AppSpacing.screen,
            ),
            child: UserAvatar(
              initials: userInitial,
              photoUrl: user?.photoUrl,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: onAddParcel,
        tooltip: 'Додати посилку',
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          96,
        ),
        children: [
          Text('Привіт, $userName!', style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'У вас ${parcelsCtrl.activeCount} активних посилок',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SummaryGrid(
            inTransit: parcelsCtrl.inTransitCount,
            atBranch: parcelsCtrl.atBranchCount,
            attention: parcelsCtrl.attentionCount,
          ),
          const SizedBox(height: AppSpacing.sm),
          SectionHeader(
            title: 'Останні зміни',
            actionLabel: 'Усі',
            onAction: onSeeAll,
          ),
          for (final parcel in recentParcels)
            ParcelTile(
              parcel: parcel,
              onTap: openParcel == null ? null : () => openParcel(parcel),
            ),
          if (recentParcels.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(
                child: Text(
                  'Немає активних відправлень',
                  style: textTheme.bodySmall?.copyWith(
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

/// 2x2 grid of summary cards built from Row + Expanded
class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.inTransit,
    required this.atBranch,
    required this.attention,
  });

  final int inTransit;
  final int atBranch;
  final int attention;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.local_shipping_outlined,
                value: inTransit,
                label: 'У дорозі',
                tone: AppTone.blue,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: StatCard(
                icon: Icons.storefront_outlined,
                value: atBranch,
                label: 'У відділенні',
                tag: 'безкоштовно до 03.10',
                tone: AppTone.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            const Expanded(
              child: StatCard(
                icon: Icons.event_available_outlined,
                value: 1,
                label: 'Прибуде сьогодні',
                tone: AppTone.green,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: StatCard(
                icon: Icons.error_outline,
                value: attention,
                label: 'Потребують уваги',
                tone: AppTone.red,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
