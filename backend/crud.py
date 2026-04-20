from sqlalchemy.orm import Session
import models, schemas
from datetime import datetime, timezone

# User operations
def get_user_by_firebase_uid(db: Session, firebase_uid: str):
    return db.query(models.User).filter(models.User.firebase_uid == firebase_uid).first()

def create_user(db: Session, user: schemas.UserCreate):
    db_user = models.User(
        firebase_uid=user.firebase_uid,
        email=user.email,
        name=user.name
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user

# Diary operations
def get_user_diaries(db: Session, user_id: int, skip: int = 0, limit: int = 100):
    return db.query(models.Diary).filter(models.Diary.user_id == user_id).offset(skip).limit(limit).all()

def create_user_diary(db: Session, diary: schemas.DiaryCreate, user_id: int):
    db_diary = models.Diary(**diary.dict(), user_id=user_id)
    db.add(db_diary)
    db.commit()
    db.refresh(db_diary)
    return db_diary

def delete_diary(db: Session, diary_id: int, user_id: int):
    db_diary = db.query(models.Diary).filter(models.Diary.id == diary_id, models.Diary.user_id == user_id).first()
    if db_diary:
        db.delete(db_diary)
        db.commit()
    return db_diary

def update_user_diary(db: Session, diary_id: int, diary_update: schemas.DiaryCreate, user_id: int):
    db_diary = db.query(models.Diary).filter(models.Diary.id == diary_id, models.Diary.user_id == user_id).first()
    if db_diary:
        db_diary.title = diary_update.title
        db_diary.content = diary_update.content
        db_diary.mood = diary_update.mood
        db_diary.date = diary_update.date
        from datetime import datetime
        db_diary.updated_at = datetime.now(timezone.utc)
        db.commit()
        db.refresh(db_diary)
    return db_diary

# Chat operations
def create_chat_session(db: Session, user_id: int, session_date: datetime):
    db_session = models.ChatSession(user_id=user_id, session_date=session_date)
    db.add(db_session)
    db.commit()
    db.refresh(db_session)
    return db_session

def get_today_session(db: Session, user_id: int, session_date: datetime):
    return db.query(models.ChatSession).filter(
        models.ChatSession.user_id == user_id,
        models.ChatSession.session_date == session_date
    ).first()

def add_chat_message(db: Session, session_id: int, message: schemas.ChatMessageCreate):
    # Update session stats
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id).first()
    if session:
        session.last_message_at = datetime.now(timezone.utc)
        session.message_count += 1
    
    db_message = models.ChatMessage(**message.dict(), session_id=session_id)
    db.add(db_message)
    db.commit()
    db.refresh(db_message)
    return db_message

def get_session_messages(db: Session, session_id: int):
    return db.query(models.ChatMessage).filter(models.ChatMessage.session_id == session_id).order_by(models.ChatMessage.timestamp).all()

def get_user_chat_sessions(db: Session, user_id: int):
    return db.query(models.ChatSession).filter(models.ChatSession.user_id == user_id).order_by(models.ChatSession.last_message_at.desc()).all()

def delete_chat_session(db: Session, session_id: int, user_id: int):
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id, models.ChatSession.user_id == user_id).first()
    if session:
        # Delete messages first
        db.query(models.ChatMessage).filter(models.ChatMessage.session_id == session_id).delete()
        db.delete(session)
        db.commit()
        return True
    return False
