import os
from pathlib import Path
from dotenv import load_dotenv

env_path = Path("c:/Users/Admin/Desktop/my_app/backend/.env")
load_dotenv(env_path)

import firebase_admin
from firebase_admin import credentials

path = os.getenv("FIREBASE_CREDENTIALS_PATH")
print(f"FIREBASE_CREDENTIALS_PATH: '{path}'")

try:
    cred = credentials.Certificate(path)
    firebase_admin.initialize_app(cred)
    print("Firebase Admin SDK initialized successfully.")
except Exception as e:
    print(f"Failed to initialize Firebase Admin SDK: {e}")
