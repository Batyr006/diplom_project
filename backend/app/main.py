from app.routes.auth import router as auth_router
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

from app.core.scheduler import start_scheduler, scheduler

from app.core.config import settings
from app.routes.ai import router as ai_router
from app.routes.auth_callback import router as auth_callback_router
from app.routes.health import router as health_router
from app.routes import admin
from app.routes.profile import router as profile_router
from app.routes.quiz import router as quiz_router
from app.routes.reminders import router as reminders_router
from app.routes.results import router as results_router
from app.routes.settings import router as settings_router
from app.routes.subjects import router as subjects_router
from app.routes.syllabus import router as syllabus_router
from app.routes.topics import router as topics_router


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: Start background scheduler
    start_scheduler()
    yield
    # Shutdown: Stop scheduler
    if scheduler.running:
        scheduler.shutdown()

app = FastAPI(title=settings.app_name, lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health_router)
app.include_router(auth_callback_router)
app.include_router(auth_router)
app.include_router(ai_router)
app.include_router(profile_router)
app.include_router(admin.router)
app.include_router(quiz_router)
app.include_router(reminders_router)
app.include_router(results_router)
app.include_router(settings_router)
app.include_router(subjects_router)
app.include_router(syllabus_router)
app.include_router(topics_router)

