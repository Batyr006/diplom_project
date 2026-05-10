// Класс, хранящий константы всех строковых путей для навигации
class Routes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const confirmEmail = '/confirm-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';

  // bottom tabs
  static const subjects = '/subjects';
  static const reminders = '/reminders';
  static const results = '/results';
  static const analytics = '/results/analytics';
  static const profile = '/profile';

  // nested
  static const settings = '/profile/settings';
  static const profileEdit = '/profile/edit';
  static const syllabusLibrary = '/profile/syllabus-library';
  static const admin = '/profile/admin';
  static const adminUser = '/profile/admin/user';

  // topic flow
  static const topic = 'topic';
  static const topicExplain = 'explain';
  static const topicQuiz = 'quiz';
  static const syllabusImport = 'import-syllabus';
}
