import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../../../../shared/widgets/khulasa_motion.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/repositories/note_repository.dart';

import 'dart:async';

import 'package:http/http.dart' as http;

import '../../data/services/r2_storage_service.dart';

Future<bool?> showPublishNoteDialog({
  required BuildContext context,
  required String courseId,
  required NoteRepository noteRepository,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) =>
        _PublishNoteDialog(courseId: courseId, noteRepository: noteRepository),
  );
}

class _PublishNoteDialog extends StatefulWidget {
  final String courseId;
  final NoteRepository noteRepository;

  const _PublishNoteDialog({
    required this.courseId,
    required this.noteRepository,
  });

  @override
  State<_PublishNoteDialog> createState() => _PublishNoteDialogState();
}

class _PublishNoteDialogState extends State<_PublishNoteDialog> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  XFile? _file;
  String? _fileType;
  String? _error;

  bool _isLoading = false;
  Completer<void>? _cancelUpload;

  static const _maxFileSize = 20 * 1024 * 1024;

  static const _allowedExtensions = [
    'pdf',
    'doc',
    'docx',
    'jpg',
    'jpeg',
    'png',
  ];

  @override
  void dispose() {
    final cancel = _cancelUpload;

    if (cancel != null && !cancel.isCompleted) {
      cancel.complete();
    }

    _titleController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Study notes',
            extensions: _allowedExtensions,
            uniformTypeIdentifiers: [
              'com.adobe.pdf',
              'com.microsoft.word.doc',
              'org.openxmlformats.wordprocessingml.document',
              'public.jpeg',
              'public.png',
            ],
          ),
        ],
      );

      if (file == null || !mounted) return;

      final extension = file.name.split('.').last.toLowerCase();

      final size = await file.length();

      if (!mounted) return;

      if (!_allowedExtensions.contains(extension)) {
        setState(() {
          _error = 'صيغة الملف غير مدعومة';
        });
        return;
      }

      if (size <= 0 || size > _maxFileSize) {
        setState(() {
          _error = 'يجب ألا يكون الملف فارغًا أو أكبر من 20 MB';
        });
        return;
      }

      setState(() {
        _file = file;
        _fileType = extension;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر اختيار الملف';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _cancelCurrentUpload() {
    final cancel = _cancelUpload;

    if (cancel == null || cancel.isCompleted) return;

    setState(() {
      cancel.complete();
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    if (_formKey.currentState?.validate() != true) return;

    final file = _file;
    final fileType = _fileType;

    if (file == null || fileType == null) {
      setState(() {
        _error = 'يرجى اختيار ملف الملخص';
      });

      return;
    }

    FocusScope.of(context).unfocus();

    final cancel = Completer<void>();

    setState(() {
      _isLoading = true;
      _error = null;
      _cancelUpload = cancel;
    });

    try {
      final fileSize = await file.length();

      if (!mounted) return;

      if (cancel.isCompleted) {
        throw const StorageUploadException('تم إلغاء رفع الملف.');
      }

      await widget.noteRepository.publishNote(
        courseId: widget.courseId,
        title: _titleController.text,
        description: _descriptionController.text,
        fileType: fileType,
        fileStream: file.openRead(),
        fileSize: fileSize,
        cancelUpload: cancel,
        onUploadFinished: () {
          if (!mounted) return;

          setState(() {
            _cancelUpload = null;
          });
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on http.RequestAbortedException {
      if (!mounted) return;

      setState(() {
        _error = 'تم إلغاء رفع الملف.';
      });
    } on StorageUploadException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.message;
      });
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _error = 'استغرق رفع الملف وقتًا طويلًا، حاول مرة أخرى.';
      });
    } on http.ClientException {
      if (!mounted) return;

      setState(() {
        _error = cancel.isCompleted
            ? 'تم إلغاء رفع الملف.'
            : 'تعذر الاتصال بالخادم، تحقق من اتصالك بالإنترنت.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر نشر الملخص، يرجى المحاولة مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _cancelUpload = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_isLoading,

      child: AlertDialog(
        title: Text('نشر ملخص', style: theme.textTheme.headlineMedium),

        content: SizedBox(
          width: 440,

          child: SingleChildScrollView(
            child: Form(
              key: _formKey,

              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  // File selection
                  Material(
                    color: theme.colorScheme.surface,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),

                      side: BorderSide(color: theme.colorScheme.outline),
                    ),

                    clipBehavior: Clip.antiAlias,

                    child: InkWell(
                      onTap: _isLoading ? null : _pickFile,

                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),

                        child: Column(
                          children: [
                            Icon(
                              _file == null
                                  ? Icons.cloud_upload_outlined
                                  : Icons.description_outlined,

                              size: 44,

                              color: AppColors.accent,
                            ),

                            const SizedBox(height: AppSpacing.md),

                            Text(
                              _file == null ? 'اختيار ملف الملخص' : _file!.name,

                              style: theme.textTheme.titleMedium,

                              textAlign: TextAlign.center,

                              maxLines: 2,

                              overflow: TextOverflow.ellipsis,
                            ),

                            const SizedBox(height: AppSpacing.sm),

                            Text(
                              _file == null
                                  ? 'PDF, Word, JPG, PNG'
                                  : 'اضغط لتغيير الملف',

                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),

                              textAlign: TextAlign.center,
                            ),

                            const SizedBox(height: AppSpacing.xs),

                            Text(
                              'الحد الأقصى 20 MB',

                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Title label
                  Text('عنوان الملخص', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  // Title field
                  TextFormField(
                    controller: _titleController,

                    enabled: !_isLoading,

                    maxLength: 100,

                    textInputAction: TextInputAction.next,

                    decoration: const InputDecoration(
                      hintText: 'أدخل عنوان الملخص',
                    ),

                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال عنوان الملخص';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Description label
                  Text('وصف الملخص', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  // Description field
                  TextFormField(
                    controller: _descriptionController,

                    enabled: !_isLoading,

                    maxLength: 300,

                    maxLines: 3,

                    decoration: const InputDecoration(
                      hintText: 'أضف وصفًا لمحتوى الملخص',
                    ),

                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال وصف الملخص';
                      }

                      return null;
                    },
                  ),

                  // Error message
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),

                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),

                      decoration: BoxDecoration(
                        border: Border.all(color: theme.colorScheme.error),

                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),

                      child: Text(
                        _error!,

                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: !_isLoading
                ? () => Navigator.pop(context)
                : _cancelUpload != null && !_cancelUpload!.isCompleted
                ? _cancelCurrentUpload
                : null,

            child: Text(
              _cancelUpload?.isCompleted == true
                  ? 'جارٍ الإلغاء...'
                  : _cancelUpload != null
                  ? 'إلغاء الرفع'
                  : 'إلغاء',
            ),
          ),

          KhulasaMagnetic(
            enabled: !_isLoading,
            child: FilledButton(
              onPressed: _isLoading ? null : _submit,

              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,

                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('نشر الملخص'),
            ),
          ),
        ],
      ),
    );
  }
}
