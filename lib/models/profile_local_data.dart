// Модель локальных данных профиля (расширенная информация о студенте).
class ProfileLocalData {
  final String firstName;
  final String lastName;
  final String phone;
  final String birthDate;
  final String institution;
  final String university;
  final String faculty;
  final String course;
  final String learningGoal;
  final String bio;
  final String avatarPresetId;
  final String? customAvatarPath;

  const ProfileLocalData({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.birthDate,
    required this.institution,
    required this.university,
    required this.faculty,
    required this.course,
    required this.learningGoal,
    required this.bio,
    required this.avatarPresetId,
    required this.customAvatarPath,
  });

  const ProfileLocalData.defaults()
    : firstName = '',
      lastName = '',
      phone = '',
      birthDate = '',
      institution = '',
      university = '',
      faculty = '',
      course = '',
      learningGoal = '',
      bio = '',
      avatarPresetId = 'orbit',
      customAvatarPath = null;

  ProfileLocalData copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? birthDate,
    String? institution,
    String? university,
    String? faculty,
    String? course,
    String? learningGoal,
    String? bio,
    String? avatarPresetId,
    String? customAvatarPath,
    bool clearCustomAvatarPath = false,
  }) {
    return ProfileLocalData(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      institution: institution ?? this.institution,
      university: university ?? this.university,
      faculty: faculty ?? this.faculty,
      course: course ?? this.course,
      learningGoal: learningGoal ?? this.learningGoal,
      bio: bio ?? this.bio,
      avatarPresetId: avatarPresetId ?? this.avatarPresetId,
      customAvatarPath: clearCustomAvatarPath
          ? null
          : customAvatarPath ?? this.customAvatarPath,
    );
  }
}
