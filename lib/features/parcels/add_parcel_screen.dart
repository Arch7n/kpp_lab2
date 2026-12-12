import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/carrier.dart';
import '../../core/models/parcel.dart';
import '../../core/models/parcel_status.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';
import 'parcels_controller.dart';

/// New parcel form managed by ParcelsController with real validation and auto carrier detection
class AddParcelScreen extends StatefulWidget {
  const AddParcelScreen({super.key});

  @override
  State<AddParcelScreen> createState() => _AddParcelScreenState();
}

class _AddParcelScreenState extends State<AddParcelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _trackingCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _shopCtrl = TextEditingController();

  Carrier _selectedCarrier = Carrier.novaPoshta;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreen('add_parcel');
    _trackingCtrl.addListener(_detectCarrier);
  }

  @override
  void dispose() {
    _trackingCtrl.removeListener(_detectCarrier);
    _trackingCtrl.dispose();
    _titleCtrl.dispose();
    _shopCtrl.dispose();
    super.dispose();
  }

  /// Автоматичне визначення перевізника за форматом трек-номера (FR-07)
  void _detectCarrier() {
    final text = _trackingCtrl.text.trim();
    Carrier detected = _selectedCarrier;

    if (text.startsWith('060') || text.length == 13) {
      detected = Carrier.ukrposhta;
    } else if (text.startsWith('MY') || text.startsWith('meest', 0)) {
      detected = Carrier.meest;
    } else if (text.startsWith('204') || text.length == 14) {
      detected = Carrier.novaPoshta;
    }

    if (detected != _selectedCarrier) {
      setState(() => _selectedCarrier = detected);
    }
  }

  void _save(BuildContext context) {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final newParcel = Parcel(
      title: _titleCtrl.text.trim().isNotEmpty
          ? _titleCtrl.text.trim()
          : 'Посилка ${_trackingCtrl.text.trim()}',
      trackingNumber: _trackingCtrl.text.trim(),
      carrier: _selectedCarrier,
      status: ParcelStatus.inTransit,
      updatedAt: 'Сьогодні, щойно',
      shop: _shopCtrl.text.trim().isNotEmpty ? _shopCtrl.text.trim() : null,
      branchTitle: 'Прямує до відділення',
      branchAddress: 'Місто призначення',
      storageNote: 'Очікується найближчим часом',
    );

    context.read<ParcelsController>().addParcel(newParcel);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Посилку «${newParcel.title}» додано'),
        duration: const Duration(seconds: 3),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Нова посилка')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        controller: _trackingCtrl,
                        label: 'Трек-номер',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть номер накладної (трек-номер)';
                          }
                          if (value.trim().length < 6) {
                            return 'Трек-номер занадто короткий';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Перевізника визначено автоматично (натисніть щоб змінити):',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetectedCarrier(
                        carrier: _selectedCarrier,
                        onTap: () {
                          // Дозволяє змінити перевізника вручну
                          showModalBottomSheet<void>(
                            context: context,
                            showDragHandle: true,
                            builder: (ctx) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final c in Carrier.values)
                                    ListTile(
                                      leading: CarrierAvatar(carrier: c, size: 28),
                                      title: Text(c.title),
                                      trailing: c == _selectedCarrier
                                          ? const Icon(Icons.check, color: Colors.green)
                                          : null,
                                      onTap: () {
                                        setState(() => _selectedCarrier = c);
                                        Navigator.of(ctx).pop();
                                      },
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        controller: _titleCtrl,
                        label: 'Назва посилки',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Введіть назву для зручного відстеження';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        controller: _shopCtrl,
                        label: "Магазин (необов'язково)",
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(context),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const InfoBanner(
                        text: 'Статус оновлюватиметься автоматично кожні '
                            '2 години. Про зміни ви отримаєте сповіщення.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: PrimaryButton(
                label: 'Зберегти',
                onPressed: () => _save(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetectedCarrier extends StatelessWidget {
  const _DetectedCarrier({required this.carrier, this.onTap});

  final Carrier carrier;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CarrierAvatar(carrier: carrier, size: 24),
            const SizedBox(width: AppSpacing.sm),
            Text(
              carrier.title,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
            ),
            const SizedBox(width: AppSpacing.xl),
            Icon(Icons.check, size: 18, color: scheme.onSecondaryContainer),
          ],
        ),
      ),
    );
  }
}
