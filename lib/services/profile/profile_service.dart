import 'package:shared_preferences/shared_preferences.dart';

import '../../models/profile_local_data.dart';
import '../api/backend_api_service.dart';
import '../auth/auth_session_store.dart';

// Сервис для управления профилем пользователя (сохранение в БД и локально).
class ProfileService {
  final BackendApiService _api = const BackendApiService();

  static const _firstNameKey = 'profile.first_name';
  static const _lastNameKey = 'profile.last_name';
  static const _phoneKey = 'profile.phone';
  static const _birthDateKey = 'profile.birth_date';
  static const _institutionKey = 'profile.institution';
  static const _universityKey = 'profile.university';
  static const _facultyKey = 'profile.faculty';
  static const _courseKey = 'profile.course';
  static const _learningGoalKey = 'profile.learning_goal';
  static const _bioKey = 'profile.bio';
  static const _avatarPresetKey = 'profile.avatar_preset';
  static const _customAvatarPathKey = 'profile.custom_avatar_path';

  // Гарантирует наличие записи профиля в базе данных (создает, если нет).
  Future<void> ensureProfileExists() async {
    if (!AuthSessionStore.instance.isAuthenticated) return;

    await _api.postJson('/profile/ensure', const {});
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    if (!AuthSessionStore.instance.isAuthenticated) return null;

    try {
      await ensureProfileExists();
    } catch (_) {
      // If syncing the row fails, still try to read the profile.
    }

    return _api.getJson('/profile');
  }

  Future<void> updateFullName(String fullName) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('Not authenticated');
    }

    await _api.patchJson('/profile/name', {'full_name': fullName.trim()});
  }

  // Обновляет расширенные данные профиля (ФИО, ВУЗ, био и т.д.) на сервере.
  Future<void> updateProfileDetails(ProfileLocalData data) async {
    if (!AuthSessionStore.instance.isAuthenticated) {
      throw Exception('Not authenticated');
    }

    await _api.patchJson('/profile/details', {
      'first_name': data.firstName.trim(),
      'last_name': data.lastName.trim(),
      'phone': data.phone.trim(),
      'birth_date': data.birthDate.trim(),
      'university': data.university.trim(),
      'faculty': data.faculty.trim(),
      'course': data.course.trim(),
      'bio': data.bio.trim(),
      'avatar_preset_id': data.avatarPresetId.trim(),
      'custom_avatar_path': data.customAvatarPath?.trim(),
    });
  }

  Future<ProfileLocalData> getLocalProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyInstitution =
        prefs.getString(_namespacedKey(_institutionKey)) ?? '';
    return ProfileLocalData(
      firstName: prefs.getString(_namespacedKey(_firstNameKey)) ?? '',
      lastName: prefs.getString(_namespacedKey(_lastNameKey)) ?? '',
      phone: prefs.getString(_namespacedKey(_phoneKey)) ?? '',
      birthDate: prefs.getString(_namespacedKey(_birthDateKey)) ?? '',
      institution: legacyInstitution,
      university:
          prefs.getString(_namespacedKey(_universityKey)) ?? legacyInstitution,
      faculty: prefs.getString(_namespacedKey(_facultyKey)) ?? '',
      course: prefs.getString(_namespacedKey(_courseKey)) ?? '',
      learningGoal: prefs.getString(_namespacedKey(_learningGoalKey)) ?? '',
      bio: prefs.getString(_namespacedKey(_bioKey)) ?? '',
      avatarPresetId:
          prefs.getString(_namespacedKey(_avatarPresetKey)) ?? 'orbit',
      customAvatarPath: prefs.getString(_namespacedKey(_customAvatarPathKey)),
    );
  }

  ProfileLocalData localDataFromProfile(
    Map<String, dynamic>? profile,
    ProfileLocalData fallback,
  ) {
    if (profile == null) return fallback;

    final university = _string(profile['university']);
    final customAvatarPath = _string(
      profile['custom_avatar_path'],
      fallback.customAvatarPath ?? '',
    );
    return fallback.copyWith(
      firstName: _string(profile['first_name'], fallback.firstName),
      lastName: _string(profile['last_name'], fallback.lastName),
      phone: _string(profile['phone'], fallback.phone),
      birthDate: _string(profile['birth_date'], fallback.birthDate),
      institution: university.isNotEmpty ? university : fallback.institution,
      university: university.isNotEmpty ? university : fallback.university,
      faculty: _string(profile['faculty'], fallback.faculty),
      course: _string(profile['course'], fallback.course),
      bio: _string(profile['bio'], fallback.bio),
      avatarPresetId: _string(
        profile['avatar_preset_id'],
        fallback.avatarPresetId,
      ),
      customAvatarPath: customAvatarPath,
      clearCustomAvatarPath: customAvatarPath.isEmpty,
    );
  }

  Future<void> saveLocalProfileData(ProfileLocalData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_namespacedKey(_firstNameKey), data.firstName.trim());
    await prefs.setString(_namespacedKey(_lastNameKey), data.lastName.trim());
    await prefs.setString(_namespacedKey(_phoneKey), data.phone.trim());
    await prefs.setString(_namespacedKey(_birthDateKey), data.birthDate.trim());
    await prefs.setString(
      _namespacedKey(_institutionKey),
      data.institution.trim(),
    );
    await prefs.setString(
      _namespacedKey(_universityKey),
      data.university.trim(),
    );
    await prefs.setString(_namespacedKey(_facultyKey), data.faculty.trim());
    await prefs.setString(_namespacedKey(_courseKey), data.course.trim());
    await prefs.setString(
      _namespacedKey(_learningGoalKey),
      data.learningGoal.trim(),
    );
    await prefs.setString(_namespacedKey(_bioKey), data.bio.trim());
    await prefs.setString(
      _namespacedKey(_avatarPresetKey),
      data.avatarPresetId,
    );

    if (data.customAvatarPath == null ||
        data.customAvatarPath!.trim().isEmpty) {
      await prefs.remove(_namespacedKey(_customAvatarPathKey));
    } else {
      await prefs.setString(
        _namespacedKey(_customAvatarPathKey),
        data.customAvatarPath!.trim(),
      );
    }
  }

  String _namespacedKey(String baseKey) {
    final userId = AuthSessionStore.instance.currentUser?.id ?? 'guest';
    return '$baseKey.$userId';
  }

  String _string(Object? value, [String fallback = '']) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }
}
