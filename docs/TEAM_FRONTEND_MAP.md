# Team Frontend Map

## 1. Короткая идея

Это Flutter-приложение для учебы:

- пользователь регистрируется и входит через Supabase Auth
- создает предметы и темы
- может загрузить syllabus и вытащить темы через AI
- по теме получает AI-объяснение
- по теме запускает quiz
- результат quiz сохраняется в Supabase
- после quiz автоматически создается reminder
- прогресс показывается на экране results

## 2. Главная схема связей

```text
lib/main.dart
  -> lib/app.dart
    -> lib/routes/app_router.dart
      -> lib/ui/screens/*
        -> lib/controllers/*
          -> lib/services/*
            -> Supabase / Gemini / SharedPreferences
```

Рабочее правило проекта:

- `screen` показывает UI и обрабатывает нажатия
- `controller` держит state и вызывает бизнес-логику
- `service` ходит в backend, AI или локальное хранилище

## 3. Главные папки

- `lib/ui/screens/` -> экраны приложения
- `lib/ui/widgets/` -> переиспользуемые виджеты
- `lib/controllers/` -> state management через `ChangeNotifier`
- `lib/services/` -> Supabase, AI, syllabus, auth, settings
- `lib/models/` -> модели данных
- `lib/routes/` -> маршруты
- `supabase/` -> SQL, таблицы, RLS, storage

## 4. Точка входа и навигация

### `lib/main.dart`

- инициализирует `Supabase.initialize(...)`
- запускает `AuthController.instance.init()`
- стартует `MyApp`

### `lib/app.dart`

- подключает глобальные `Provider`
- регистрирует:
  - `SubjectsController`
  - `TopicsController`
  - `RemindersController`
  - `ResultsController`
  - `SettingsController`

### `lib/routes/app_router.dart`

- главный роутер на `go_router`
- проверяет:
  - готов ли auth
  - залогинен ли пользователь
  - идет ли recovery password flow
- ведет на:
  - splash
  - login / register / forgot / reset
  - tabs: subjects / reminders / results / profile

### `lib/ui/screens/shell/bottom_shell.dart`

- нижнее меню из 4 вкладок:
  - Subjects
  - Reminders
  - Results
  - Profile

## 5. Экран за экраном

### Auth

#### `lib/ui/screens/auth/login_screen.dart`

Кнопки:

- `Войти`
- `Забыли пароль?`
- переход на `Регистрация`
- выбор языка интерфейса

Что делает:

- вызывает `AuthController.signIn`
- после входа загружает `settings`, `subjects`, `reminders`, `results`

Связь с бэком:

- `AuthController` -> `AuthService` -> Supabase Auth

#### `lib/ui/screens/auth/register_screen.dart`

Кнопки:

- `Регистрация`
- переход на `Войти`
- выбор языка интерфейса

Что делает:

- вызывает `AuthController.signUp`
- передает `full_name` и `language_code`
- после email confirm пользователь входит отдельно

Связь с бэком:

- `AuthService.signUp` -> Supabase Auth
- профиль создается триггером в `profiles`

#### `lib/ui/screens/auth/forgot_password_screen.dart`

Кнопки:

- `Отправить ссылку`
- `Назад ко входу`

Что делает:

- отправляет reset email

#### `lib/ui/screens/auth/reset_password_screen.dart`

Кнопки:

- `Обновить пароль`
- `Отмена`

Что делает:

- завершает password recovery flow

### Subjects

#### `lib/ui/screens/subjects/subjects_screen.dart`

Кнопки:

- `Добавить предмет`
- `Редактировать`
- `Удалить`
- tap по карточке предмета

Что делает:

- показывает список предметов
- перед сохранением валидирует название через AI

Связь:

- `SubjectsScreen`
  -> `SubjectsController`
  -> `SubjectsService`
  -> table `subjects`
- AI-проверка:
  -> `AiSubjectService`
  -> `AiApiService`
  -> Gemini

#### `lib/ui/widgets/subjects/subject_card.dart`

- карточка предмета
- popup menu: `Edit`, `Delete`

#### `lib/ui/screens/subjects/subject_details_screen.dart`

Кнопки:

- `Добавить тему`
- `Upload syllabus`
- FAB `Новая тема`

Что делает:

- открывает темы выбранного предмета
- грузит темы через `TopicsController.loadTopicsForSubject`

### Topics

#### `lib/ui/screens/topics/topics_screen.dart`

Кнопки:

- tap по теме
- `Редактировать`
- `Удалить`

Что делает:

- список тем внутри предмета
- при создании и редактировании валидирует тему через AI

Связь:

- `TopicsController`
  -> `TopicsService`
  -> table `topics`
- AI-проверка:
  -> `AiTopicService`
  -> Gemini

#### `lib/ui/screens/topics/syllabus_import_screen.dart`

Кнопки:

- `Upload syllabus`
- `Extract topics`
- `Open`
- `Delete file`
- `Add selected topics`

Что делает:

- загружает `pdf/docx/txt/md/rtf`
- извлекает текст из файла
- отправляет текст в AI для получения тем
- дает выбрать темы для добавления

Связь:

- `SyllabusFileService`
  -> Supabase Storage bucket `syllabus-files`
  -> table `syllabus_files`
- `SyllabusTextExtractor`
  -> читает PDF/DOCX/TXT
- `AiSyllabusService`
  -> Gemini
- выбранные темы сохраняются в `topics`

#### `lib/ui/screens/topics/topic_screen.dart`

Кнопки:

- `Explain topic`
- `Start quiz`
- выбор difficulty перед quiz

Что делает:

- это главный action screen по теме
- отсюда пользователь идет либо в explain, либо в quiz
- проверяет лимит попыток по reminder

#### `lib/ui/screens/topics/topic_explain_screen.dart`

Кнопки:

- back
- `Refresh`

Что делает:

- получает AI-объяснение темы

Связь:

- `TopicExplainController`
  -> `AiExplainService`
  -> Gemini

#### `lib/ui/screens/topics/topic_quiz_screen.dart`

Кнопки:

- выбор ответа
- `Next`
- `Finish`
- `My mistakes`
- `Retry quiz`
- `Reminders` из snackbar action

Что делает:

- генерирует 5 вопросов через AI
- сохраняет попытку и ответы в Supabase
- после завершения создает автоматический reminder
- ошибки можно открыть и объяснить отдельно через AI

Связь:

- `TopicQuizController`
  -> `QuizService`
  -> Gemini
- сохранение результата:
  -> `QuizAttemptService`
  -> tables `quiz_attempts`, `quiz_attempt_answers`
- авто reminder:
  -> `RemindersController.createAutoReminder`
  -> table `reminders`
- объяснение ошибки:
  -> `AiQuizReviewService`
  -> Gemini

### Reminders

#### `lib/ui/screens/reminders/reminders_screen.dart`

Кнопки:

- фильтры `New / Today / Week / Month / History`
- `Add`
- `Edit`
- `Delete`
- tap `Open topic`

Что делает:

- показывает manual и auto reminders
- можно вручную создать reminder
- можно менять дату
- delete переводит reminder в history, а не просто стирает из UI

Связь:

- `RemindersController`
  -> `RemindersService`
  -> table `reminders`

### Results

#### `lib/ui/screens/results/results_screen.dart`

Кнопки:

- фильтры `New / Today / Week / Month / All`
- refresh pull-to-refresh

Что делает:

- показывает статистику по quiz attempts
- средний балл
- лучший результат
- прогресс по предметам
- history попыток

Связь:

- `ResultsController`
  -> `ResultsService`
  -> table `quiz_attempts`
  -> join с `subjects` и `topics`

### Profile

#### `lib/ui/screens/profile/profile_screen.dart`

Кнопки:

- `Edit profile`
- `Change avatar`
- `Settings`
- `Sign out`

Что делает:

- показывает профиль пользователя
- часть данных хранит в Supabase, часть локально
- аватар можно выбрать из gallery, по URL или preset

Связь:

- `ProfileService.getMyProfile()` -> table `profiles`
- `ProfileService.updateFullName()` -> Supabase Auth metadata + `profiles`
- локальные поля:
  - institution
  - learningGoal
  - bio
  - avatarPresetId
  - customAvatarPath
- локальное хранение через `SharedPreferences`

#### `lib/ui/screens/profile/settings_screen.dart`

Кнопки:

- выбор языка
- выбор темы
- switch notifications

Что делает:

- сохраняет настройки локально
- если пользователь авторизован, синхронизирует их в `profiles`

Связь:

- `SettingsController`
  -> `SettingsService`
  -> `SharedPreferences`
  -> table `profiles`

## 6. Главные controller-файлы

- `lib/controllers/auth/auth_controller.dart` -> login, signup, signout, password reset
- `lib/controllers/subjects/subjects_controller.dart` -> CRUD предметов
- `lib/controllers/topics/topics_controller.dart` -> CRUD тем
- `lib/controllers/topics/topic_explain_controller.dart` -> загрузка AI explanation
- `lib/controllers/topics/topic_quiz_controller.dart` -> состояние quiz
- `lib/controllers/reminders/reminders_controller.dart` -> reminders, auto-reminder logic
- `lib/controllers/results/results_controller.dart` -> загрузка статистики
- `lib/controllers/settings/settings_controller.dart` -> язык, тема, notifications

## 7. Главные service-файлы

### Supabase

- `lib/services/auth/auth_service.dart` -> Supabase Auth
- `lib/services/subjects/subjects_service.dart` -> `subjects`
- `lib/services/topics/topics_service.dart` -> `topics`
- `lib/services/reminders/reminders_service.dart` -> `reminders`
- `lib/services/results/results_service.dart` -> `quiz_attempts`
- `lib/services/quiz/quiz_attempt_service.dart` -> `quiz_attempts` + `quiz_attempt_answers`
- `lib/services/profile/profile_service.dart` -> `profiles` + local profile data
- `lib/services/settings/settings_service.dart` -> `profiles` + local settings
- `lib/services/syllabus/syllabus_file_service.dart` -> `syllabus_files` + storage

### AI / Gemini

- `lib/services/api/ai_api_service.dart` -> общий вызов Gemini
- `lib/services/ai/ai_subject_service.dart` -> проверка названия предмета
- `lib/services/ai/ai_topic_service.dart` -> проверка названия темы
- `lib/services/ai/ai_explain_service.dart` -> AI explanation
- `lib/services/quiz/quiz_service.dart` -> генерация quiz
- `lib/services/ai/ai_quiz_review_service.dart` -> объяснение ошибки
- `lib/services/ai/ai_syllabus_service.dart` -> извлечение тем из syllabus

### Файлы

- `lib/services/syllabus/syllabus_text_extractor.dart` -> вынимает текст из PDF/DOCX/TXT

## 8. Backend таблицы и что в них хранится

### `profiles`

- пользователь
- имя
- язык
- theme
- notifications
- role / plan / limits

### `subjects`

- предметы пользователя

### `topics`

- темы внутри предмета
- `source_type`: `manual` или `syllabus`
- `source_file_id`: если тема пришла из syllabus

### `syllabus_files`

- файл syllabus
- storage path
- extracted text
- topics json
- статус обработки

### `reminders`

- ручные и автоматические reminders
- дата
- статус
- результат последнего quiz
- attempts used / attempts left

### `quiz_attempts`

- одна завершенная попытка quiz
- difficulty
- score
- percent

### `quiz_attempt_answers`

- каждый ответ внутри одной попытки

## 9. Что хранится локально, а что на сервере

### Локально

- настройки интерфейса через `SharedPreferences`
- локальные profile поля
- путь к custom avatar

### На сервере

- auth
- profile sync
- subjects
- topics
- reminders
- quiz results
- syllabus metadata

### Через AI

- валидация названий
- explanation
- generation quiz
- extraction topics from syllabus
- mistake explanation

## 10. Важные лимиты в проекте

Сейчас в UI и backend заложено:

- максимум `3` предмета
- максимум `4` темы в одном предмете
- максимум `3` активных syllabus
- максимум `5` quiz attempts на цикл reminder

База тоже проверяет эти лимиты через SQL trigger, не только фронт.

## 11. Быстрые связи "какой экран -> какой backend"

- Login/Register -> Supabase Auth
- Subjects -> table `subjects`
- Topics -> table `topics`
- Syllabus import -> storage `syllabus-files` + table `syllabus_files`
- Explain topic -> Gemini
- Quiz -> Gemini + tables `quiz_attempts`, `quiz_attempt_answers`
- Auto reminder after quiz -> table `reminders`
- Results -> table `quiz_attempts`
- Settings/Profile -> `profiles` + `SharedPreferences`

## 12. Готовый prompt для Figma

```text
Сделай мобильный UI kit и набор экранов для Flutter-приложения AI Study App.

Контекст продукта:
Это учебное приложение, где пользователь регистрируется, создает предметы и темы, может загрузить syllabus, получить AI-объяснение темы, пройти quiz, автоматически получить reminder и смотреть результаты.

Нужны экраны:
1. Splash
2. Login
3. Register
4. Forgot password
5. Subjects
6. Subject details with topics list
7. Import syllabus
8. Topic action screen
9. Topic explanation
10. Topic quiz
11. Quiz result state
12. Reminders
13. Results dashboard
14. Profile
15. Settings

Навигация:
- bottom navigation на 4 вкладки: Subjects, Reminders, Results, Profile
- из Subjects открывается Subject details
- из Subject details открывается Topic screen
- из Topic screen переход в Explanation или Quiz

Обязательные UX-элементы:
- clean modern mobile design
- карточки предметов и тем
- bottom sheet для создания предмета и темы
- popup menu edit/delete
- экран загрузки syllabus с file card, extracted topics list и чекбоксами
- quiz screen с progress bar, вариантами ответов и кнопкой Next/Finish
- result card после quiz с percent, mistakes count и CTA на reminders
- reminders screen с фильтрами: New, Today, Week, Month, History
- results screen с dashboard: average score, best score, progress by subject, history list
- profile screen с avatar, edit profile, change avatar, settings, sign out
- settings screen с language, theme, notifications

Важно показать в макетах реальные действия кнопок:
- Add subject
- Edit subject
- Delete subject
- Add topic
- Edit topic
- Delete topic
- Upload syllabus
- Extract topics
- Add selected topics
- Explain topic
- Start quiz
- Retry quiz
- Show mistakes
- Add reminder
- Edit reminder date
- Delete reminder
- Edit profile
- Change avatar
- Change language/theme/notifications

Важно для handoff:
- подпиши для каждого экрана main CTA и secondary CTA
- подпиши состояния loading / empty / error / success
- подпиши, где данные приходят из backend, а где из AI
- укажи, какие компоненты должны быть reusable

Технический контекст для дизайна:
- frontend: Flutter
- backend: Supabase
- AI: Gemini
- локальные настройки: SharedPreferences

Сделай дизайн в светлой теме, современный, аккуратный, без лишнего перегруза, с понятной иерархией и готовый для передачи Flutter-разработчику.
```

## 13. Что читать команде в первую очередь

Если нужно быстро войти в проект, читать в таком порядке:

1. `lib/main.dart`
2. `lib/app.dart`
3. `lib/routes/app_router.dart`
4. `lib/ui/screens/subjects/subjects_screen.dart`
5. `lib/ui/screens/subjects/subject_details_screen.dart`
6. `lib/ui/screens/topics/topic_screen.dart`
7. `lib/ui/screens/topics/topic_quiz_screen.dart`
8. `lib/ui/screens/reminders/reminders_screen.dart`
9. `lib/ui/screens/results/results_screen.dart`
10. `supabase/bootstrap_new_project.sql`
