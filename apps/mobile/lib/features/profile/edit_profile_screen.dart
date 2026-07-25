import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'own_profile_repository.dart';

/// Edit profile screen (UI only, with local save).
///
/// Shows a form with all editable profile fields. On save, updates
/// the profile via [OwnProfileRepository.updateOwnProfile]. Includes
/// a photo picker that uploads to Supabase Storage (CIRCLE-432).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _currentCompanyController = TextEditingController();
  final _currentPositionController = TextEditingController();
  final _locationController = TextEditingController();
  final _skillsController = TextEditingController();
  final _degreeController = TextEditingController();
  final _majorController = TextEditingController();
  final _departmentController = TextEditingController();
  final _graduationYearController = TextEditingController();
  final _linkedinUrlController = TextEditingController();
  final _websiteUrlController = TextEditingController();
  final _mentorTopicsController = TextEditingController();

  Profile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _avatarUrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _bioController.dispose();
    _currentCompanyController.dispose();
    _currentPositionController.dispose();
    _locationController.dispose();
    _skillsController.dispose();
    _degreeController.dispose();
    _majorController.dispose();
    _departmentController.dispose();
    _graduationYearController.dispose();
    _linkedinUrlController.dispose();
    _websiteUrlController.dispose();
    _mentorTopicsController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(ownProfileRepositoryProvider);
      final profile = await repo.fetchOwnProfile();

      setState(() {
        _profile = profile;
        _isLoading = false;
        if (profile != null) {
          _populateControllers(profile);
          _avatarUrl = profile.avatarUrl;
        }
      });
    } on Exception catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  void _populateControllers(Profile profile) {
    _firstNameController.text = profile.firstName ?? '';
    _lastNameController.text = profile.lastName ?? '';
    _bioController.text = profile.bio ?? '';
    _currentCompanyController.text = profile.currentCompany ?? '';
    _currentPositionController.text = profile.currentPosition ?? '';
    _locationController.text = profile.location ?? '';
    _skillsController.text = profile.skills ?? '';
    _degreeController.text = profile.degree ?? '';
    _majorController.text = profile.major ?? '';
    _departmentController.text = profile.department ?? '';
    _graduationYearController.text =
        profile.graduationYear != null ? '${profile.graduationYear}' : '';
    _linkedinUrlController.text = profile.linkedinUrl ?? '';
    _websiteUrlController.text = profile.websiteUrl ?? '';
    _mentorTopicsController.text = profile.mentorTopics ?? '';
  }

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );

    if (image == null) return;

    setState(() => _isUploadingPhoto = true);

    try {
      final repo = ref.read(ownProfileRepositoryProvider);
      final url = await repo.uploadAvatar(
        filePath: image.path,
        fileName: 'avatar.jpg',
      );

      if (url != null) {
        setState(() {
          _avatarUrl = url;
          _isUploadingPhoto = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo uploaded successfully')),
          );
        }
      } else {
        setState(() => _isUploadingPhoto = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to upload photo')),
          );
        }
      }
    } on Exception {
      setState(() => _isUploadingPhoto = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to upload photo')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(ownProfileRepositoryProvider);
      final graduationYear = int.tryParse(_graduationYearController.text);

      await repo.updateOwnProfile(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        bio: _bioController.text,
        currentCompany: _currentCompanyController.text,
        currentPosition: _currentPositionController.text,
        location: _locationController.text,
        skills: _skillsController.text,
        degree: _degreeController.text,
        major: _majorController.text,
        department: _departmentController.text,
        graduationYear: graduationYear,
        linkedinUrl: _linkedinUrlController.text,
        websiteUrl: _websiteUrlController.text,
        mentorTopics: _mentorTopicsController.text,
        avatarUrl: _avatarUrl,
      );

      setState(() => _isSaving = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully')),
        );
        Navigator.of(context).pop();
      }
    } on Exception catch (e) {
      setState(() {
        _isSaving = false;
        _error = e.toString();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          if (!_isLoading)
            TextButton(
              onPressed: _isSaving ? null : _saveProfile,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
        ],
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _profile == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: _loadProfile, child: const Text('Retry')),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildPhotoPicker(theme),
          const SizedBox(height: AppSpacing.lg),
          _buildPersonalSection(theme),
          const SizedBox(height: AppSpacing.md),
          _buildCareerSection(theme),
          const SizedBox(height: AppSpacing.md),
          _buildEducationSection(theme),
          const SizedBox(height: AppSpacing.md),
          _buildContactSection(theme),
          if (_profile?.isMentor ?? false) ...[
            const SizedBox(height: AppSpacing.md),
            _buildMentorshipSection(theme),
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildPhotoPicker(ThemeData theme) {
    return Center(
      child: GestureDetector(
        onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
        child: Stack(
          children: [
            CircleAvatar(
              radius: 56,
              backgroundColor: AppColors.roleAlumni,
              backgroundImage:
                  _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
              child: _avatarUrl == null
                  ? const Icon(
                      Icons.person,
                      size: 48,
                      color: AppColors.onPrimary,
                    )
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: _isUploadingPhoto
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : Icon(
                        Icons.camera_alt,
                        size: 18,
                        color: theme.colorScheme.onPrimary,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalSection(ThemeData theme) {
    return _FormSection(
      title: 'Personal',
      icon: Icons.person_outline,
      children: [
        Row(
          children: [
            Expanded(
              child: _FormField(
                controller: _firstNameController,
                label: 'First Name',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _FormField(
                controller: _lastNameController,
                label: 'Last Name',
              ),
            ),
          ],
        ),
        _FormField(
          controller: _bioController,
          label: 'Bio',
          maxLines: 4,
        ),
        _FormField(
          controller: _locationController,
          label: 'Location',
        ),
      ],
    );
  }

  Widget _buildCareerSection(ThemeData theme) {
    return _FormSection(
      title: 'Career',
      icon: Icons.work_outline,
      children: [
        _FormField(
          controller: _currentPositionController,
          label: 'Current Position',
        ),
        _FormField(
          controller: _currentCompanyController,
          label: 'Current Company',
        ),
        _FormField(
          controller: _skillsController,
          label: 'Skills (comma-separated)',
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildEducationSection(ThemeData theme) {
    return _FormSection(
      title: 'Education',
      icon: Icons.school,
      children: [
        _FormField(
          controller: _degreeController,
          label: 'Degree',
        ),
        _FormField(
          controller: _majorController,
          label: 'Major',
        ),
        _FormField(
          controller: _departmentController,
          label: 'Department',
        ),
        _FormField(
          controller: _graduationYearController,
          label: 'Graduation Year',
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }

  Widget _buildContactSection(ThemeData theme) {
    return _FormSection(
      title: 'Contact',
      icon: Icons.contact_mail_outlined,
      children: [
        _FormField(
          controller: _linkedinUrlController,
          label: 'LinkedIn URL',
          keyboardType: TextInputType.url,
        ),
        _FormField(
          controller: _websiteUrlController,
          label: 'Website URL',
          keyboardType: TextInputType.url,
        ),
      ],
    );
  }

  Widget _buildMentorshipSection(ThemeData theme) {
    return _FormSection(
      title: 'Mentorship',
      icon: Icons.school,
      accent: AppColors.roleAlumni,
      children: [
        _FormField(
          controller: _mentorTopicsController,
          label: 'Mentor Topics (comma-separated)',
          maxLines: 2,
        ),
      ],
    );
  }
}

/// A titled form section with icon and form fields.
class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.icon,
    required this.children,
    this.accent,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.primary;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: color.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A text form field with consistent styling.
class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
    );
  }
}
