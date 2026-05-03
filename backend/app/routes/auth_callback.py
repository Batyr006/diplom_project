from fastapi import APIRouter
from fastapi.responses import HTMLResponse


router = APIRouter(tags=["auth-callback"])


@router.get("/auth/callback", response_class=HTMLResponse)
def auth_callback() -> str:
    return """
<!doctype html>
<html lang="ru">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>AI Study Auth</title>
    <style>
      :root {
        color-scheme: light;
        --bg: #f7f7fc;
        --card: #ffffff;
        --text: #171a22;
        --muted: #667085;
        --primary: #6c63ff;
        --secondary: #b04cff;
        --border: #e7eaf4;
      }
      * { box-sizing: border-box; }
      body {
        margin: 0;
        min-height: 100vh;
        display: grid;
        place-items: center;
        padding: 24px;
        background:
          radial-gradient(circle at top right, rgba(108, 99, 255, 0.18), transparent 32%),
          radial-gradient(circle at bottom left, rgba(176, 76, 255, 0.10), transparent 28%),
          var(--bg);
        font-family: Arial, sans-serif;
        color: var(--text);
      }
      .card {
        width: min(100%, 520px);
        background: var(--card);
        border: 1px solid var(--border);
        border-radius: 28px;
        padding: 28px;
        box-shadow: 0 18px 40px rgba(14, 26, 51, 0.10);
      }
      .badge {
        width: 56px;
        height: 56px;
        display: grid;
        place-items: center;
        border-radius: 18px;
        background: linear-gradient(90deg, var(--primary), var(--secondary));
        color: white;
        font-size: 28px;
        font-weight: 700;
      }
      h1 {
        margin: 18px 0 10px;
        font-size: 30px;
        line-height: 1.1;
      }
      p {
        margin: 0 0 14px;
        color: var(--muted);
        font-size: 16px;
        line-height: 1.5;
      }
      .hint {
        margin-top: 18px;
        padding: 16px 18px;
        border-radius: 18px;
        background: #f5f3ff;
        color: var(--text);
      }
      strong { color: var(--text); }
    </style>
    <script>
      window.onload = function() {
        var hash = window.location.hash.substring(1);
        if (!hash) return;
        
        var params = new URLSearchParams(hash);
        var type = params.get('type');
        
        var title = document.getElementById('main-title');
        var desc = document.getElementById('main-desc');
        var actionBtn = document.getElementById('action-btn');

        if (type === 'recovery') {
          title.innerText = 'Сброс пароля';
          desc.innerHTML = 'Мы перенаправляем вас в приложение для смены пароля.';
          actionBtn.href = 'myapp://reset-password#' + hash;
          actionBtn.innerText = 'Сменить пароль в приложении';
          window.location.href = 'myapp://reset-password#' + hash;
        } else {
          actionBtn.href = 'myapp://auth-callback#' + hash;
          window.location.href = 'myapp://auth-callback#' + hash;
        }
      };
    </script>
    <style>
      .btn {
        display: inline-block;
        margin-top: 24px;
        padding: 14px 28px;
        background: linear-gradient(90deg, var(--primary), var(--secondary));
        color: white;
        text-decoration: none;
        border-radius: 14px;
        font-weight: 600;
        box-shadow: 0 4px 15px rgba(108, 99, 255, 0.3);
        transition: transform 0.2s;
      }
      .btn:hover { transform: translateY(-2px); }
    </style>
  </head>
  <body>
    <main class="card">
      <div class="badge">AI</div>
      <h1 id="main-title">Подтверждение прошло</h1>
      <p id="main-desc">
        Если вы открыли ссылку из письма, то подтверждение email уже обработано.
      </p>
      <p>
        Вернитесь в приложение <strong>AI Study</strong> и выполните вход ещё раз.
      </p>
      <a id="action-btn" href="myapp://auth-callback" class="btn">Открыть приложение</a>
      <div class="hint">
        Если вы открывали ссылку для сброса пароля на Windows, текущая desktop-сборка
        ещё не применяет recovery callback автоматически. Нажмите на кнопку выше 
        или просто откройте приложение.
      </div>
    </main>
  </body>
</html>
"""
