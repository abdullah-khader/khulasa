import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

class ProfileScreen extends StatefulWidget {
  final AuthController authController;
  final ProfileRepository profileRepository;

  const ProfileScreen({
    super.key,
    required this.authController,
    required this.profileRepository,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile> _profileFuture;

  @override
  void initState() {
    super.initState();

    _profileFuture = widget.profileRepository.getProfile();
  }

  void _retry() {
    setState(() {
      _profileFuture = widget.profileRepository.getProfile();
    });
  }

  Future<void> _signOut() async {
    if (widget.authController.isLoading) return;

    final result = await widget.authController.signOut();

    if (!mounted) return;

    if (!widget.authController.hasSession) {
      context.go('/');
      return;
    }

    if (!result) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر تسجيل الخروج')));
    }
  }

  Widget _buildUnavailableState({required bool isLoading}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            if (isLoading)
              const CircularProgressIndicator()
            else ...[
              const Text('تعذر تحميل الملف الشخصي'),

              const SizedBox(height: AppSpacing.md),

              OutlinedButton(
                onPressed: _retry,
                child: const Text('إعادة المحاولة'),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),

            ListenableBuilder(
              listenable: widget.authController,

              builder: (context, child) {
                final auth = widget.authController;

                return OutlinedButton.icon(
                  onPressed: auth.isLoading ? null : _signOut,

                  icon: const Icon(Icons.logout),

                  label: Text(
                    auth.isLoading ? 'جارٍ تسجيل الخروج...' : 'تسجيل الخروج',
                  ),

                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),

      body: SafeArea(
        child: FutureBuilder<UserProfile>(
          future: _profileFuture,

          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildUnavailableState(isLoading: true);
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return _buildUnavailableState(isLoading: false);
            }

            return _ProfileContent(
              key: ValueKey(snapshot.data!.id),

              profile: snapshot.data!,

              authController: widget.authController,

              profileRepository: widget.profileRepository,
            );
          },
        ),
      ),
    );
  }
}

class _ProfileContent extends StatefulWidget {
  final UserProfile profile;
  final AuthController authController;
  final ProfileRepository profileRepository;

  const _ProfileContent({
    super.key,
    required this.profile,
    required this.authController,
    required this.profileRepository,
  });

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  late String _savedFullName;

  String? _universityId;
  String? _collegeId;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.profile.fullName);

    _savedFullName = widget.profile.fullName;

    _universityId = widget.profile.universityId;
    _collegeId = widget.profile.collegeId;
  }

  @override
  void dispose() {
    _nameController.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || widget.authController.isLoading) {
      return;
    }

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    final fullName = _nameController.text.trim();

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.profileRepository.updateProfile(
        userId: widget.profile.id,

        fullName: fullName,

        universityId: _universityId,

        collegeId: _collegeId,
      );

      if (!mounted) return;

      _savedFullName = fullName;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم حفظ بياناتك بنجاح')));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر حفظ البيانات')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    if (_isSaving || widget.authController.isLoading) {
      return;
    }

    final result = await widget.authController.signOut();

    if (!mounted) return;

    if (!widget.authController.hasSession) {
      context.go('/');
      return;
    }

    if (!result) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر تسجيل الخروج')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = widget.profile;

    final availableColleges = profile.colleges
        .where((college) => college.universityId == _universityId)
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),

        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),

          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

          children: [
            // Profile header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),

                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,

                          backgroundColor: theme.colorScheme.primary,

                          foregroundColor: theme.colorScheme.onPrimary,

                          child: const Icon(Icons.person_outline, size: 32),
                        ),

                        const SizedBox(width: AppSpacing.lg),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              Text(
                                _savedFullName,

                                style: theme.textTheme.titleLarge,

                                maxLines: 2,

                                overflow: TextOverflow.ellipsis,
                              ),

                              const SizedBox(height: AppSpacing.xs),

                              Text(
                                profile.email,

                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),

                                textDirection: TextDirection.ltr,

                                textAlign: TextAlign.right,

                                maxLines: 2,

                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    const Divider(),

                    const SizedBox(height: AppSpacing.md),

                    // Profile statistics
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${profile.notes.length}',

                                style: theme.textTheme.headlineMedium,
                              ),

                              const Text('ملخصاتي'),
                            ],
                          ),
                        ),

                        Container(
                          height: 40,
                          width: 1,

                          color: theme.colorScheme.outline,
                        ),

                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                '${profile.favorites.length}',

                                style: theme.textTheme.headlineMedium,
                              ),

                              const Text('المفضلة'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Personal information
            Text('بياناتي الشخصية', style: theme.textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.lg),

            Form(
              key: _formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  // Full name
                  Text('الاسم الكامل', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  TextFormField(
                    controller: _nameController,

                    enabled: !_isSaving,

                    textInputAction: TextInputAction.done,

                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.person_outline),
                    ),

                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال الاسم الكامل';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // University
                  Text('الجامعة', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.school_outlined),
                    ),

                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,

                        isDense: true,

                        value: _universityId ?? '',

                        items: [
                          const DropdownMenuItem(
                            value: '',

                            child: Text('غير محددة'),
                          ),

                          ...profile.universities.map(
                            (university) => DropdownMenuItem(
                              value: university.id,

                              child: Text(
                                university.name,

                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],

                        onChanged: _isSaving
                            ? null
                            : (value) {
                                setState(() {
                                  _universityId = value == null || value.isEmpty
                                      ? null
                                      : value;

                                  _collegeId = null;
                                });
                              },
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // College
                  Text('الكلية', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.apartment_outlined),
                    ),

                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,

                        isDense: true,

                        value: _collegeId ?? '',

                        items: [
                          const DropdownMenuItem(
                            value: '',

                            child: Text('غير محددة'),
                          ),

                          ...availableColleges.map(
                            (college) => DropdownMenuItem(
                              value: college.id,

                              child: Text(
                                college.name,

                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],

                        onChanged: _isSaving || _universityId == null
                            ? null
                            : (value) {
                                setState(() {
                                  _collegeId = value == null || value.isEmpty
                                      ? null
                                      : value;
                                });
                              },
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Save button
                  ListenableBuilder(
                    listenable: widget.authController,

                    builder: (context, child) {
                      return FilledButton(
                        onPressed: _isSaving || widget.authController.isLoading
                            ? null
                            : _save,

                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,

                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('حفظ التعديلات'),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            const Divider(),

            const SizedBox(height: AppSpacing.lg),

            // My notes
            Text('ملخصاتي', style: theme.textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.md),

            if (profile.notes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),

                child: Center(child: Text('لم تنشر أي ملخصات حتى الآن')),
              ),

            ...profile.notes.map(
              (note) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),

                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),

                    title: Text(note.title),

                    subtitle: Text(
                      '${note.courseName}\n'
                      '${note.status == 'published' ? 'منشور' : 'تمت إزالته'}',
                    ),

                    trailing: note.status == 'published'
                        ? const Icon(
                            Icons.chevron_left,

                            textDirection: TextDirection.ltr,
                          )
                        : null,

                    onTap: note.status != 'published'
                        ? null
                        : () {
                            context.push(
                              Uri(
                                path: '/courses/${note.courseId}',

                                queryParameters: {'name': note.courseName},
                              ).toString(),
                            );
                          },
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            const Divider(),

            const SizedBox(height: AppSpacing.lg),

            // Favorites screen
            OutlinedButton.icon(
              onPressed: _isSaving || widget.authController.isLoading
                  ? null
                  : () {
                      context.push('/favorites');
                    },

              icon: const Icon(Icons.bookmark_outline),

              label: const Text('عرض المفضلة'),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Sign out
            ListenableBuilder(
              listenable: widget.authController,

              builder: (context, child) {
                final auth = widget.authController;

                return OutlinedButton.icon(
                  onPressed: _isSaving || auth.isLoading ? null : _signOut,

                  icon: const Icon(Icons.logout),

                  label: Text(
                    auth.isLoading ? 'جارٍ تسجيل الخروج...' : 'تسجيل الخروج',
                  ),

                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
