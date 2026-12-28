import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/note_interactions.dart';
import '../../domain/entities/study_note.dart';
import '../../domain/repositories/note_repository.dart';

class NoteInteractionsDialog extends StatefulWidget {
  final StudyNote note;
  final NoteRepository noteRepository;
  final VoidCallback onRatingChanged;

  const NoteInteractionsDialog({
    super.key,
    required this.note,
    required this.noteRepository,
    required this.onRatingChanged,
  });

  @override
  State<NoteInteractionsDialog> createState() => _NoteInteractionsDialogState();
}

class _NoteInteractionsDialogState extends State<NoteInteractionsDialog> {
  final _commentController = TextEditingController();

  late Future<NoteInteractions> _interactionsFuture;

  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    _interactionsFuture = widget.noteRepository.getInteractions(widget.note.id);
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _error = null;

      _interactionsFuture = widget.noteRepository.getInteractions(
        widget.note.id,
      );
    });
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool refresh = true,
  }) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await action();

      if (!mounted) return;

      if (refresh) {
        _refresh();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر إكمال العملية، يرجى المحاولة مرة أخرى';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _rate(int score, NoteInteractions data) {
    if (data.myRating == score) return;

    _run(() async {
      await widget.noteRepository.rateNote(widget.note.id, score);

      if (!mounted) return;

      setState(() {
        _interactionsFuture = Future.value(
          NoteInteractions(
            myRating: score,
            isFavorite: data.isFavorite,
            comments: data.comments,
          ),
        );
      });

      widget.onRatingChanged();
    }, refresh: false);
  }

  void _toggleFavorite(NoteInteractions data) {
    _run(() async {
      final newValue = !data.isFavorite;

      await widget.noteRepository.setFavorite(widget.note.id, newValue);

      if (!mounted) return;

      setState(() {
        _interactionsFuture = Future.value(
          NoteInteractions(
            myRating: data.myRating,
            isFavorite: newValue,
            comments: data.comments,
          ),
        );
      });
    }, refresh: false);
  }

  void _addComment() {
    final content = _commentController.text.trim();

    if (content.isEmpty) return;

    FocusScope.of(context).unfocus();

    _run(() async {
      await widget.noteRepository.addComment(widget.note.id, content);

      if (mounted) {
        _commentController.clear();
      }
    });
  }

  void _deleteComment(String commentId) {
    _run(() {
      return widget.noteRepository.deleteComment(commentId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userId = widget.noteRepository.currentUserId;

    return PopScope(
      canPop: !_isLoading,

      child: AlertDialog(
        title: Text(
          widget.note.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),

        content: SizedBox(
          width: 480,
          height: 420,

          child: FutureBuilder<NoteInteractions>(
            future: _interactionsFuture,

            builder: (context, snapshot) {
              final isRefreshing =
                  snapshot.connectionState == ConnectionState.waiting;

              if (isRefreshing && !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      const Text('تعذر تحميل التفاعلات'),

                      const SizedBox(height: AppSpacing.md),

                      OutlinedButton(
                        onPressed: _refresh,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                );
              }

              final data = snapshot.data!;

              final isBusy = _isLoading || isRefreshing;

              return CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,

                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        if (widget.note.description.isNotEmpty) ...[
                          Text(
                            widget.note.description,
                            style: theme.textTheme.bodyMedium,
                          ),

                          const SizedBox(height: AppSpacing.md),
                        ],

                        Row(
                          children: [
                            const Icon(Icons.description_outlined, size: 18),

                            const SizedBox(width: AppSpacing.sm),

                            Text(
                              widget.note.fileType.toUpperCase(),
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        if (isBusy) const LinearProgressIndicator(),

                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),

                            child: Text(
                              _error!,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),

                        if (userId != null) ...[
                          Text(
                            'قيّم الملخص',
                            style: theme.textTheme.titleLarge,
                          ),

                          Wrap(
                            children: List.generate(5, (index) {
                              final score = index + 1;

                              final isSelected = score <= (data.myRating ?? 0);

                              return IconButton(
                                tooltip: 'تقييم $score من 5',

                                onPressed: isBusy
                                    ? null
                                    : () => _rate(score, data),

                                icon: Icon(
                                  isSelected ? Icons.star : Icons.star_border,

                                  color: isSelected
                                      ? AppColors.accent
                                      : theme.colorScheme.onSurfaceVariant,

                                  size: 30,
                                ),
                              );
                            }),
                          ),

                          Text(
                            data.myRating == null
                                ? 'لم تقيّم الملخص بعد'
                                : 'تقييمك: ${data.myRating} من 5',
                          ),

                          const SizedBox(height: AppSpacing.md),

                          OutlinedButton.icon(
                            onPressed: isBusy
                                ? null
                                : () => _toggleFavorite(data),

                            icon: Icon(
                              data.isFavorite
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,

                              color: data.isFavorite ? AppColors.accent : null,
                            ),

                            label: Text(
                              data.isFavorite
                                  ? 'إزالة من المفضلة'
                                  : 'إضافة إلى المفضلة',
                            ),
                          ),
                        ] else
                          const Text(
                            'سجّل الدخول للتقييم والتعليق '
                            'وحفظ الملخص في المفضلة.',
                          ),

                        const SizedBox(height: AppSpacing.lg),

                        const Divider(),

                        const SizedBox(height: AppSpacing.md),

                        Text('التعليقات', style: theme.textTheme.titleLarge),

                        const SizedBox(height: AppSpacing.md),

                        if (userId != null) ...[
                          TextField(
                            controller: _commentController,
                            enabled: !isBusy,
                            maxLength: 500,
                            maxLines: 2,

                            decoration: const InputDecoration(
                              hintText: 'اكتب تعليقك...',
                            ),
                          ),

                          FilledButton(
                            onPressed: isBusy ? null : _addComment,
                            child: const Text('نشر التعليق'),
                          ),

                          const SizedBox(height: AppSpacing.lg),
                        ],

                        if (data.comments.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: AppSpacing.lg,
                            ),

                            child: Center(
                              child: Text('لا توجد تعليقات حتى الآن'),
                            ),
                          ),
                      ],
                    ),
                  ),

                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final comment = data.comments[index];

                      final isOwner = userId == comment.userId;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),

                        child: Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),

                            title: Text(isOwner ? 'أنت' : 'طالب'),

                            subtitle: Text(comment.content),

                            trailing: isOwner
                                ? IconButton(
                                    tooltip: 'حذف التعليق',

                                    onPressed: isBusy
                                        ? null
                                        : () => _deleteComment(comment.id),

                                    icon: const Icon(Icons.delete_outline),
                                  )
                                : null,
                          ),
                        ),
                      );
                    }, childCount: data.comments.length),
                  ),
                ],
              );
            },
          ),
        ),

        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),

            child: const Text('إغلاق'),
          ),

          FilledButton.icon(
            onPressed: _isLoading ? null : () => Navigator.pop(context, true),

            icon: const Icon(Icons.description_outlined),

            label: const Text('فتح أو تحميل الملف'),
          ),
        ],
      ),
    );
  }
}

// Shared note interactions and file dialog.
Future<void> showNoteInteractions({
  required BuildContext context,
  required StudyNote note,
  required NoteRepository noteRepository,
  required VoidCallback onRatingChanged,
}) async {
  final openFile = await showDialog<bool>(
    context: context,
    barrierDismissible: false,

    builder: (context) => NoteInteractionsDialog(
      note: note,
      noteRepository: noteRepository,
      onRatingChanged: onRatingChanged,
    ),
  );

  if (!context.mounted || openFile != true) return;

  final urlFuture = noteRepository.getFileUrl(note.filePath);

  await showDialog<void>(
    context: context,

    builder: (dialogContext) {
      return FutureBuilder<String>(
        future: urlFuture,

        builder: (dialogContext, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AlertDialog(
              content: SizedBox(
                height: 80,

                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return AlertDialog(
              title: const Text('تعذر تحميل الملف'),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إغلاق'),
                ),
              ],
            );
          }

          final openUri = Uri.parse(snapshot.data!);

          final isR2File = note.filePath.split('/').last.startsWith('r2-');

          final downloadUri = openUri.replace(
            queryParameters: {
              ...openUri.queryParameters,
              'download': isR2File ? 'true' : 'summary.${note.fileType}',
            },
          );

          return AlertDialog(
            title: Text(note.title),

            content: Text(note.description),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('إغلاق'),
              ),

              OutlinedButton.icon(
                onPressed: () => _launchNoteFile(context, openUri),

                icon: const Icon(Icons.open_in_new),

                label: const Text('فتح'),
              ),

              FilledButton.icon(
                onPressed: () => _launchNoteFile(context, downloadUri),

                icon: const Icon(Icons.download_outlined),

                label: const Text('تحميل'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> _launchNoteFile(BuildContext context, Uri uri) async {
  try {
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );

    if (!opened) {
      throw StateError('Unable to open file');
    }
  } catch (_) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تعذر فتح الملف')));
  }
}
