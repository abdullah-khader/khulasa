import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/validators/quiz_url_validator.dart';
import '../widgets/publish_quiz_dialog.dart';
import '../widgets/quiz_link_dialog.dart';
import '../../../../shared/widgets/khulasa_motion.dart';

class CourseQuizzesScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final AuthController authController;
  final QuizRepository quizRepository;

  const CourseQuizzesScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.authController,
    required this.quizRepository,
  });

  @override
  State<CourseQuizzesScreen> createState() => _CourseQuizzesScreenState();
}

class _CourseQuizzesScreenState extends State<CourseQuizzesScreen> {
  final List<Quiz> _quizzes = [];

  int _offset = 0;

  bool _loading = false;
  bool _busy = false;
  bool _hasMore = true;

  String? _error;

  @override
  void initState() {
    super.initState();

    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final rows = await widget.quizRepository.getQuizzes(
        widget.courseId,
        offset: reset ? 0 : _offset,
      );

      if (!mounted) return;

      setState(() {
        if (reset) {
          _quizzes.clear();
          _offset = 0;
        }

        final existingIds = _quizzes.map((quiz) => quiz.id).toSet();

        _quizzes.addAll(rows.where((quiz) => existingIds.add(quiz.id)));

        _offset += rows.length;

        _hasMore = rows.length == QuizRepository.pageSize;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر جلب الكويزات.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _notify(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _publish() async {
    if (_busy || _loading) return;

    if (!widget.authController.hasSession) {
      context.go('/login');
      return;
    }

    setState(() => _busy = true);

    try {
      final published = await showPublishQuizDialog(
        context: context,
        courseId: widget.courseId,
        quizRepository: widget.quizRepository,
      );

      if (!mounted || published != true) return;

      _notify('تم نشر الكويز بنجاح');

      await _load(reset: true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _open(Quiz quiz) async {
    if (_busy || _loading) return;

    setState(() => _busy = true);

    try {
      final current = await widget.quizRepository.getQuiz(quiz.id);

      if (!mounted) return;

      if (current == null) {
        _notify('هذا الكويز لم يعد متاحًا');
        await _load(reset: true);
        return;
      }

      if (current.courseId != widget.courseId ||
          current.url != quiz.url ||
          !QuizUrlValidator.isValid(current.url)) {
        _notify('تم منع فتح الكويز لأسباب أمنية');
        await _load(reset: true);
        return;
      }

      final opened = await showQuizLinkDialog(
        context: context,
        url: current.url,
        title: current.title,
        userId: widget.quizRepository.currentUserId,
      );

      if (opened == false) {
        _notify('تعذر فتح الكويز');
      }
    } catch (_) {
      _notify('تعذر التحقق من الكويز. حاول مرة أخرى');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete(Quiz quiz) async {
    if (_busy || _loading) return;

    setState(() => _busy = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('حذف الكويز'),
          content: const Text('هل أنت متأكد من حذف هذا الكويز من خلاصة؟'),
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

      await widget.quizRepository.deleteQuiz(quiz.id);

      if (!mounted) return;

      _notify('تم حذف الكويز بنجاح');
      await _load(reset: true);
    } on QuizException catch (error) {
      _notify(error.message);
    } catch (_) {
      _notify('تعذر حذف الكويز');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,

      builder: (context, _) {
        final disabled = _busy || _loading;

        final userId = widget.quizRepository.currentUserId;

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.courseName),

            actions: [
              IconButton(
                tooltip: 'تحديث',
                onPressed: disabled ? null : () => _load(reset: true),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          floatingActionButton: FloatingActionButton.extended(
            onPressed: disabled ? null : _publish,
            icon: const Icon(Icons.add),
            label: const Text('نشر كويز'),
          ),

          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),

                  itemCount: _quizzes.length + 2,

                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          'الكويزات التفاعلية',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      );
                    }

                    if (index == _quizzes.length + 1) {
                      if (_loading) {
                        return KhulasaSkeleton(
                          count: _quizzes.isEmpty ? 3 : 1,
                          cardHeight: 148,
                        );
                      }

                      if (_error != null) {
                        return Column(
                          children: [
                            Text(_error!),
                            TextButton(
                              onPressed: () => _load(reset: true),
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        );
                      }

                      if (_quizzes.isEmpty) {
                        return const KhulasaReveal(
                          child: Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),

                              child: Column(
                                children: [
                                  Icon(Icons.quiz_outlined, size: 32),

                                  SizedBox(height: 12),

                                  Text(
                                    'لا توجد كويزات لهذا المقرر حتى الآن',
                                    textAlign: TextAlign.center,
                                  ),

                                  SizedBox(height: 4),

                                  Text(
                                    'شارك زملاءك بأول كويز',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      if (_hasMore) {
                        return TextButton(
                          onPressed: disabled ? null : () => _load(),
                          child: const Text('عرض المزيد'),
                        );
                      }

                      return const SizedBox.shrink();
                    }

                    final quiz = _quizzes[index - 1];

                    final card = Card(
                      margin: const EdgeInsets.only(bottom: 12),

                      child: Padding(
                        padding: const EdgeInsets.all(16),

                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quiz.title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),

                            if (quiz.description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(quiz.description),
                            ],

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                KhulasaMagnetic(
                                  enabled: !disabled,

                                  child: FilledButton.icon(
                                    onPressed: disabled
                                        ? null
                                        : () => _open(quiz),

                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 18,
                                    ),

                                    label: const Text('ابدأ الكويز'),
                                  ),
                                ),
                                const Spacer(),

                                if (quiz.authorId == userId)
                                  IconButton(
                                    tooltip: 'حذف الكويز',
                                    onPressed: disabled
                                        ? null
                                        : () => _delete(quiz),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                    return KhulasaReveal(key: ValueKey(quiz.id), child: card);
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
