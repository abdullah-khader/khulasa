import 'package:flutter/material.dart';

import '../../domain/repositories/quiz_repository.dart';
import '../../domain/validators/quiz_url_validator.dart';

Future<bool?> showPublishQuizDialog({
  required BuildContext context,
  required String courseId,
  required QuizRepository quizRepository,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) =>
        _PublishQuizDialog(courseId: courseId, quizRepository: quizRepository),
  );
}

class _PublishQuizDialog extends StatefulWidget {
  final String courseId;
  final QuizRepository quizRepository;

  const _PublishQuizDialog({
    required this.courseId,
    required this.quizRepository,
  });

  @override
  State<_PublishQuizDialog> createState() => _PublishQuizDialogState();
}

class _PublishQuizDialogState extends State<_PublishQuizDialog> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _urlController = TextEditingController();

  bool _publishing = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _urlController.dispose();

    super.dispose();
  }

  Future<void> _publish() async {
    if (_publishing || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _publishing = true;
      _error = null;
    });

    try {
      await widget.quizRepository.publishQuiz(
        courseId: widget.courseId,
        title: _titleController.text,
        description: _descriptionController.text,
        url: _urlController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } on QuizException catch (error) {
      if (!mounted) return;

      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'تعذر الاتصال بالخادم. حاول مرة أخرى.';
      });
    } finally {
      if (mounted) {
        setState(() => _publishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_publishing,
      child: AlertDialog(
        title: const Text('نشر كويز'),

        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _titleController,
                    enabled: !_publishing,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الكويز',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'أدخل عنوان الكويز';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_publishing,
                    maxLength: 300,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'وصف الكويز (اختياري)',
                    ),
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _urlController,
                    enabled: !_publishing,
                    keyboardType: TextInputType.url,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'رابط الكويز',
                      hintText: 'https://claude.ai/artifact/...',
                    ),
                    validator: (value) {
                      if (!QuizUrlValidator.isValid(value ?? '')) {
                        return 'أدخل رابط Claude صالحًا';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'تأكد من تفعيل خيار Anyone with the link حتى يتمكن الجميع من الوصول للكويز.',
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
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
            onPressed: _publishing ? null : () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),

          FilledButton(
            onPressed: _publishing ? null : _publish,
            child: _publishing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('نشر الكويز'),
          ),
        ],
      ),
    );
  }
}
