import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/authentication/presentation/controllers/auth_controller.dart';
import '../../shared/widgets/khulasa_logo.dart';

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
    Icons.add_circle_outline,
    Icons.bookmark_border,
    Icons.person_outline,
  ];

  static const _selectedIcons = [
    Icons.home,
    Icons.search,
    Icons.add_circle,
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

        return FilledButton(
          onPressed: authController.isLoading
              ? null
              : () => context.go('/login'),
          child: const Text('تسجيل الدخول'),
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
                    const SizedBox(width: 120, child: KhulasaLogo()),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: List.generate(_paths.length, (index) {
                          final selected = _selectedIndex == index;

                          return TextButton.icon(
                            onPressed: () => _navigate(context, index),
                            style: TextButton.styleFrom(
                              foregroundColor: selected
                                  ? AppColors.accent
                                  : theme.colorScheme.onSurface,
                              backgroundColor: selected
                                  ? AppColors.accent.withAlpha(24)
                                  : Colors.transparent,
                            ),
                            icon: Icon(
                              selected ? _selectedIcons[index] : _icons[index],
                              size: 20,
                            ),
                            label: Text(_labels[index]),
                          );
                        }),
                      ),
                    ),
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
          const SizedBox(width: 130, child: KhulasaLogo()),
          _signInButton(context),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final theme = Theme.of(context);

    return NavigationBar(
      backgroundColor: theme.colorScheme.surface,
      indicatorColor: AppColors.accent.withAlpha(28),
      selectedIndex: _selectedIndex,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) => _navigate(context, index),
      destinations: List.generate(_paths.length, (index) {
        return NavigationDestination(
          icon: Icon(
            _icons[index],
            color: index == 2 ? AppColors.accent : null,
            size: index == 2 ? 28 : 24,
          ),
          selectedIcon: Icon(
            _selectedIcons[index],
            color: AppColors.accent,
            size: index == 2 ? 28 : 24,
          ),
          label: _labels[index],
        );
      }),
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
