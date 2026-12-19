import 'package:flutter/material.dart';
import '../../../../shared/widgets/khulasa_motion.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../courses/domain/entities/course.dart';
import '../../../courses/domain/repositories/course_repository.dart';
import '../../../notes/domain/repositories/note_repository.dart';
import '../../../notes/presentation/widgets/publish_note_dialog.dart';

enum CourseListMode { browse, search, upload }

class HomeScreen extends StatefulWidget {
  final AuthController authController;
  final CourseRepository courseRepository;
  final CourseListMode mode;
  final NoteRepository? noteRepository;

  const HomeScreen({
    super.key,
    required this.authController,
    required this.courseRepository,
    this.mode = CourseListMode.browse,
    this.noteRepository,
  }) : assert(mode != CourseListMode.upload || noteRepository != null);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Course>> _coursesFuture;

  final _searchController = TextEditingController();

  String _searchQuery = '';
  bool _isOpeningPublishDialog = false;

  @override
  void initState() {
    super.initState();

    _coursesFuture = widget.courseRepository.getCourses();
  }

  @override
  void dispose() {
    _searchController.dispose();

    super.dispose();
  }

  void _retry() {
    setState(() {
      _coursesFuture = widget.courseRepository.getCourses();
    });
  }

  void _search(String value) {
    final query = value.trim().toLowerCase();

    if (query == _searchQuery) return;

    setState(() {
      _searchQuery = query;
    });
  }

  Future<void> _openCourse(Course course) async {
    FocusScope.of(context).unfocus();

    final location = Uri(
      path: '/courses/${course.id}',
      queryParameters: {
        'name': course.name,
        'code': course.code,
        if (widget.mode == CourseListMode.search) 'from': 'search',
      },
    ).toString();

    if (widget.mode != CourseListMode.upload) {
      context.push(location);
      return;
    }

    if (!widget.authController.hasSession) {
      context.go('/login');
      return;
    }

    if (_isOpeningPublishDialog) return;
    _isOpeningPublishDialog = true;

    try {
      final published = await showPublishNoteDialog(
        context: context,
        courseId: course.id,
        noteRepository: widget.noteRepository!,
      );

      if (!mounted || published != true) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نشر الملخص بنجاح')),
      );

      // Show the course after a successful upload.
      context.go(location);
    } finally {
      _isOpeningPublishDialog = false;
    }
  }

  String get _heading {
    switch (widget.mode) {
      case CourseListMode.browse:
        return 'المقررات الدراسية';
      case CourseListMode.search:
        return 'البحث عن المقررات';
      case CourseListMode.upload:
        return 'اختر المقرر لنشر ملخص';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),

            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final textScale = MediaQuery.textScalerOf(context).scale(1);

                final int columns;

                if (textScale > 1.3 || width < 350) {
                  columns = 1;
                } else if (width >= 900) {
                  columns = 4;
                } else if (width >= 650) {
                  columns = 3;
                } else {
                  columns = 2;
                }

                return FutureBuilder<List<Course>>(
                  future: _coursesFuture,

                  builder: (context, snapshot) {
                    final allCourses = snapshot.data ?? const <Course>[];

                    final courses = _searchQuery.isEmpty
                        ? allCourses
                        : allCourses.where((course) {
                            return course.name.toLowerCase().contains(
                                  _searchQuery,
                                ) ||
                                course.code.toLowerCase().contains(
                                  _searchQuery,
                                );
                          }).toList();

                    return CustomScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,

                      slivers: [
                        // Header and search
                        SliverPadding(
                          padding: const EdgeInsets.all(AppSpacing.pagePadding),

                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,

                              children: [
                                // Heading
                                Text(_heading, style: theme.textTheme.headlineMedium,
                                ),

                                const SizedBox(height: AppSpacing.sm),

                                Text(
                                  'جامعة أم القرى · كلية الحاسبات',

                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),

                                const SizedBox(height: AppSpacing.lg),

                                // Search field
                                TextField(
                                  controller: _searchController,
                                  autofocus: widget.mode == CourseListMode.search,

                                  textInputAction: TextInputAction.search,

                                  decoration: InputDecoration(
                                    hintText: 'ابحث باسم المقرر أو رمزه',

                                    prefixIcon: const Icon(Icons.search),

                                    suffixIcon: _searchQuery.isEmpty
                                        ? null
                                        : IconButton(
                                            onPressed: () {
                                              _searchController.clear();

                                              _search('');
                                            },

                                            icon: const Icon(Icons.close),

                                            tooltip: 'مسح البحث',
                                          ),
                                  ),

                                  onChanged: _search,
                                ),

                                const SizedBox(height: AppSpacing.lg),

                                if (snapshot.hasData)
                                  Text(
                                    'عدد المقررات: ${courses.length}',

                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // Loading
                        if (snapshot.connectionState == ConnectionState.waiting)
                          SliverPadding(
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
  sliver: SliverToBoxAdapter(child: KhulasaSkeleton(columns: columns, count: columns * 2, cardHeight: 86 + (56 * textScale))),
)
                        // Error
                        else if (snapshot.hasError)
                          SliverFillRemaining(
                            hasScrollBody: false,

                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),

                                child: Column(
                                  mainAxisSize: MainAxisSize.min,

                                  children: [
                                    const Text('تعذر تحميل المقررات.'),

                                    const SizedBox(height: AppSpacing.md),

                                    OutlinedButton(
                                      onPressed: _retry,

                                      child: const Text('إعادة المحاولة'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        // Empty results
                        else if (courses.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,

                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),

                                child: Text(
                                  allCourses.isEmpty
                                      ? 'لا توجد مقررات متاحة حاليًا.'
                                      : 'لا توجد نتائج مطابقة للبحث.',

                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        // Courses grid
                        else
                          SliverPadding(
                            padding: const EdgeInsetsDirectional.only(
                              start: AppSpacing.pagePadding,
                              end: AppSpacing.pagePadding,
                              bottom: AppSpacing.xxl,
                            ),

                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,

                                    mainAxisSpacing: AppSpacing.md,

                                    crossAxisSpacing: AppSpacing.md,

                                    mainAxisExtent: 86 + (56 * textScale),
                                  ),

                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final course = courses[index];

                                return KhulasaReveal(child: _CourseCard(
                                  course: course,

                                  onTap: () {
                                    _openCourse(course);
                                  },
                                ));
                              }, childCount: courses.length),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onTap;

  const _CourseCard({required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        borderRadius: BorderRadius.circular(AppRadius.card),

        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // Course code
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),

                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface,

                  borderRadius: BorderRadius.circular(AppRadius.courseCode),
                ),

                child: Text(
                  course.code,

                  maxLines: 1,

                  overflow: TextOverflow.ellipsis,

                  textDirection: TextDirection.ltr,

                  style: AppTypography.mono.copyWith(
                    color: theme.colorScheme.surface,
                    fontSize: 12,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Course name
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,

                  child: Tooltip(
                    message: course.name,

                    child: Text(
                      course.name,

                      style: theme.textTheme.titleMedium,

                      maxLines: 3,

                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),

              // Card accent and navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 26, height: 4, decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(2))),

                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Icon(
                      Icons.chevron_left,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
