import 'package:flutter/material.dart';

import '../../../../shared/widgets/khulasa_motion.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../domain/entities/study_note.dart';
import '../../domain/repositories/note_repository.dart';
import '../widgets/note_interactions_dialog.dart';
import '../widgets/publish_note_dialog.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';

class CourseNotesScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final String? courseCode;

  final AuthController authController;
  final NoteRepository noteRepository;
  final VoidCallback? onOpenQuizzes;

  const CourseNotesScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    this.courseCode,
    required this.authController,
    required this.noteRepository,
    this.onOpenQuizzes,
  });

  @override
  State<CourseNotesScreen> createState() => _CourseNotesScreenState();
}

class _CourseNotesScreenState extends State<CourseNotesScreen> {
  late Future<List<StudyNote>> _notesFuture;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();

    _notesFuture = widget.noteRepository.getNotes(widget.courseId);
  }

  void _refresh() {
    setState(() {
      _notesFuture = widget.noteRepository.getNotes(widget.courseId);
    });
  }

  Future<void> _publish() async {
    if (!widget.authController.hasSession) {
      context.go('/login');
      return;
    }

    final published = await showPublishNoteDialog(
      context: context,
      courseId: widget.courseId,
      noteRepository: widget.noteRepository,
    );

    if (!mounted) return;

    if (published == true) {
      _refresh();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم نشر الملخص بنجاح')));
    }
  }

  Future<void> _editNote(StudyNote note) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _EditNoteDialog(note: note, noteRepository: widget.noteRepository),
    );

    if (!mounted) return;

    if (updated == true) {
      _refresh();

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم تعديل الملخص بنجاح')));
    }
  }

  Future<void> _deleteNote(StudyNote note) async {
    if (_isDeleting) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('حذف الملخص'),
          content: const Text(
            'هل أنت متأكد من حذف هذا الملخص؟ '
            'لا يمكن التراجع عن العملية.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) return;

      final fileDeleted = await widget.noteRepository.deleteNote(note.id);

      if (!mounted) return;

      _refresh();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fileDeleted
                ? 'تم حذف الملخص بنجاح'
                : 'تم حذف الملخص، لكن تعذر تأكيد حذف الملف من التخزين',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تعذر إكمال عملية الحذف')));
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  Future<void> _showInteractions(StudyNote note) async {
    await showNoteInteractions(
      context: context,
      note: note,
      noteRepository: widget.noteRepository,
      onRatingChanged: () {
        if (mounted) {
          _refresh();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('المقرر'),

        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),

      floatingActionButton: ListenableBuilder(
        listenable: widget.authController,

        builder: (context, child) {
          final auth = widget.authController;

          return KhulasaMagnetic(
            enabled: !auth.isLoading,
            child: FloatingActionButton.extended(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),

              onPressed: auth.isLoading ? null : _publish,

              icon: Icon(auth.hasSession ? Icons.add : Icons.login),

              label: Text(auth.hasSession ? 'نشر ملخص' : 'سجّل الدخول للنشر'),
            ),
          );
        },
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),

            child: FutureBuilder<List<StudyNote>>(
              future: _notesFuture,

              builder: (context, snapshot) {
                final notes = snapshot.data ?? const <StudyNote>[];

                final totalRatings = notes.fold<num>(
                  0,
                  (total, note) => total + note.ratingCount,
                );

                final totalScore = notes.fold<num>(
                  0,
                  (total, note) =>
                      total + (note.averageRating * note.ratingCount),
                );

                final averageRating = totalRatings == 0
                    ? null
                    : totalScore / totalRatings;

                return CustomScrollView(
                  slivers: [
                    // Course information
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.pagePadding),

                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,

                          children: [
                            // Course code
                            if (widget.courseCode != null) ...[
                              Align(
                                alignment: AlignmentDirectional.centerStart,

                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),

                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.onSurface,

                                    borderRadius: BorderRadius.circular(
                                      AppRadius.courseCode,
                                    ),
                                  ),

                                  child: Text(
                                    widget.courseCode!,

                                    textDirection: TextDirection.ltr,

                                    style: AppTypography.mono.copyWith(
                                      color: theme.colorScheme.surface,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: AppSpacing.md),
                            ],

                            Text(
                              widget.courseName,

                              style: theme.textTheme.headlineLarge,
                            ),

                            const SizedBox(height: AppSpacing.sm),

                            Text(
                              'كلية الحاسبات',

                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),

                            const SizedBox(height: AppSpacing.lg),

                            // Course statistics
                            if (snapshot.connectionState !=
                                    ConnectionState.waiting &&
                                snapshot.hasData &&
                                !snapshot.hasError)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.lg),

                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          children: [
                                            Text(
                                              '${notes.length}',

                                              style: theme
                                                  .textTheme
                                                  .headlineMedium,
                                            ),

                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),

                                            const Text(
                                              'الملخصات',

                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),

                                      Container(
                                        width: 1,
                                        height: 40,

                                        color: theme.colorScheme.outline,
                                      ),

                                      Expanded(
                                        child: Column(
                                          children: [
                                            Text(
                                              averageRating?.toStringAsFixed(
                                                    1,
                                                  ) ??
                                                  '—',

                                              style: theme
                                                  .textTheme
                                                  .headlineMedium,
                                            ),

                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),

                                            const Text(
                                              'متوسط التقييم',

                                              textAlign: TextAlign.center,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: AppSpacing.lg),

if (widget.onOpenQuizzes != null) ...[
  KhulasaMagnetic(
    child: FilledButton(
      onPressed: widget.onOpenQuizzes,

      style: FilledButton.styleFrom(
        minimumSize: const Size(double.infinity, 84),

        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),

      child: Row(
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 30,
            color: Theme.of(context).colorScheme.secondary,
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'الكويزات التفاعلية',

                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'اختبر فهمك مع كويزات زملائك',

                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Theme.of(context)
                        .colorScheme
                        .onPrimary
                        .withAlpha(200),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          const Icon(
            Icons.arrow_forward_rounded,
            size: 22,
          ),
        ],
      ),
    ),
  ),

  const SizedBox(height: AppSpacing.lg),
],

                            Text(
                              'الملخصات الدراسية',
                              style: theme.textTheme.headlineMedium,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Loading state
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.pagePadding,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: KhulasaSkeleton(count: 3, cardHeight: 138),
                        ),
                      )
                    // Error state
                    else if (snapshot.hasError)
                      SliverFillRemaining(
                        hasScrollBody: false,

                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,

                            children: [
                              const Text('تعذر تحميل الملخصات'),

                              const SizedBox(height: AppSpacing.md),

                              OutlinedButton(
                                onPressed: _refresh,

                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    // Empty state
                    else if (notes.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,

                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),

                            child: Column(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                Icon(
                                  Icons.description_outlined,

                                  size: 56,

                                  color: theme.colorScheme.onSurfaceVariant,
                                ),

                                const SizedBox(height: AppSpacing.md),

                                const Text(
                                  'لا توجد ملخصات لهذا المقرر حتى الآن',

                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    // Notes list
                    else
                      SliverPadding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.pagePadding,
                          end: AppSpacing.pagePadding,
                          bottom: 100,
                        ),

                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final note = notes[index];

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),

                              child: KhulasaReveal(
                                child: Card(
                                  clipBehavior: Clip.antiAlias,

                                  child: InkWell(
                                    onTap: () {
                                      _showInteractions(note);
                                    },

                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.lg,
                                      ),

                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,

                                        children: [
                                          // Note information
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,

                                              children: [
                                                Row(
                                                  children: [
                                                    // File type
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal:
                                                                AppSpacing.sm,
                                                            vertical:
                                                                AppSpacing.xs,
                                                          ),

                                                      decoration: BoxDecoration(
                                                        color: theme
                                                            .colorScheme
                                                            .onSurface,

                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              AppRadius
                                                                  .courseCode,
                                                            ),
                                                      ),

                                                      child: Text(
                                                        note.fileType
                                                            .toUpperCase(),

                                                        style: AppTypography
                                                            .mono
                                                            .copyWith(
                                                              fontSize: 12,
                                                              color: theme
                                                                  .colorScheme
                                                                  .surface,
                                                            ),
                                                      ),
                                                    ),

                                                    const Spacer(),

                                                    // Owner actions
                                                    ListenableBuilder(
                                                      listenable:
                                                          widget.authController,

                                                      builder: (context, child) {
                                                        final isOwner =
                                                            widget
                                                                .authController
                                                                .hasSession &&
                                                            widget
                                                                    .noteRepository
                                                                    .currentUserId ==
                                                                note.authorId;

                                                        if (!isOwner) {
                                                          return const SizedBox.shrink();
                                                        }

                                                        return PopupMenuButton<
                                                          String
                                                        >(
                                                          enabled: !_isDeleting,

                                                          tooltip:
                                                              'خيارات الملخص',

                                                          onSelected: (value) {
                                                            if (value ==
                                                                'edit') {
                                                              _editNote(note);
                                                            } else if (value ==
                                                                'delete') {
                                                              _deleteNote(note);
                                                            }
                                                          },

                                                          itemBuilder:
                                                              (
                                                                context,
                                                              ) => const [
                                                                PopupMenuItem(
                                                                  value: 'edit',
                                                                  child: Text(
                                                                    'تعديل الملخص',
                                                                  ),
                                                                ),

                                                                PopupMenuItem(
                                                                  value:
                                                                      'delete',
                                                                  child: Text(
                                                                    'حذف الملخص',
                                                                  ),
                                                                ),
                                                              ],
                                                        );
                                                      },
                                                    ),
                                                  ],
                                                ),

                                                const SizedBox(
                                                  height: AppSpacing.sm,
                                                ),

                                                Text(
                                                  note.title,

                                                  style: theme
                                                      .textTheme
                                                      .titleMedium,

                                                  maxLines: 3,

                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),

                                                const SizedBox(
                                                  height: AppSpacing.xs,
                                                ),

                                                Text(
                                                  note.description,

                                                  style: theme
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),

                                                  maxLines: 2,

                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),

                                                const SizedBox(
                                                  height: AppSpacing.md,
                                                ),

                                                // Rating
                                                Wrap(
                                                  spacing: AppSpacing.xs,

                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,

                                                  children: [
                                                    const Icon(
                                                      Icons.star_rounded,

                                                      color: AppColors.accent,

                                                      size: 20,
                                                    ),

                                                    Text(
                                                      note.ratingCount == 0
                                                          ? 'لا توجد تقييمات'
                                                          : '${note.averageRating.toStringAsFixed(1)} '
                                                                '(${note.ratingCount})',

                                                      style: theme
                                                          .textTheme
                                                          .bodyMedium,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),

                                          const SizedBox(width: AppSpacing.md),

                                          // Document icon
                                          Container(
                                            width: 54,
                                            height: 70,

                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                color:
                                                    theme.colorScheme.outline,
                                              ),

                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.smallButton,
                                                  ),
                                            ),

                                            child: const Icon(
                                              Icons.description_outlined,

                                              color: AppColors.accent,

                                              size: 32,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }, childCount: notes.length),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _EditNoteDialog extends StatefulWidget {
  final StudyNote note;
  final NoteRepository noteRepository;

  const _EditNoteDialog({required this.note, required this.noteRepository});

  @override
  State<_EditNoteDialog> createState() => _EditNoteDialogState();
}

class _EditNoteDialogState extends State<_EditNoteDialog> {
  final _formKey = GlobalKey<FormState>();

  late String _title;
  late String _description;

  bool _isLoading = false;
  String? _error;

  Future<void> _save() async {
    if (_isLoading) return;

    final form = _formKey.currentState;

    if (form == null || !form.validate()) return;

    form.save();

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await widget.noteRepository.updateNote(
        noteId: widget.note.id,
        title: _title,
        description: _description,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر تعديل الملخص';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AlertDialog(
        title: const Text('تعديل الملخص'),

        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: widget.note.title,
                    enabled: !_isLoading,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الملخص',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال عنوان الملخص';
                      }

                      return null;
                    },
                    onSaved: (value) {
                      _title = value!.trim();
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  TextFormField(
                    initialValue: widget.note.description,
                    enabled: !_isLoading,
                    maxLength: 300,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'وصف الملخص'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال وصف الملخص';
                      }

                      return null;
                    },
                    onSaved: (value) {
                      _description = value!.trim();
                    },
                  ),

                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),

          FilledButton(
            onPressed: _isLoading ? null : _save,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('حفظ التعديلات'),
          ),
        ],
      ),
    );
  }
}
