import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth/auth_controller.dart';
import '../../../controllers/settings/settings_controller.dart';
import '../../../models/app_language.dart';
import '../../../models/auth_session.dart';
import '../../../models/profile_local_data.dart';
import '../../../services/profile/profile_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/validation_utils.dart';
import '../../widgets/dashboard/dashboard_widgets.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _universityController = TextEditingController();
  final _facultyController = TextEditingController();

  ProfileLocalData _localData = const ProfileLocalData.defaults();
  String _course = '';
  bool _loading = true;
  bool _saving = false;

  static const _courses = <String>[
    '',
    '1 курс',
    '2 курс',
    '3 курс',
    '4 курс',
    '5 курс',
    '6 курс',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    _universityController.dispose();
    _facultyController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final auth = AuthController.instance;
    final localData = await _profileService.getLocalProfileData();
    Map<String, dynamic>? profile;

    try {
      profile = await _profileService.getMyProfile();
    } catch (_) {
      profile = null;
    }

    if (!mounted) return;

    final mergedLocalData = _profileService.localDataFromProfile(
      profile,
      localData,
    );
    final remoteName = _rawFullName(profile, auth.user);
    final splitName = _splitName(remoteName);
    final firstName = mergedLocalData.firstName.trim().isNotEmpty
        ? mergedLocalData.firstName.trim()
        : splitName.$1;
    final lastName = mergedLocalData.lastName.trim().isNotEmpty
        ? mergedLocalData.lastName.trim()
        : splitName.$2;
    final university = mergedLocalData.university.trim().isNotEmpty
        ? mergedLocalData.university.trim()
        : mergedLocalData.institution.trim();

    _firstNameController.text = firstName;
    _lastNameController.text = lastName;
    _emailController.text = auth.user?.email ?? '';
    _phoneController.text = mergedLocalData.phone;
    _birthDateController.text = mergedLocalData.birthDate;
    _universityController.text = university;
    _facultyController.text = mergedLocalData.faculty;

    setState(() {
      _localData = mergedLocalData.copyWith(
        firstName: firstName,
        lastName: lastName,
        university: university,
      );
      _course = _courses.contains(mergedLocalData.course)
          ? mergedLocalData.course
          : '';
      _loading = false;
    });
  }

  Future<void> _pickAvatar() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 900,
      maxHeight: 900,
    );
    if (picked == null) return;

    final userId = AuthController.instance.user?.id ?? 'guest';
    final directory = await getApplicationDocumentsDirectory();
    final avatarDir = Directory(
      '${directory.path}${Platform.pathSeparator}profile_avatars',
    );
    if (!avatarDir.existsSync()) {
      await avatarDir.create(recursive: true);
    }

    final extension = _fileExtension(picked.path);
    final targetPath =
        '${avatarDir.path}${Platform.pathSeparator}${userId}_${DateTime.now().millisecondsSinceEpoch}$extension';
    await File(picked.path).copy(targetPath);

    if (!mounted) return;
    setState(() {
      _localData = _localData.copyWith(customAvatarPath: targetPath);
    });
  }

  Future<void> _pickBirthDate() async {
    final initialDate =
        _parseDate(_birthDateController.text) ?? DateTime(2005, 3, 15);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    _birthDateController.text = _formatDate(picked);
  }

  Future<void> _save() async {
    if (_saving) return;

    final language = context.read<SettingsController>().language;
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() => _saving = true);

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final fullName = [
      firstName,
      lastName,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();

    try {
      if (fullName.isNotEmpty) {
        await _profileService.updateFullName(fullName);
      }

      final university = _universityController.text.trim();
      final updatedLocalData = _localData.copyWith(
        firstName: firstName,
        lastName: lastName,
        phone: _phoneController.text.trim(),
        birthDate: _birthDateController.text.trim(),
        institution: university,
        university: university,
        faculty: _facultyController.text.trim(),
        course: _course,
      );
      await _profileService.saveLocalProfileData(updatedLocalData);
      await _profileService.updateProfileDetails(updatedLocalData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            language.pick(
              russian: 'Профиль обновлён',
              kazakh: 'Профиль жаңартылды',
              english: 'Profile updated',
            ),
          ),
        ),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${language.pick(russian: 'Не удалось сохранить профиль', kazakh: 'Профильді сақтау мүмкін болмады', english: 'Could not save profile')}: $e',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<SettingsController>().language;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FC),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = dashboardHorizontalPadding(
                  constraints.maxWidth,
                );
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // Header with avatar overlapping bottom edge
                    SliverToBoxAdapter(
                      child: _EditHeader(
                        language: language,
                        onBack: () => context.pop(false),
                        avatarWidget: _AvatarCircle(
                          localData: _localData,
                          displayName: _previewName,
                          onTap: _pickAvatar,
                        ),
                      ),
                    ),
                    // Caption under avatar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          8,
                          horizontal,
                          0,
                        ),
                        child: DashboardWidthClamp(
                          child: Center(
                            child: Text(
                              context.watch<SettingsController>().language.pick(
                                russian: 'Нажмите на фото, чтобы изменить',
                                kazakh: 'Өзгерту үшін фотоны басыңыз',
                                english: 'Tap photo to change',
                              ),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: const Color(0xFF667085)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Form content
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          20,
                          horizontal,
                          0,
                        ),
                        child: DashboardWidthClamp(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                _EditorSection(
                                  title: language.pick(
                                    russian: 'Личные данные',
                                    kazakh: 'Жеке деректер',
                                    english: 'Personal details',
                                  ),
                                  children: [
                                    _ProfileTextField(
                                      controller: _firstNameController,
                                      label: language.pick(
                                        russian: 'Имя',
                                        kazakh: 'Аты',
                                        english: 'First name',
                                      ),
                                      icon: Icons.person_outline_rounded,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      validator: (v) =>
                                          ValidationUtils.validateName(
                                            v,
                                            language.pick(
                                              russian: 'Имя',
                                              kazakh: 'Аты',
                                              english: 'First name',
                                            ),
                                          ),
                                    ),
                                    _ProfileTextField(
                                      controller: _lastNameController,
                                      label: language.pick(
                                        russian: 'Фамилия (необязательно)',
                                        kazakh: 'Тегі (міндетті емес)',
                                        english: 'Last name (optional)',
                                      ),
                                      icon: Icons.person_outline_rounded,
                                      textCapitalization:
                                          TextCapitalization.words,
                                    ),
                                    _ProfileTextField(
                                      controller: _emailController,
                                      label: 'Email',
                                      icon: Icons.mail_outline_rounded,
                                      enabled: false,
                                    ),
                                    _ProfileTextField(
                                      controller: _phoneController,
                                      label: language.pick(
                                        russian: 'Телефон',
                                        kazakh: 'Телефон',
                                        english: 'Phone',
                                      ),
                                      icon: Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                      validator: ValidationUtils.validatePhone,
                                    ),
                                    _ProfileTextField(
                                      controller: _birthDateController,
                                      label: language.pick(
                                        russian: 'Дата рождения',
                                        kazakh: 'Туған күні',
                                        english: 'Birth date',
                                      ),
                                      icon: Icons.calendar_today_outlined,
                                      readOnly: true,
                                      onTap: _pickBirthDate,
                                      suffixIcon: IconButton(
                                        onPressed: _pickBirthDate,
                                        icon: const Icon(
                                          Icons.calendar_month_outlined,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                _EditorSection(
                                  title: language.pick(
                                    russian: 'Образование',
                                    kazakh: 'Білім',
                                    english: 'Education',
                                  ),
                                  children: [
                                    _ProfileTextField(
                                      controller: _universityController,
                                      label: language.pick(
                                        russian: 'Университет',
                                        kazakh: 'Университет',
                                        english: 'University',
                                      ),
                                      icon: Icons.school_outlined,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                    ),
                                    _ProfileTextField(
                                      controller: _facultyController,
                                      label: language.pick(
                                        russian: 'Факультет',
                                        kazakh: 'Факультет',
                                        english: 'Faculty',
                                      ),
                                      icon: Icons.apartment_rounded,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                    ),
                                    DropdownButtonFormField<String>(
                                      initialValue: _course,
                                      items: _courses
                                          .map(
                                            (course) => DropdownMenuItem(
                                              value: course,
                                              child: Text(
                                                course.isEmpty
                                                    ? language.pick(
                                                        russian: 'Не выбрано',
                                                        kazakh: 'Таңдалмаған',
                                                        english: 'Not selected',
                                                      )
                                                    : course,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        setState(() => _course = value ?? '');
                                      },
                                      decoration: InputDecoration(
                                        labelText: language.pick(
                                          russian: 'Курс',
                                          kazakh: 'Курс',
                                          english: 'Course',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: _saving
                                            ? null
                                            : () => context.pop(false),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFFF1F2F6,
                                          ),
                                          foregroundColor: const Color(
                                            0xFF475467,
                                          ),
                                          shadowColor: Colors.transparent,
                                        ),
                                        child: Text(
                                          language.pick(
                                            russian: 'Отмена',
                                            kazakh: 'Бас тарту',
                                            english: 'Cancel',
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.brandGradient,
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: FilledButton(
                                          onPressed: _saving ? null : _save,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            disabledBackgroundColor:
                                                Colors.transparent,
                                            shadowColor: Colors.transparent,
                                          ),
                                          child: _saving
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.2,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(Colors.white),
                                                  ),
                                                )
                                              : Text(
                                                  language.pick(
                                                    russian: 'Сохранить',
                                                    kazakh: 'Сақтау',
                                                    english: 'Save',
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 34),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  String get _previewName {
    final name = [
      _firstNameController.text,
      _lastNameController.text,
    ].where((part) => part.trim().isNotEmpty).join(' ').trim();
    if (name.isNotEmpty) return name;
    final email = AuthController.instance.user?.email ?? '';
    return email.contains('@') ? email.split('@').first : 'Student';
  }

  String _rawFullName(Map<String, dynamic>? profile, AppUser? user) {
    final remoteName = (profile?['full_name'] ?? '').toString().trim();
    if (remoteName.isNotEmpty) return remoteName;
    return user?.fullName?.trim() ?? '';
  }

  (String, String) _splitName(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return ('', '');
    if (parts.length == 1) return (parts.first, '');
    return (parts.first, parts.skip(1).join(' '));
  }

  String _fileExtension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0) return '.jpg';
    return path.substring(dot).toLowerCase();
  }

  DateTime? _parseDate(String raw) {
    final parts = raw.split('.');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }
}

class _EditHeader extends StatelessWidget {
  const _EditHeader({
    required this.language,
    required this.onBack,
    required this.avatarWidget,
  });

  final AppLanguage language;
  final VoidCallback onBack;
  final Widget avatarWidget;

  @override
  Widget build(BuildContext context) {
    const avatarRadius = 52.0; // half of 104px avatar
    const overlapAmount = avatarRadius * 0.55;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Gradient header background
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                16,
                22,
                avatarRadius + overlapAmount + 16,
              ),
              child: DashboardWidthClamp(
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: IconButton(
                        onPressed: onBack,
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        language.pick(
                          russian: 'Редактировать профиль',
                          kazakh: 'Профильді өңдеу',
                          english: 'Edit profile',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Avatar centered, overlapping the bottom of the header
        Positioned(
          bottom: -(overlapAmount),
          left: 0,
          right: 0,
          child: Center(child: avatarWidget),
        ),
      ],
    );
  }
}

/// Compact avatar circle without any card wrapping, used in the header overlap.
class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.localData,
    required this.displayName,
    required this.onTap,
  });

  final ProfileLocalData localData;
  final String displayName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: _AvatarImage(
                localData: localData,
                displayName: displayName,
                size: 104,
              ),
            ),
          ),
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7EAF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: const Color(0xFF101828),
            ),
          ),
          const SizedBox(height: 16),
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.controller,
    required this.label,
    this.icon,
    this.enabled = true,
    this.readOnly = false,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onTap,
    this.suffixIcon,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final bool enabled;
  final bool readOnly;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final VoidCallback? onTap;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      onTap: onTap,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

class _AvatarImage extends StatelessWidget {
  const _AvatarImage({
    required this.localData,
    required this.displayName,
    required this.size,
  });

  final ProfileLocalData localData;
  final String displayName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final customPath = localData.customAvatarPath?.trim();
    if (customPath != null && customPath.isNotEmpty) {
      final file = File(customPath);
      if (file.existsSync()) {
        return ClipOval(
          child: Image.file(file, width: size, height: size, fit: BoxFit.cover),
        );
      }
    }

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.brandGradient,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(displayName),
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .toList();
    if (words.isEmpty) return 'SA';
    return words.map((word) => word.substring(0, 1).toUpperCase()).join();
  }
}
