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
      appBar: AppBar(title: const Text('الملف الشخصي')),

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

  String? _universityId;
  String? _collegeId;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.profile.fullName);

    _universityId = widget.profile.universityId;
    _collegeId = widget.profile.collegeId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || widget.authController.isLoading) return;

    if (_formKey.currentState?.validate() != true) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.profileRepository.updateProfile(
        userId: widget.profile.id,
        fullName: _nameController.text,
        universityId: _universityId,
        collegeId: _collegeId,
      );

      if (!mounted) return;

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
    if (_isSaving || widget.authController.isLoading) return;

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
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Center(
              child: CircleAvatar(
                radius: 42,
                child: Icon(Icons.person_outline, size: 42),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            Text('بياناتي الشخصية', style: theme.textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.lg),

            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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

                  Text('البريد الإلكتروني', style: theme.textTheme.labelLarge),

                  const SizedBox(height: AppSpacing.sm),

                  InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    child: Text(
                      profile.email,
                      textDirection: TextDirection.ltr,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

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
                              child: Text(university.name),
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
                              child: Text(college.name),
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

            Text('ملخصاتي', style: theme.textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.sm),

            Text(
              'عدد الملخصات: ${profile.notes.length}',
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: AppSpacing.md),

            if (profile.notes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: Text('لم تنشر أي ملخصات حتى الآن')),
              ),

            ...profile.notes.map(
              (note) => Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(note.title),
                  subtitle: Text(
                    '${note.courseName}\n'
                    '${note.status == 'published' ? 'منشور' : 'تمت إزالته'}',
                  ),
                  trailing: note.status == 'published'
                      ? const Icon(Icons.chevron_left)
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

            const SizedBox(height: AppSpacing.xl),

            const Divider(),

            const SizedBox(height: AppSpacing.lg),

            Text('المفضلة', style: theme.textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.sm),

            Text(
              'عدد الملخصات المحفوظة: ${profile.favorites.length}',
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: AppSpacing.md),

            if (profile.favorites.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(
                  child: Text('لم تضف أي ملخص إلى المفضلة حتى الآن'),
                ),
              ),

            ...profile.favorites.map(
              (note) => Card(
                child: ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(note.title),
                  subtitle: Text(note.courseName),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () {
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

            const SizedBox(height: AppSpacing.xxl),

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
