import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/khulasa_motion.dart';
import '../../domain/validators/quiz_url_validator.dart';

Future<bool?> showQuizLinkDialog({
  required BuildContext context,
  required String url,
  required String title,
  required String? userId,
}) async {
  final validUrl = QuizUrlValidator.normalize(url);

  if (validUrl == null) return false;

  final uri = Uri.parse(validUrl);

  final preferenceKey = 'quizzes.hidePrivacy.v1.${userId ?? 'guest'}';

  SharedPreferences? preferences;
  bool hidden = false;

  try {
    preferences = await SharedPreferences.getInstance();

    hidden = preferences.getBool(preferenceKey) ?? false;
  } catch (_) {
    hidden = false;
  }

  if (!context.mounted) return null;

  final store = preferences;
  final originalPreference = hidden;

  bool remember = hidden;
  bool opening = false;

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,

    builder: (_) => StatefulBuilder(
      builder: (context, update) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final text = theme.textTheme;

        final reduced = MediaQuery.disableAnimationsOf(context);

        final duration = reduced
            ? Duration.zero
            : const Duration(milliseconds: 220);

        Future<void> openQuiz() async {
          if (opening) return;

          update(() => opening = true);

          final isMobile =
              !kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.iOS);

          bool opened = false;

          try {
            opened = await launchUrl(
              uri,
              mode: isMobile
                  ? LaunchMode.inAppBrowserView
                  : LaunchMode.externalApplication,
              webOnlyWindowName: '_blank',
            );
          } catch (_) {
            opened = false;
          }

          if (opened && store != null && remember != originalPreference) {
            try {
              await store.setBool(preferenceKey, remember);
            } catch (_) {
              // عدم حفظ التفضيل لا يمنع فتح الكويز.
            }
          }

          if (!context.mounted) return;

          Navigator.of(context).pop(opened);
        }

        return PopScope(
          canPop: !opening,

          child: Dialog(
            insetPadding: const EdgeInsets.all(16),

            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),

              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    // Header
                    Row(
                      children: [
                        Icon(
                          Icons.quiz_outlined,
                          color: colors.secondary,
                          size: 20,
                        ),

                        const SizedBox(width: 8),

                        Expanded(
                          child: Text(
                            'كويز تفاعلي',

                            style: text.labelLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),

                        if (hidden)
                          IconButton(
                            tooltip: 'إظهار تذكير الخصوصية',

                            onPressed: opening
                                ? null
                                : () {
                                    update(() {
                                      hidden = false;
                                      remember = false;
                                    });
                                  },

                            icon: const Icon(Icons.info_outline_rounded),
                          ),

                        IconButton(
                          tooltip: 'إغلاق',

                          onPressed: opening
                              ? null
                              : () {
                                  Navigator.of(context).pop();
                                },

                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Quiz title
                    Text(
                      title,

                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,

                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Destination
                    Wrap(
                      alignment: WrapAlignment.center,

                      crossAxisAlignment: WrapCrossAlignment.center,

                      spacing: 6,

                      children: [
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 14,
                          color: colors.onSurfaceVariant,
                        ),

                        Text(
                          uri.host,

                          textDirection: TextDirection.ltr,

                          style: text.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),

                    // Privacy reminder
                    AnimatedSize(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,

                      child: hidden
                          ? const SizedBox.shrink()
                          : KhulasaReveal(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,

                                children: [
                                  const SizedBox(height: 20),

                                  Divider(
                                    color: colors.outlineVariant,
                                    height: 1,
                                  ),

                                  const SizedBox(height: 24),

                                  Text(
                                    'جاي تختبر وتمشي، مو تسجّل حضور.',

                                    textAlign: TextAlign.center,

                                    style: text.titleLarge?.copyWith(
                                      color: colors.onSurface,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                      height: 1.8,
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  Text(
                                    'لا تدخل معلوماتك الشخصية، مثل اسمك أو رقمك الجامعي أو كلمة مرورك.',

                                    textAlign: TextAlign.center,

                                    style: text.bodyMedium?.copyWith(
                                      color: colors.onSurface,
                                      height: 1.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),

                    const SizedBox(height: 26),

                    // Start Quiz
                    KhulasaMagnetic(
                      enabled: !opening,

                      child: FilledButton(
                        onPressed: opening ? null : openQuiz,

                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                        ),

                        child: AnimatedSwitcher(
                          duration: duration,
                          switchInCurve: Curves.easeOutCubic,

                          child: Row(
                            key: ValueKey(opening),

                            mainAxisAlignment: MainAxisAlignment.center,

                            children: [
                              if (opening && !reduced) ...[
                                SizedBox.square(
                                  dimension: 18,

                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),

                                const SizedBox(width: 10),
                              ],

                              Flexible(
                                child: Text(
                                  opening ? 'جارٍ الفتح…' : 'يلا نبدأ',

                                  textAlign: TextAlign.center,

                                  style: TextStyle(
                                    color: opening
                                        ? colors.onSurfaceVariant
                                        : colors.onPrimary,

                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),

                              if (!opening) ...[
                                const SizedBox(width: 10),

                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: colors.onPrimary,
                                  size: 20,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Remember preference
                    if (!hidden) ...[
                      const SizedBox(height: 10),

                      MergeSemantics(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'لا تذكّرني مرة أخرى',

                                style: text.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),

                            KhulasaToggleSquash(
                              value: remember,

                              onChanged: opening || store == null
                                  ? null
                                  : (value) {
                                      update(() {
                                        remember = value;
                                      });
                                    },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
