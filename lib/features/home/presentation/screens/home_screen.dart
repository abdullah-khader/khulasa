import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/khulasa_logo.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../courses/domain/entities/course.dart';
import '../../../courses/domain/repositories/course_repository.dart';

class HomeScreen extends StatefulWidget {
  final AuthController authController;
  final CourseRepository courseRepository;

  const HomeScreen({
    super.key,
    required this.authController,
    required this.courseRepository,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Course>> _coursesFuture;

  @override
  void initState() {
    super.initState();

    _coursesFuture = widget.courseRepository.getCourses();
  }

  void _retry() {
    setState(() {
      _coursesFuture = widget.courseRepository.getCourses();
    });
  }

  Future<void> _signOut() async {
    final result = await widget.authController.signOut();

    if (!mounted) return;

    if (!result) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.authController.hasSession
                ? 'تعذر تسجيل الخروج، يرجى المحاولة مرة أخرى.'
                : 'تم إنهاء الجلسة محليًا، لكن تعذر إكمال الطلب.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      const KhulasaLogo(),

                      ListenableBuilder(
                        listenable: widget.authController,
                        builder: (context, child) {
                          final auth = widget.authController;

                          if (auth.hasSession) {
                            return OutlinedButton(
                              onPressed: auth.isLoading ? null : _signOut,
                              child: auth.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('تسجيل الخروج'),
                            );
                          }

                          return FilledButton(
                            onPressed: auth.isLoading
                                ? null
                                : () => context.push('/login'),
                            child: const Text('تسجيل الدخول'),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.xxl),

                  // Title
                  Text(
                    'المقررات الدراسية',
                    style: theme.textTheme.headlineMedium,
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  Text(
                    'تصفح المقررات والملخصات الدراسية.',
                    style: theme.textTheme.bodyMedium,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Courses
                  Expanded(
                    child: FutureBuilder<List<Course>>(
                      future: _coursesFuture,
                      builder: (context, snapshot) {
                        // Loading state
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        // Error state
                        if (snapshot.hasError) {
                          return Center(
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
                          );
                        }

                        final courses = snapshot.data ?? const <Course>[];

                        // Empty state
                        if (courses.isEmpty) {
                          return const Center(
                            child: Text('لا توجد مقررات متاحة حاليًا.'),
                          );
                        }

                        // Courses list
                        return ListView.separated(
                          itemCount: courses.length,

                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.sm),

                          itemBuilder: (context, index) {
                            final course = courses[index];

                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.menu_book_outlined),
                                title: Text(course.name),
                                subtitle: Text(course.code),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () {
                                  context.push(
                                    Uri(
                                      path: '/courses/${course.id}',
                                      queryParameters: {'name': course.name},
                                    ).toString(),
                                  );
                                },
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
