import 'package:flutter/material.dart';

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

  Future<void> _run(Future<void> Function() action) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await action();

      if (!mounted) return;

      _refresh();
    } catch (error) {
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

  void _rate(int score) {
    _run(() async {
      await widget.noteRepository.rateNote(widget.note.id, score);

      if (!mounted) return;

      widget.onRatingChanged();
    });
  }

  void _toggleFavorite(bool isFavorite) {
    _run(() {
      return widget.noteRepository.setFavorite(widget.note.id, !isFavorite);
    });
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
              if (snapshot.connectionState == ConnectionState.waiting) {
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

              return ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Text(widget.note.description),

                  const SizedBox(height: AppSpacing.lg),

                  if (_isLoading) const LinearProgressIndicator(),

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
                    Text('قيّم الملخص', style: theme.textTheme.titleLarge),

                    Wrap(
                      children: List.generate(5, (index) {
                        final score = index + 1;

                        return IconButton(
                          tooltip: 'تقييم $score من 5',
                          onPressed: _isLoading ? null : () => _rate(score),
                          icon: Icon(
                            score <= (data.myRating ?? 0)
                                ? Icons.star
                                : Icons.star_border,
                            color: Colors.amber,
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
                      onPressed: _isLoading
                          ? null
                          : () => _toggleFavorite(data.isFavorite),
                      icon: Icon(
                        data.isFavorite
                            ? Icons.bookmark
                            : Icons.bookmark_border,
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

                  Text('التعليقات', style: theme.textTheme.titleLarge),

                  const SizedBox(height: AppSpacing.md),

                  if (userId != null) ...[
                    TextField(
                      controller: _commentController,
                      enabled: !_isLoading,
                      maxLength: 500,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'اكتب تعليقك...',
                      ),
                    ),

                    FilledButton(
                      onPressed: _isLoading ? null : _addComment,
                      child: const Text('نشر التعليق'),
                    ),

                    const SizedBox(height: AppSpacing.lg),
                  ],

                  if (data.comments.isEmpty)
                    const Center(child: Text('لا توجد تعليقات حتى الآن')),

                  ...data.comments.map((comment) {
                    final isOwner = userId == comment.userId;

                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person_outline),
                        ),
                        title: Text(isOwner ? 'أنت' : 'طالب'),
                        subtitle: Text(comment.content),
                        trailing: isOwner
                            ? IconButton(
                                tooltip: 'حذف التعليق',
                                onPressed: _isLoading
                                    ? null
                                    : () => _deleteComment(comment.id),
                                icon: const Icon(Icons.delete_outline),
                              )
                            : null,
                      ),
                    );
                  }),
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
