import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/models/parcel.dart';
import '../../../core/models/parcel_attachment.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../parcels_controller.dart';

/// Tab for displaying and managing parcel attachments (photos, invoices, receipts)
/// stored in Firebase Cloud Storage according to Lab 2 Fig. 2.10 and Lab 6 Task 8.
class ParcelFilesTab extends StatefulWidget {
  const ParcelFilesTab({super.key, required this.parcel});

  final Parcel parcel;

  @override
  State<ParcelFilesTab> createState() => _ParcelFilesTabState();
}

class _ParcelFilesTabState extends State<ParcelFilesTab> {
  bool _isUploading = false;
  String? _uploadingFileName;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (xFile == null) return;

    await _uploadSelectedFile(File(xFile.path), xFile.name);
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'doc', 'docx'],
    );
    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);
    final name = result.files.single.name;
    await _uploadSelectedFile(file, name);
  }

  Future<void> _uploadSelectedFile(File file, String fileName) async {
    setState(() {
      _isUploading = true;
      _uploadingFileName = fileName;
    });

    try {
      final ctrl = context.read<ParcelsController>();
      await ctrl.uploadAttachment(
        parcel: widget.parcel,
        file: file,
        fileName: fileName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Файл «$fileName» успішно завантажено')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Помилка завантаження файлу: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadingFileName = null;
        });
      }
    }
  }

  void _showAddFileDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Додати файл до посилки',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Зробити фото з камери'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Вибрати зображення з галереї'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.attach_file_outlined),
                title: const Text('Вибрати документ (PDF, накладна, чек)'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickDocument();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _previewAttachment(ParcelAttachment attachment) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      attachment.fileName,
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            if (attachment.isImage && attachment.fileUrl.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: Image.network(
                  attachment.fileUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Icon(Icons.broken_image, size: 48),
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      attachment.isPdf ? Icons.picture_as_pdf : Icons.insert_drive_file,
                      size: 64,
                      color: attachment.isPdf ? Colors.red : Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      attachment.fileName,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Розмір: ${attachment.formattedSize}',
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final ctrl = context.read<ParcelsController>();
                  await ctrl.deleteAttachment(
                    parcel: widget.parcel,
                    attachment: attachment,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text('Видалити файл', style: TextStyle(color: Colors.red)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final attachments = widget.parcel.attachments;

    final imageAttachments = attachments.where((a) => a.isImage).toList();
    final docAttachments = attachments.where((a) => !a.isImage).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.xxl,
      ),
      children: [
        // Gallery row for photo attachments
        if (imageAttachments.isNotEmpty) ...[
          Text('Фотографії', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 110,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: imageAttachments.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (ctx, idx) {
                final att = imageAttachments[idx];
                return GestureDetector(
                  onTap: () => _previewAttachment(att),
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: att.fileUrl.isNotEmpty
                              ? Image.network(
                                  att.fileUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, err, st) => const Center(
                                    child: Icon(Icons.photo, color: Colors.grey),
                                  ),
                                )
                              : const Center(
                                  child: Icon(Icons.photo, color: Colors.grey),
                                ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          color: scheme.surface,
                          child: Text(
                            att.fileName,
                            style: textTheme.bodySmall?.copyWith(fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Document attachments
        if (docAttachments.isNotEmpty) ...[
          Text('Документи та чеки', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          for (final att in docAttachments)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.xs),
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                onTap: () => _previewAttachment(att),
                leading: Icon(
                  att.isPdf ? Icons.picture_as_pdf : Icons.description,
                  color: att.isPdf ? Colors.red : AppColors.brand,
                  size: 32,
                ),
                title: Text(att.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${att.isPdf ? 'PDF, ' : ''}${att.formattedSize}',
                  style: textTheme.bodySmall,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () => _previewAttachment(att),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Uploading indicator card
        if (_isUploading)
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            color: scheme.primaryContainer.withValues(alpha: 0.3),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _uploadingFileName ?? 'Завантаження файлу...',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 4),
                  Text(
                    'Завантаження у Firebase Cloud Storage...',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Empty state
        if (attachments.isEmpty && !_isUploading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.folder_open_outlined,
                    size: 48,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Немає прикріплених файлів',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Додайте фото товару, чек або квитанцію',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: AppSpacing.md),
        FilledButton.tonalIcon(
          onPressed: _isUploading ? null : () => _showAddFileDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('Додати файл'),
        ),
      ],
    );
  }
}
