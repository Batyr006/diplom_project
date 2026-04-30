Проверил локально Supabase SQL, Flutter services и FastAPI backend. Код не менял.

\*\*Что уже есть\*\*  
Есть нормальная база для MVP: auth через Supabase, SMTP для auth-писем, таблицы \`profiles\`, \`subjects\`, \`topics\`, \`syllabus\_files\`, \`reminders\`, \`quiz\_attempts\`, \`quiz\_attempt\_answers\`, RLS, storage buckets \`syllabus-files\` и \`profile-avatars\`, backend API, AI explain/quiz/syllabus, результаты и профиль.

\*\*Главное, чего не хватает для MVP\*\*  
1\. \*\*Password reset сейчас не закончен.\*\*    
   SMTP может отправить письмо, но recovery callback не возвращает токен в Flutter. В коде \`isPasswordRecovery\` никогда не становится \`true\`, а \`/reset-password\` требует уже активную сессию. Это надо закрыть перед MVP.    
   Файлы: \[auth\_controller.dart\](c:/Users/Admin/Desktop/my\_app/lib/controllers/auth/auth\_controller.dart:14), \[auth\_callback.py\](c:/Users/Admin/Desktop/my\_app/backend/app/routes/auth\_callback.py:87)

2\. \*\*Нотификации/SMTP reminders не реализованы.\*\*    
   Напоминания сохраняются в БД и показываются внутри приложения, но email/push по расписанию не отправляются. Подключенный SMTP Supabase сейчас полезен для регистрации/сброса пароля, не для учебных reminder-писем. Для MVP надо решить: либо оставить “напоминания только внутри приложения”, либо добавить cron/job для email.

3\. \*\*Новые таблицы \`topic\_progress\` и \`study\_events\` созданы, но runtime их не пишет.\*\*    
   Значит прогресс “изучал/прошёл/открыл объяснение” и event analytics пока фактически отсутствуют. Для MVP можно либо убрать из обещаний, либо добавить запись событий после explain/quiz/syllabus.    
   SQL: \[20260426\_add\_full\_app\_schema.sql\](c:/Users/Admin/Desktop/my\_app/supabase/migrations/20260426\_add\_full\_app\_schema.sql:63)

4\. \*\*Есть конфликт ролей admin.\*\*    
   В БД роль называется \`superadmin\`, а backend/frontend проверяют \`superuser\`. Из-за этого супер-админка будет ломаться или не пускать нужного пользователя.    
   Файлы: \[auth.py\](c:/Users/Admin/Desktop/my\_app/backend/app/core/auth.py:47), \[admin.py\](c:/Users/Admin/Desktop/my\_app/backend/app/routes/admin.py:95), \[20260401\_profile\_language\_plan\_guardrails.sql\](c:/Users/Admin/Desktop/my\_app/supabase/migrations/20260401\_profile\_language\_plan\_guardrails.sql:5)

5\. \*\*Admin stats по темам сломан.\*\*    
   В \`topics\` нет \`user\_id\`, но admin endpoint считает темы через \`.eq("user\_id", target\_user\_id)\`. Надо считать через join/subject ids.    
   Файл: \[admin.py\](c:/Users/Admin/Desktop/my\_app/backend/app/routes/admin.py:63)

6\. \*\*Bootstrap SQL и migrations не полностью совпадают.\*\*    
   В migrations есть лимит-триггеры для subjects/topics/syllabus/reminders, но в \`bootstrap\_new\_project.sql\` я их не увидел. Если ты запускал только bootstrap, часть guardrails может отсутствовать.    
   Триггеры есть тут: \[20260401\_profile\_language\_plan\_guardrails.sql\](c:/Users/Admin/Desktop/my\_app/supabase/migrations/20260401\_profile\_language\_plan\_guardrails.sql:166)

7\. \*\*Avatar storage подготовлен, но приложение хранит аватар локальным путём.\*\*    
   Bucket \`profile-avatars\` есть, но upload/download аватаров через Supabase backend не реализован. Для MVP можно оставить дефолтные аватары или сделать нормальную загрузку.

8\. \*\*Тестов мало.\*\*    
   Есть только Flutter widget tests. Backend API, auth flow, RLS/SQL и syllabus processing автотестами не закрыты. Backend Python компилируется, но \`flutter analyze\` и \`dart analyze\` у меня зависли на таймауте.

\*\*MVP-чеклист по приоритету\*\*  
1\. Починить email confirmation/password reset flow.    
2\. Выбрать модель напоминаний: in-app only или email через SMTP \+ scheduler.    
3\. Исправить \`superadmin/superuser\` везде к одному названию.    
4\. Исправить admin stats для \`topics\`.    
5\. Синхронизировать \`bootstrap\_new\_project.sql\` с migrations.    
6\. Добавить минимальные events/progress или убрать это из MVP-обещаний.    
7\. Прогнать ручной end-to-end сценарий: register \-\> confirm email \-\> login \-\> subject \-\> topic \-\> explain \-\> quiz \-\> reminder \-\> results \-\> logout/login.    
8\. Добавить 5-7 smoke tests backend для auth, subjects, syllabus, quiz submit, reminders, results.

Если коротко: база уже близко к MVP, но перед показом обязательно надо закрыть auth recovery, роли admin и финальный сценарий напоминаний.  
