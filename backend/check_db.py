import sys
sys.path.append('.')
from database import SessionLocal
import models
from dotenv import load_dotenv

load_dotenv()
db = SessionLocal()
diaries = db.query(models.Diary).order_by(models.Diary.id.desc()).limit(5).all()
for d in diaries:
    print(f"ID: {d.id}, Mood: {d.mood}, Content: {d.content}, Date: {d.date}")
