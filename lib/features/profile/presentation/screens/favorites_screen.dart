import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../../notes/domain/repositories/note_repository.dart';
import '../../../notes/presentation/widgets/note_interactions_dialog.dart';

class FavoritesScreen extends StatefulWidget {
  final ProfileRepository profileRepository;
  final NoteRepository noteRepository;

  const FavoritesScreen({
    super.key,
    required this.profileRepository,
    required this.noteRepository,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<ProfileNote>> _favoritesFuture;
  String? _openingNoteId;

  @override
  void initState() {
    super.initState();

    _favoritesFuture = widget.profileRepository.getFavorites();
  }

  void _refresh() {
    setState(() {
      _favoritesFuture = widget.profileRepository.getFavorites();
    });
  }

  Future<void> _openFavorite(ProfileNote favorite) async {
    if (_openingNoteId != null) return;

    setState(() {
      _openingNoteId = favorite.id;
    });

    try {
      final note = await widget.noteRepository.getNote(favorite.id);

      if (!mounted) return;

      await showNoteInteractions(
        context: context,
        note: note,
        noteRepository: widget.noteRepository,
        onRatingChanged: () {},
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر فتح الملخص')));
    } finally {
      if (mounted) {
        setState(() {
          _openingNoteId = null;
          _favoritesFuture = widget.profileRepository.getFavorites();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),

        actions: [
          IconButton(
            onPressed: _refresh,

            tooltip: 'تحديث المفضلة',

            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),

            child: FutureBuilder<List<ProfileNote>>(
              future: _favoritesFuture,

              builder: (context, snapshot) {
                final favorites = snapshot.data ?? const <ProfileNote>[];

                return CustomScrollView(
                  slivers: [
                    // Page heading
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.pagePadding),

                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              'المفضلة',

                              style: theme.textTheme.headlineLarge,
                            ),

                            const SizedBox(height: AppSpacing.sm),

                            Text(
                              'ملخصات حفظتها للرجوع إليها لاحقًا.',

                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),

                            const SizedBox(height: AppSpacing.lg),

                            if (snapshot.hasData)
                              Text(
                                'عدد الملخصات: ${favorites.length}',

                                style: theme.textTheme.labelLarge,
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Loading state
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const SliverFillRemaining(
                        hasScrollBody: false,

                        child: Center(child: CircularProgressIndicator()),
                      )
                    // Error state
                    else if (snapshot.hasError)
                      SliverFillRemaining(
                        hasScrollBody: false,

                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,

                            children: [
                              const Text('تعذر تحميل المفضلة'),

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
                    else if (favorites.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,

                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),

                            child: Column(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                Icon(
                                  Icons.bookmark_border,

                                  size: 56,

                                  color: theme.colorScheme.onSurfaceVariant,
                                ),

                                const SizedBox(height: AppSpacing.md),

                                const Text(
                                  'لم تضف أي ملخص إلى المفضلة حتى الآن',

                                  textAlign: TextAlign.center,
                                ),

                                const SizedBox(height: AppSpacing.lg),

                                OutlinedButton(
                                  onPressed: () {
                                    context.go('/');
                                  },

                                  child: const Text('تصفح المقررات'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    // Favorites list
                    else
                      SliverPadding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.pagePadding,

                          end: AppSpacing.pagePadding,

                          bottom: AppSpacing.xxl,
                        ),

                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final note = favorites[index];

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),

                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(
                                    AppSpacing.lg,
                                  ),

                                  leading: const Icon(
                                    Icons.bookmark,

                                    color: AppColors.accent,

                                    size: 28,
                                  ),

                                  title: Text(
                                    note.title,

                                    style: theme.textTheme.titleMedium,
                                  ),

                                  subtitle: Text(
                                    note.courseName,

                                    style: theme.textTheme.bodyMedium,
                                  ),

                                  trailing: _openingNoteId == note.id
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.chevron_left,
                                          textDirection: TextDirection.ltr,
                                        ),

                                  onTap: _openingNoteId == null
                                      ? () => _openFavorite(note)
                                      : null,
                                ),
                              ),
                            );
                          }, childCount: favorites.length),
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
