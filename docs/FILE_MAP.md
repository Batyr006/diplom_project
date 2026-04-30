# FILE MAP

## 1. Назначение документа

Этот файл нужен как техническая карта проекта.

Его задача:

- показать, какие папки и файлы есть в проекте
- объяснить, за что отвечает каждый важный файл
- показать, как связаны фронтенд, Supabase, AI и локальное хранилище
- дать команде быстрый вход в кодовую базу

Важно:

- мониторинг в проект пока не подключен
- отдельного FastAPI backend сейчас нет
- текущий backend проекта построен на Supabase

## 2. Общая архитектура проекта

Проект построен как Flutter-приложение с разделением на слои:

```text
UI Screen
-> Controller
-> Service
-> Supabase / Gemini / SharedPreferences
```

Что это значит:

- `UI` показывает экран, кнопки и формы
- `Controller` хранит состояние экрана и управляет действиями
- `Service` работает с базой, AI, файлами или локальными настройками
- `Supabase` хранит данные и авторизацию
- `Gemini` генерирует объяснения, quiz и анализирует syllabus
- `SharedPreferences` хранит локальные настройки и часть локальных данных профиля

## 3. Корень проекта

### Папки в корне

#### `.dart_tool/`

- служебная папка Flutter/Dart
- вручную не редактируется

#### `.idea/`

- конфигурация IDE
- служебная папка

#### `android/`

- Android-часть проекта
- настройки манифеста, Gradle, launcher, deep links

#### `ios/`

- iOS-часть проекта
- Runner, plist, launch screen, app icons

#### `linux/`

- Linux desktop target

#### `macos/`

- macOS desktop target

#### `windows/`

- Windows desktop target

#### `web/`

- web target Flutter-приложения

#### `build/`

- сгенерированные файлы сборки
- вручную не редактируются

#### `docs/`

- документация проекта
- сюда входит этот файл `FILE_MAP.md`

#### `lib/`

- главная папка всего рабочего кода приложения

#### `supabase/`

- SQL backend-часть проекта
- таблицы, политики, триггеры, ограничения, storage

#### `test/`

- тесты проекта

#### `node_modules/`

- вспомогательные npm-пакеты
- по Flutter-логике проект на них не строится

### Файлы в корне

#### `pubspec.yaml`

Главный конфигурационный файл Flutter-проекта.

Что хранит:

- имя проекта
- версию
- зависимости
- dev зависимости
- flutter-конфигурацию

Ключевые зависимости:

- `go_router`
- `supabase_flutter`
- `provider`
- `google_generative_ai`
- `shared_preferences`
- `image_picker`
- `image_cropper`
- `path_provider`
- `file_picker`
- `archive`
- `syncfusion_flutter_pdf`
- `permission_handler`

#### `pubspec.lock`

- зафиксированные версии пакетов

#### `analysis_options.yaml`

- настройки анализа Dart/Flutter кода

#### `README.md`

- базовый readme проекта

#### `package.json` и `package-lock.json`

- вспомогательная npm-конфигурация
- к основной архитектуре Flutter не относятся

## 4. Документация

### `docs/FILE_MAP.md`

- этот файл
- полный разбор структуры проекта

### `docs/PROJECT_CONTEXT.md`

- контекст проекта
- идеи и общее описание

### `docs/PARTS_PLAN.md`

- план частей проекта

### `docs/конструктор.md`

- отдельный документ проекта на русском языке

### `docs/TEAM_FRONTEND_MAP.md`

- вспомогательный документ о frontend-структуре

## 5. Главная рабочая папка `lib/`

Папка `lib/` содержит весь основной код приложения.

Разделение внутри:

- `app.dart` и `main.dart` = запуск приложения
- `config/` = конфигурация
- `routes/` = маршруты
- `models/` = модели данных
- `controllers/` = state и логика
- `services/` = работа с backend, AI и локальным хранилищем
- `ui/` = экраны, тексты и виджеты

## 6. Запуск приложения

### `lib/main.dart`

Первый файл входа в приложение.

Что делает:

- вызывает `WidgetsFlutterBinding.ensureInitialized()`
- инициализирует Supabase через `Supabase.initialize(...)`
- запускает `AuthController.instance.init()`
- запускает `runApp(const MyApp())`

От чего зависит:

- `config/app_secrets.dart`
- `controllers/auth/auth_controller.dart`
- `app.dart`

Роль в проекте:

- точка старта всего приложения

### `lib/app.dart`

Главный класс приложения `MyApp`.

Что делает:

- подключает глобальные `Provider`
- создает `MaterialApp.router`
- подключает локализацию
- подключает light/dark/system theme
- подключает `AppRouter.router`

Какие controller регистрирует:

- `SubjectsController`
- `TopicsController`
- `RemindersController`
- `ResultsController`
- `SettingsController`

Роль в проекте:

- собирает приложение и подключает глобальные зависимости

## 7. Конфигурация

### `lib/config/app_secrets.dart`

Что хранит:

- `supabaseUrl`
- `supabaseAnonKey`
- `geminiApiKey`
- `geminiModel`

Роль в проекте:

- центральное место для ключей и настроек backend/AI

Как используется:

- `main.dart` берет отсюда Supabase URL и anon key
- `AiApiService` берет отсюда Gemini key и model

## 8. Навигация

### `lib/routes/routes.dart`

Файл с route-константами.

Что хранит:

- `splash`
- `login`
- `register`
- `forgotPassword`
- `resetPassword`
- `subjects`
- `reminders`
- `results`
- `profile`
- `settings`
- `topic`
- `topicExplain`
- `topicQuiz`
- `syllabusImport`

Роль:

- единое место для строк маршрутов

### `lib/routes/app_router.dart`

Главный роутер проекта на `go_router`.

Что делает:

- определяет стартовый экран `splash`
- следит за `AuthController`
- делает redirect в зависимости от auth state
- описывает все маршруты проекта

Логика redirect:

- пока auth не готов -> `SplashScreen`
- если включен password recovery -> `ResetPasswordScreen`
- если пользователь не вошел -> `LoginScreen`
- если вошел -> `SubjectsScreen`

Какие экраны подключает:

- auth экраны
- shell с нижним меню
- subjects
- details subject
- import syllabus
- topic
- explain
- quiz
- reminders
- results
- profile
- settings

Роль:

- центральная навигация всего приложения

## 9. Модели данных `lib/models/`

Эти файлы описывают структуру данных, которые ходят между UI, controllers, services и Supabase.

### `lib/models/app_language.dart`

Что хранит:

- список языков приложения
- locale
- code
- человекочитаемые названия

Используется:

- `SettingsController`
- `AppStrings`
- AI services для выбора языка ответа

### `lib/models/app_settings.dart`

Что хранит:

- язык
- theme mode
- notifications enabled

Используется:

- `SettingsService`
- `SettingsController`

### `lib/models/profile_local_data.dart`

Что хранит:

- institution
- learningGoal
- bio
- avatarPresetId
- customAvatarPath

Используется:

- `ProfileService`
- `ProfileScreen`

### `lib/models/subject.dart`

Что хранит:

- `id`
- `title`
- `createdAt`

Используется:

- subjects flow

### `lib/models/topic.dart`

Что хранит:

- `id`
- `subjectId`
- `title`
- `createdAt`

Используется:

- topics flow
- reminders open-topic flow

### `lib/models/topic_validation_result.dart`

Что хранит:

- decision
- normalized title
- reason
- suggestions

Используется:

- AI-проверка предметов и тем

### `lib/models/syllabus_topic_candidate.dart`

Что хранит:

- найденную тему
- note к теме

Используется:

- import syllabus flow

### `lib/models/syllabus_file_record.dart`

Что хранит:

- данные о загруженном syllabus
- статус обработки
- extracted text
- topics json

Используется:

- import syllabus screen
- `SyllabusFileService`

### `lib/models/question.dart`

Что хранит:

- `id`
- `text`
- `options`
- `correctIndex`

Используется:

- quiz flow

### `lib/models/quiz_difficulty.dart`

Что хранит:

- уровни сложности quiz:
  - easy
  - normal
  - hard
  - expert

Используется:

- `TopicScreen`
- `TopicQuizScreen`
- `QuizService`

### `lib/models/quiz_mistake.dart`

Что хранит:

- вопрос
- номер вопроса
- выбранный неправильный ответ

Используется:

- разбор ошибок после quiz

### `lib/models/quiz_attempt_record.dart`

Что хранит:

- subject
- topic
- difficulty
- total questions
- correct answers
- percent
- createdAt

Используется:

- results screen

### `lib/models/reminder_item.dart`

Что хранит:

- данные reminder
- дату
- sourceType
- status
- outcome
- attempts
- lastQuizPercent

Используется:

- reminders screen
- auto reminder flow

## 10. Контроллеры `lib/controllers/`

Контроллеры отвечают за состояние и логику между UI и services.

### `lib/controllers/auth/auth_controller.dart`

Главный auth controller проекта.

Что умеет:

- `init`
- `signIn`
- `signUp`
- `signOut`
- `resendConfirmationEmail`
- `sendPasswordResetEmail`
- `updatePassword`
- `cancelPasswordRecovery`

Что хранит:

- `isReady`
- `isLoading`
- `isAuthenticated`
- `isPasswordRecovery`
- `session`
- `user`
- `error`

С чем связан:

- `AuthService`
- `AppRouter`
- auth screens

### `lib/controllers/subjects/subjects_controller.dart`

Что делает:

- грузит список предметов
- добавляет предмет
- редактирует предмет
- удаляет предмет
- проверяет лимит предметов
- проверяет дубликаты

С чем связан:

- `SubjectsService`
- `SubjectsScreen`
- `SubjectDetailsScreen`

### `lib/controllers/topics/topics_controller.dart`

Что делает:

- грузит темы конкретного предмета
- добавляет тему
- редактирует тему
- удаляет тему
- проверяет лимит тем
- проверяет дубликаты тем

С чем связан:

- `TopicsService`
- `TopicsScreen`
- `SubjectDetailsScreen`
- `SyllabusImportScreen`

### `lib/controllers/topics/topic_explain_controller.dart`

Что делает:

- грузит AI explanation по теме
- хранит loading/error/explanation

С чем связан:

- `AiExplainService`
- `TopicExplainScreen`

### `lib/controllers/topics/topic_quiz_controller.dart`

Что делает:

- запускает quiz
- хранит вопросы
- хранит ответы пользователя
- считает правильные ответы
- определяет завершен ли тест
- формирует список ошибок

С чем связан:

- `QuizService`
- `TopicQuizScreen`

### `lib/controllers/reminders/reminders_controller.dart`

Что делает:

- грузит reminders
- создает auto reminder после quiz
- создает manual reminder
- редактирует дату reminder
- переводит reminder в deleted/history
- ограничивает число попыток quiz по теме

С чем связан:

- `RemindersService`
- `RemindersScreen`
- `TopicScreen`
- `TopicQuizScreen`

### `lib/controllers/results/results_controller.dart`

Что делает:

- загружает результаты quiz
- хранит список попыток

С чем связан:

- `ResultsService`
- `ResultsScreen`

### `lib/controllers/settings/settings_controller.dart`

Что делает:

- загружает настройки
- меняет язык
- меняет тему
- меняет notifications

С чем связан:

- `SettingsService`
- `AppStrings`
- почти все экраны

## 11. Сервисы `lib/services/`

Сервисы выполняют всю работу с базой данных, AI, локальными настройками и файлами.

### `lib/services/api/supabase_client.dart`

Что делает:

- возвращает клиент Supabase

Используется:

- почти всеми Supabase services

### `lib/services/api/ai_api_service.dart`

Что делает:

- создает `GenerativeModel`
- отправляет prompt в Gemini
- получает text response

Используется:

- `AiExplainService`
- `AiSubjectService`
- `AiTopicService`
- `AiSyllabusService`
- `AiQuizReviewService`
- `QuizService`

### `lib/services/auth/auth_config.dart`

Что делает:

- хранит redirect URL для auth callback

Используется:

- `AuthService`

### `lib/services/auth/auth_error_formatter.dart`

Что делает:

- преобразует ошибки auth в более понятный текст

Используется:

- login/register/forgot/reset screens

### `lib/services/auth/auth_flow_exception.dart`

Что делает:

- отдельный exception для auth flow

### `lib/services/auth/auth_service.dart`

Что делает:

- `signUp`
- `signIn`
- `signOut`
- resend confirmation
- password reset
- update password

Backend:

- Supabase Auth

### `lib/services/subjects/subjects_service.dart`

Что делает:

- читает предметы пользователя
- создает предмет
- обновляет предмет
- удаляет предмет

Backend:

- table `subjects`

### `lib/services/topics/topics_service.dart`

Что делает:

- читает темы по предмету
- создает тему
- обновляет тему
- удаляет тему

Backend:

- table `topics`

### `lib/services/results/results_service.dart`

Что делает:

- читает quiz attempts
- подтягивает subject title и topic title

Backend:

- table `quiz_attempts`
- join с `subjects`
- join с `topics`

### `lib/services/reminders/reminders_service.dart`

Что делает:

- читает reminders
- создает reminder
- обновляет reminder

Backend:

- table `reminders`

### `lib/services/profile/profile_service.dart`

Что делает:

- создает профиль пользователя при необходимости
- читает профиль
- обновляет full name
- читает локальные profile данные
- сохраняет локальные profile данные

Backend:

- `profiles`
- часть данных идет через `auth.users` metadata

Локально:

- `SharedPreferences`

### `lib/services/settings/settings_service.dart`

Что делает:

- загружает настройки сначала локально
- потом пытается синхронизировать с `profiles`
- сохраняет настройки локально и в backend

Backend:

- `profiles`

Локально:

- `SharedPreferences`

### `lib/services/quiz/quiz_service.dart`

Что делает:

- генерирует quiz через AI
- ожидает JSON
- достает 5 вопросов

Backend:

- прямого Supabase backend нет
- идет запрос в Gemini

### `lib/services/quiz/quiz_attempt_service.dart`

Что делает:

- создает запись попытки quiz
- создает все ответы quiz

Backend:

- table `quiz_attempts`
- table `quiz_attempt_answers`

### `lib/services/syllabus/syllabus_text_extractor.dart`

Что делает:

- читает текст из:
  - txt
  - md
  - rtf
  - docx
  - pdf

Используется:

- `SyllabusFileService`

### `lib/services/syllabus/syllabus_file_service.dart`

Что делает:

- загружает файл syllabus в Supabase Storage
- создает запись в `syllabus_files`
- извлекает текст
- вызывает AI extraction
- сохраняет topics и extracted text
- удаляет syllabus
- при необходимости удаляет связанные imported topics

Backend:

- storage bucket `syllabus-files`
- table `syllabus_files`
- table `topics`

### `lib/services/ai/ai_subject_service.dart`

Что делает:

- валидирует название предмета через AI
- возвращает решение:
  - valid
  - suggest
  - invalid

### `lib/services/ai/ai_topic_service.dart`

Что делает:

- валидирует название темы через AI
- возвращает решение:
  - valid
  - suggest
  - invalid

### `lib/services/ai/ai_explain_service.dart`

Что делает:

- отправляет prompt в AI
- получает объяснение темы

### `lib/services/ai/ai_syllabus_service.dart`

Что делает:

- получает syllabus text
- просит AI извлечь темы
- возвращает список тем

### `lib/services/ai/ai_quiz_review_service.dart`

Что делает:

- просит AI объяснить ошибку пользователя в quiz

## 12. UI текст и локализация

### `lib/ui/text/app_strings.dart`

Что делает:

- хранит словари локализованных строк
- поддерживает:
  - russian
  - kazakh
  - english
- возвращает строки по ключу
- умеет отдавать label для темы

Роль:

- единый источник текстов UI

## 13. Экраны `lib/ui/screens/`

Ниже идет разбор каждого рабочего экрана.

### 13.1 Splash

#### `lib/ui/screens/splash/splash_screen.dart`

Что делает:

- показывает `CircularProgressIndicator`
- используется пока не определено состояние auth

Кнопок нет.

### 13.2 Shell

#### `lib/ui/screens/shell/bottom_shell.dart`

Что делает:

- показывает нижнее меню
- по route определяет активную вкладку

Кнопки:

- `Subjects`
- `Reminders`
- `Results`
- `Profile`

Навигация:

- вкладки переключают route через `context.go(...)`

### 13.3 Auth

#### `lib/ui/screens/auth/auth_shell.dart`

Общий layout для auth экранов.

Используется:

- login
- register
- forgot password
- reset password

#### `lib/ui/screens/auth/login_screen.dart`

Что показывает:

- email
- password
- language chips
- кнопку входа

Кнопки:

- `Войти`
- `Забыли пароль?`
- переход на `Регистрация`

Что делает:

- валидирует форму
- вызывает `AuthController.signIn`
- после входа грузит:
  - settings
  - subjects
  - reminders
  - results
- переводит пользователя на `subjects`

Связь:

- `LoginScreen`
  -> `AuthController`
  -> `AuthService`
  -> Supabase Auth

#### `lib/ui/screens/auth/register_screen.dart`

Что показывает:

- full name
- email
- password
- confirm password
- language chips

Кнопки:

- `Регистрация`
- переход на `Войти`

Что делает:

- вызывает `AuthController.signUp`
- отправляет `full_name` и `language_code`
- после email confirmation предлагает login

Связь:

- `RegisterScreen`
  -> `AuthController`
  -> `AuthService`
  -> Supabase Auth
  -> trigger создает запись в `profiles`

#### `lib/ui/screens/auth/forgot_password_screen.dart`

Что показывает:

- поле email

Кнопки:

- `Отправить ссылку`
- `Назад ко входу`

Что делает:

- вызывает `sendPasswordResetEmail`

#### `lib/ui/screens/auth/reset_password_screen.dart`

Что показывает:

- новый password
- confirm password

Кнопки:

- `Обновить пароль`
- `Отмена`

Что делает:

- обновляет пароль через auth
- завершает password recovery flow

### 13.4 Subjects

#### `lib/ui/screens/subjects/subjects_screen.dart`

Что показывает:

- header
- summary
- список предметов
- FAB добавления

Кнопки:

- `Добавить предмет`
- `Edit`
- `Delete`
- tap по предмету

Что делает:

- грузит subjects
- открывает bottom sheet создания предмета
- перед сохранением проверяет название через AI
- открывает detail screen предмета

Связь:

- `SubjectsScreen`
  -> `SubjectsController`
  -> `SubjectsService`
  -> Supabase table `subjects`

AI:

- `AiSubjectService`
  -> Gemini

#### `lib/ui/screens/subjects/subject_details_screen.dart`

Что показывает:

- карточку предмета
- счетчик тем
- список тем

Кнопки:

- `Добавить тему`
- `Upload syllabus`
- FAB `Новая тема`

Что делает:

- грузит темы предмета
- открывает `TopicsScreen`
- переходит в import syllabus flow

### 13.5 Topics

#### `lib/ui/screens/topics/topics_screen.dart`

Что показывает:

- список тем предмета

Кнопки:

- tap на тему
- `Edit`
- `Delete`

Что делает:

- открывает `TopicScreen`
- создает и редактирует темы
- валидирует название темы через AI

Связь:

- `TopicsController`
  -> `TopicsService`
  -> table `topics`

AI:

- `AiTopicService`

#### `lib/ui/screens/topics/syllabus_import_screen.dart`

Что показывает:

- header предмета
- поле syllabus text
- список загруженных syllabus
- список найденных AI topics

Кнопки:

- `Upload syllabus`
- `Extract topics`
- `Open`
- `Delete file`
- `Add selected topics`

Что делает:

- позволяет выбрать файл
- сохраняет файл в storage
- извлекает текст
- отправляет текст в AI
- получает темы
- позволяет выбрать темы
- добавляет их в `topics`

Связь:

- `SyllabusFileService`
- `SyllabusTextExtractor`
- `AiSyllabusService`
- Supabase Storage
- table `syllabus_files`
- table `topics`

#### `lib/ui/screens/topics/topic_screen.dart`

Что показывает:

- hero card темы
- действие explain
- действие quiz

Кнопки:

- back
- `Explain topic`
- `Start quiz`

Что делает:

- выбирает следующий сценарий работы с темой
- проверяет лимит quiz attempts через reminders
- перед quiz открывает выбор difficulty

#### `lib/ui/screens/topics/topic_explain_screen.dart`

Что показывает:

- AI explanation

Кнопки:

- back
- `Refresh`

Что делает:

- после открытия автоматически загружает explanation

Связь:

- `TopicExplainController`
  -> `AiExplainService`
  -> Gemini

#### `lib/ui/screens/topics/topic_quiz_screen.dart`

Что показывает:

- quiz hero
- вопросы и варианты
- progress
- final result
- mistakes sheet

Кнопки:

- ответы
- `Next`
- `Finish`
- `My mistakes`
- `Retry quiz`
- snackbar action `Reminders`

Что делает:

- генерирует quiz через AI
- проводит пользователя по 5 вопросам
- считает результат
- сохраняет result в backend
- сохраняет ответы по вопросам
- создает auto reminder
- обновляет results
- позволяет открыть AI explanation ошибок

Связь:

- `TopicQuizController`
  -> `QuizService`
  -> Gemini

Сохранение:

- `QuizAttemptService`
  -> `quiz_attempts`
  -> `quiz_attempt_answers`

Auto reminder:

- `RemindersController.createAutoReminder`
  -> `reminders`

Mistake explanation:

- `AiQuizReviewService`

### 13.6 Reminders

#### `lib/ui/screens/reminders/reminders_screen.dart`

Что показывает:

- reminders list
- preset filters
- subject filter

Кнопки:

- `New`
- `Today`
- `Week`
- `Month`
- `History`
- `Add`
- `Edit`
- `Delete`
- tap по reminder

Что делает:

- показывает и manual, и auto reminders
- создает ручной reminder
- меняет дату reminder
- переводит reminder в history
- если reminder связан с topic, открывает topic screen

Связь:

- `RemindersController`
  -> `RemindersService`
  -> `reminders`

### 13.7 Results

#### `lib/ui/screens/results/results_screen.dart`

Что показывает:

- average score
- best score
- прогресс по предметам
- сильные темы
- слабые темы
- историю quiz attempts

Кнопки:

- `New`
- `Today`
- `Week`
- `Month`
- `All`
- pull-to-refresh

Что делает:

- читает attempts
- фильтрует их
- строит dashboard summary

Связь:

- `ResultsController`
  -> `ResultsService`
  -> `quiz_attempts`

### 13.8 Profile

#### `lib/ui/screens/profile/profile_screen.dart`

Что показывает:

- avatar
- имя
- study profile
- current settings summary

Кнопки:

- `Edit profile`
- `Change avatar`
- `Settings`
- `Sign out`

Что делает:

- читает профиль из backend
- читает local profile data
- редактирует имя
- меняет avatar
- сохраняет local profile fields
- выполняет sign out

Avatar сценарии:

- preset
- gallery image
- image crop
- photo link
- remove photo

Связь:

- `ProfileService`
  -> `profiles`
  -> `SharedPreferences`

#### `lib/ui/screens/profile/settings_screen.dart`

Что показывает:

- выбор языка
- выбор темы
- switch notifications

Кнопки:

- radio language
- radio theme
- switch notifications

Что делает:

- меняет локальные настройки
- синхронизирует их с `profiles`, если пользователь вошел

Связь:

- `SettingsController`
  -> `SettingsService`
  -> `profiles`
  -> `SharedPreferences`

## 14. Виджеты `lib/ui/widgets/`

### `lib/ui/widgets/subjects/subject_card.dart`

Что делает:

- отображает одну карточку предмета

Что показывает:

- иконку/аватар предмета
- название предмета
- дату создания

Кнопки:

- tap по карточке
- popup menu:
  - `Edit`
  - `Delete`

## 15. Backend папка `supabase/`

Эта папка отвечает за backend-схему проекта.

### `supabase/bootstrap_new_project.sql`

Главный SQL-файл проекта.

Что создает:

- `profiles`
- `subjects`
- `syllabus_files`
- `topics`
- `reminders`
- `quiz_attempts`
- `quiz_attempt_answers`

Что еще создает:

- индексы
- trigger создания profile
- plan defaults
- RLS policies
- storage bucket `syllabus-files`
- storage policies

### `supabase/migrations/20260401_add_profile_settings.sql`

Что добавляет:

- `language_code`
- `theme_mode`
- `notifications_enabled`

в таблицу `profiles`

### `supabase/migrations/20260401_profile_language_plan_guardrails.sql`

Что добавляет:

- role
- plan
- subscription status
- лимиты по предметам, темам, syllabus и quiz attempts

Что еще делает:

- trigger-ограничения на уровне БД

### `supabase/migrations/20260401_user_data_isolation_guards.sql`

Что делает:

- усиливает изоляцию данных пользователей
- включает и усиливает RLS policies

## 16. Таблицы backend и их роль

### `profiles`

Хранит:

- данные профиля
- language
- theme
- notifications
- роль
- план
- лимиты

Связь:

- `auth.users`

### `subjects`

Хранит:

- предметы пользователя

### `topics`

Хранит:

- темы внутри предмета
- источник создания темы

### `syllabus_files`

Хранит:

- сведения о загруженном syllabus
- extracted text
- найденные AI topics

### `reminders`

Хранит:

- manual и auto reminders
- due date
- result последнего quiz
- attempts info

### `quiz_attempts`

Хранит:

- итог одной попытки quiz

### `quiz_attempt_answers`

Хранит:

- ответы по каждому вопросу quiz

## 17. Потоки данных

### Поток входа в приложение

```text
main.dart
-> Supabase.initialize
-> AuthController.init
-> AppRouter
-> Login / Subjects
```

### Поток предметов

```text
SubjectsScreen
-> SubjectsController
-> SubjectsService
-> Supabase table subjects
```

### Поток тем

```text
TopicsScreen
-> TopicsController
-> TopicsService
-> Supabase table topics
```

### Поток AI-объяснения

```text
TopicExplainScreen
-> TopicExplainController
-> AiExplainService
-> AiApiService
-> Gemini
```

### Поток quiz

```text
TopicQuizScreen
-> TopicQuizController
-> QuizService
-> Gemini
-> QuizAttemptService
-> Supabase tables quiz_attempts + quiz_attempt_answers
```

### Поток auto reminder

```text
TopicQuizScreen
-> RemindersController.createAutoReminder
-> RemindersService
-> Supabase table reminders
```

### Поток syllabus import

```text
SyllabusImportScreen
-> SyllabusFileService
-> Supabase Storage
-> SyllabusTextExtractor
-> AiSyllabusService
-> Gemini
-> TopicsController.addTopic
-> table topics
```

### Поток настроек

```text
SettingsScreen
-> SettingsController
-> SettingsService
-> SharedPreferences
-> profiles
```

## 18. Что хранится локально

Через `SharedPreferences` сейчас хранятся:

- language
- theme mode
- notifications enabled
- institution
- learning goal
- bio
- avatar preset
- custom avatar path

## 19. Что пока не подключено

На текущий момент в проекте пока нет отдельного подключенного раздела:

- мониторинг
- analytics
- crash reporting
- observability dashboard

Значит в этой версии карты проекта мониторинг отдельно не описывается.

## 20. Android / iOS / desktop / web

### `android/`

Назначение:

- Android target проекта

Важные элементы:

- `AndroidManifest.xml`
- launcher icons
- deep link scheme `myapp://auth-callback`
- Gradle конфигурация

### `ios/`

Назначение:

- iOS target проекта

Важные элементы:

- `Info.plist`
- `AppDelegate.swift`
- storyboard
- icons

### `linux/`, `macos/`, `windows/`

Назначение:

- desktop targets проекта

Большинство файлов там платформенные и служебные.

### `web/`

Назначение:

- web target Flutter-приложения

Важные файлы:

- `web/index.html`
- `web/manifest.json`

## 21. Тесты

### `test/widget_test.dart`

Что это:

- стандартный Flutter test

Состояние:

- это шаблонный тест
- он не отражает реальную текущую архитектуру проекта

## 22. Быстрый порядок изучения проекта

Если новому человеку нужно понять проект быстро, читать в таком порядке:

1. `lib/main.dart`
2. `lib/app.dart`
3. `lib/routes/routes.dart`
4. `lib/routes/app_router.dart`
5. `lib/controllers/auth/auth_controller.dart`
6. `lib/ui/screens/auth/login_screen.dart`
7. `lib/ui/screens/subjects/subjects_screen.dart`
8. `lib/ui/screens/subjects/subject_details_screen.dart`
9. `lib/ui/screens/topics/topics_screen.dart`
10. `lib/ui/screens/topics/topic_screen.dart`
11. `lib/ui/screens/topics/topic_explain_screen.dart`
12. `lib/ui/screens/topics/topic_quiz_screen.dart`
13. `lib/ui/screens/topics/syllabus_import_screen.dart`
14. `lib/ui/screens/reminders/reminders_screen.dart`
15. `lib/ui/screens/results/results_screen.dart`
16. `lib/ui/screens/profile/profile_screen.dart`
17. `lib/ui/screens/profile/settings_screen.dart`
18. `lib/services/*`
19. `supabase/bootstrap_new_project.sql`

## 23. Краткий итог

Сейчас проект состоит из:

- Flutter frontend
- Provider controllers
- GoRouter navigation
- Supabase Auth
- Supabase Database
- Supabase Storage
- Gemini AI integration
- SharedPreferences local storage

Главные пользовательские сценарии уже покрыты:

- auth
- subjects
- topics
- syllabus import
- topic explain
- quiz
- auto reminders
- results
- profile
- settings

Главная связка проекта:

```text
Flutter UI
-> Controllers
-> Services
-> Supabase / Gemini / SharedPreferences
```
