from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime
import os
import logging
from dotenv import load_dotenv

# Ensure logs directory
os.makedirs("logs", exist_ok=True)
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s",
    handlers=[
        logging.FileHandler("logs/app.log", encoding="utf-8"),
        logging.StreamHandler()
    ]
)

load_dotenv()

# Database imports to create tables
from database import engine
import models

# Routers
from routers import users, diary, chat

# Create tables
models.Base.metadata.create_all(bind=engine)

app = FastAPI(title="心理健康助手 API", version="2.0")

# CORS setup - restrict to known frontend origins
# Update these URLs for production deployment
ALLOWED_ORIGINS = [
    "http://localhost:8080",      # Flutter web dev
    "http://127.0.0.1:8080",
    "http://localhost:3000",
    "http://10.0.2.2:8000",       # Android emulator
    "http://192.168.1.9:8080",    # LAN device
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["*"],
)

# Include routers
app.include_router(users.router, tags=["users"])
app.include_router(diary.router, tags=["diary"])
app.include_router(chat.router, tags=["chat"])

@app.get("/health")
def health_check():
    return {"status": "healthy", "timestamp": datetime.now().isoformat()}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)