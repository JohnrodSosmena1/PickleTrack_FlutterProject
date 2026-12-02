import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../models/coach_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../../services/storage_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  late TextEditingController _specController;
  late TextEditingController _cityController;
  late TextEditingController _rateController;
  late TextEditingController _yearsController;
  late TextEditingController _scheduleController;
  late TextEditingController _specialtiesController;
  late Set<String> _selectedSkillLevels;
  String? _profilePicUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  static const _levelChoices = ['Beginner', 'Intermediate', 'Advanced'];

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    final coaching = context.read<CoachingProvider>();
    final user = auth.currentUser;
    final coachProfile = auth.isCoach ? coaching.myCoachProfile : null;

    _nameController = TextEditingController(text: user?.fullName ?? '');
    _bioController = TextEditingController(
      text: (coachProfile?.bio.isNotEmpty == true)
          ? coachProfile!.bio
          : (user?.bio ?? ''),
    );
    _specController = TextEditingController(text: user?.specialization ?? '');
    _cityController = TextEditingController(
      text: coachProfile?.city ?? 'Manila',
    );
    _rateController = TextEditingController(
      text: coachProfile != null
          ? coachProfile.hourlyRate.toStringAsFixed(0)
          : '650',
    );
    _yearsController = TextEditingController(
      text: '${coachProfile?.yearsExperience ?? 1}',
    );
    _scheduleController = TextEditingController(
      text: coachProfile?.availableSchedule ?? 'Mon-Sat 7:00 AM - 6:00 PM',
    );
    _specialtiesController = TextEditingController(
      text: coachProfile != null && coachProfile.specialties.isNotEmpty
          ? coachProfile.specialties.join(', ')
          : (user?.specialization ?? 'Fundamentals, Kitchen Control'),
    );
    _selectedSkillLevels = Set<String>.from(
      coachProfile != null && coachProfile.skillLevels.isNotEmpty
          ? coachProfile.skillLevels
          : const ['Beginner', 'Intermediate'],
    );
    _profilePicUrl = user?.profilePictureUrl ?? coachProfile?.photoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _specController.dispose();
    _cityController.dispose();
    _rateController.dispose();
    _yearsController.dispose();
    _scheduleController.dispose();
    _specialtiesController.dispose();
    super.dispose();
  }

  Future<void> _pickProfilePicture() async {
    final userId = context.read<AuthProvider>().currentUser?.uid ?? 'unknown';
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null && mounted) {
      setState(() => _isUploading = true);
      final storage = context.read<StorageService?>() ?? StorageService();
      final url = await storage.uploadProfilePicture(userId, picked);
      if (mounted) {
        setState(() {
          _profilePicUrl = url;
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final auth = context.read<AuthProvider>();
    final coaching = context.read<CoachingProvider>();
    final fullName = _nameController.text.trim();
    final bio = _bioController.text.trim();
    final spec = _specController.text.trim();

    await auth.updateProfile(
      fullName: fullName,
      bio: bio,
      specialization: auth.isCoach ? spec : null,
      profilePictureUrl: _profilePicUrl,
    );

    if (auth.isCoach && auth.currentUser != null) {
      final parsedSpecialties = _specialtiesController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final existing = coaching.myCoachProfile;
      final updatedCoachProfile = CoachProfile(
        userId: auth.currentUser!.uid,
        displayName: fullName,
        photoUrl: _profilePicUrl ?? existing?.photoUrl,
        city: _cityController.text.trim().isEmpty
            ? 'Manila'
            : _cityController.text.trim(),
        yearsExperience: int.tryParse(_yearsController.text.trim()) ??
            existing?.yearsExperience ??
            1,
        specialties: parsedSpecialties.isEmpty
            ? const ['Pickleball Fundamentals']
            : parsedSpecialties,
        skillLevels: _selectedSkillLevels.isEmpty
            ? const ['All Levels']
            : _selectedSkillLevels.toList(),
        hourlyRate: double.tryParse(_rateController.text.trim()) ??
            existing?.hourlyRate ??
            600.0,
        bio: bio.isNotEmpty
            ? bio
            : 'Certified pickleball coach focused on consistent technique.',
        availableSchedule: _scheduleController.text.trim().isEmpty
            ? 'By appointment'
            : _scheduleController.text.trim(),
        isActive: true,
      );
      await coaching.saveMyCoachProfile(updatedCoachProfile);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _isUploading ? null : _pickProfilePicture,
                        child: Stack(
                          children: [
                            ProfileAvatar(
                              imageUrl: _profilePicUrl,
                              name: _nameController.text.isEmpty
                                  ? 'U'
                                  : _nameController.text,
                              radius: 48,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: _isUploading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tap photo to change picture',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  prefixIcon: Icons.person_outline,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name required' : null,
                ),
                const SizedBox(height: 16),
                if (auth.isCoach) ...[
                  CustomTextField(
                    controller: _specController,
                    label: 'Headline Specialization',
                    hint: 'e.g. Tournament Prep & Kitchen Play',
                    prefixIcon: Icons.star_outline,
                  ),
                  const SizedBox(height: 16),
                ],
                CustomTextField(
                  controller: _bioController,
                  label: 'About / Bio',
                  hint: 'Short description of your pickleball background...',
                  prefixIcon: Icons.info_outline,
                  maxLines: 3,
                ),
                if (auth.isCoach) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'EXPLORE DIRECTORY COACH SETTINGS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _cityController,
                          label: 'City',
                          prefixIcon: Icons.location_city_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomTextField(
                          controller: _rateController,
                          label: 'Hourly Rate (₱)',
                          keyboardType: TextInputType.number,
                          prefixIcon: Icons.payments_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _yearsController,
                          label: 'Years Experience',
                          keyboardType: TextInputType.number,
                          prefixIcon: Icons.workspace_premium_outlined,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: CustomTextField(
                          controller: _scheduleController,
                          label: 'Availability',
                          prefixIcon: Icons.schedule_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _specialtiesController,
                    label: 'Specialties (comma-separated)',
                    hint: 'Dinking, Third-Shot Drops, Singles Strategy',
                    prefixIcon: Icons.sports_tennis,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Target Skill Levels Coached',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _levelChoices.map((lvl) {
                      final selected = _selectedSkillLevels.contains(lvl);
                      return FilterChip(
                        label: Text(lvl),
                        selected: selected,
                        selectedColor: AppColors.primaryGreen.withValues(alpha: 0.16),
                        checkmarkColor: AppColors.primaryGreen,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedSkillLevels.add(lvl);
                            } else if (_selectedSkillLevels.length > 1) {
                              _selectedSkillLevels.remove(lvl);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 28),
                CustomButton(
                  text: 'Save Changes',
                  borderRadius: 30,
                  isLoading: _isSaving,
                  onPressed: _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
