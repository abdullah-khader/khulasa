import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/authentication/presentation/controllers/auth_controller.dart';
import '../../shared/widgets/khulasa_logo.dart';
import '../../shared/widgets/khulasa_motion.dart';

class KhulasaShell extends StatelessWidget {
  final Uri uri;
  final AuthController authController;
  final Widget child;

  const KhulasaShell({
    super.key,
    required this.uri,
    required this.authController,
    required this.child,
  });

  static const _desktopBreakpoint = 768.0;
  static const _paths = ['/', '/search', '/upload', '/favorites', '/profile'];
  static const _labels = ['الرئيسية', 'البحث', 'رفع ملخص', 'المفضلة', 'حسابي'];
  static const _icons = [
    Icons.home_outlined,
    Icons.search,
    Icons.add,
    Icons.bookmark_border,
    Icons.person_outline,
  ];
  static const _selectedIcons = [
    Icons.home,
    Icons.search,
    Icons.add,
    Icons.bookmark,
    Icons.person,
  ];

  int get _selectedIndex {
    if (uri.path.startsWith('/courses/')) {
      return uri.queryParameters['from'] == 'search' ? 1 : 0;
    }
    final index = _paths.indexOf(uri.path);
    return index < 0 ? 0 : index;
  }

  void _navigate(BuildContext context, int index) {
    FocusScope.of(context).unfocus();
    context.go(_paths[index]);
  }

  Widget _signInButton(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, child) {
        if (authController.hasSession) return const SizedBox.shrink();
        return KhulasaMagnetic(
          enabled: !authController.isLoading,
          child: FilledButton(
            onPressed: authController.isLoading
                ? null
                : () => context.go('/login'),
            child: const Text('تسجيل الدخول'),
          ),
        );
      },
    );
  }

  Widget _buildDesktopHeader(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 110, child: KhulasaLogo()),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: List.generate(_paths.length, (index) {
                          final selected = _selectedIndex == index;
                          if (index == 2) {
                            return KhulasaMagnetic(
                              child: FilledButton.icon(
                                onPressed: () => _navigate(context, index),
                                icon: const Icon(Icons.add, size: 20),
                                label: const Text('رفع ملخص'),
                              ),
                            );
                          }
                          return TextButton(
                            onPressed: () => _navigate(context, index),
                            style: TextButton.styleFrom(
                              foregroundColor: selected
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      selected
                                          ? _selectedIcons[index]
                                          : _icons[index],
                                      size: 19,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(_labels[index]),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                _SelectionLine(selected: selected),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const KhulasaThemeToggle(),
                    const SizedBox(width: AppSpacing.sm),
                    _signInButton(context),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.md,
        AppSpacing.pagePadding,
        AppSpacing.sm,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          const SizedBox(width: 110, child: KhulasaLogo()),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [const KhulasaThemeToggle(), _signInButton(context)],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Material(
      color: theme.colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.colorScheme.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(_paths.length, (index) {
                final selected = _selectedIndex == index;
                final isUpload = index == 2;
                final color = selected
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant;
                final label = isUpload ? 'رفع' : _labels[index];
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: _labels[index],
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _navigate(context, index),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              68.0 +
                              (scale - 1).clamp(0.0, 2.0).toDouble() * 18,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 3,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isUpload)
                                KhulasaMagnetic(
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Icon(
                                          Icons.add,
                                          color: theme.colorScheme.onPrimary,
                                          size: 27,
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          left: 9,
                                          right: 9,
                                          child: Container(
                                            height: 4,
                                            color: AppColors.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                Icon(
                                  selected
                                      ? _selectedIcons[index]
                                      : _icons[index],
                                  color: color,
                                  size: 23,
                                ),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 3),
                              _SelectionLine(selected: selected && !isUpload),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= _desktopBreakpoint;
    final showMobileHeader =
        uri.path == '/' || uri.path == '/search' || uri.path == '/upload';
    final showHeader = isDesktop || showMobileHeader;
    final keyboardIsOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        top: showHeader,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isDesktop)
              _buildDesktopHeader(context)
            else if (showMobileHeader)
              _buildMobileHeader(context),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: isDesktop || keyboardIsOpen
          ? null
          : _buildBottomNavigation(context),
    );
  }
}

class _SelectionLine extends StatelessWidget {
  final bool selected;
  const _SelectionLine({required this.selected});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    curve: Curves.easeOutCubic,
    width: selected ? 22 : 0,
    height: 3,
    decoration: BoxDecoration(
      color: selected ? AppColors.accent : Colors.transparent,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
