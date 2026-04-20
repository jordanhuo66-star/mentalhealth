from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
import schemas, crud
from dependencies import get_db, get_current_user_uid

router = APIRouter()

@router.post("/users", response_model=schemas.User)
def sync_user(user: schemas.UserCreate, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """同步 Firebase 用户到 PostgreSQL"""
    if user.firebase_uid != firebase_uid:
        raise HTTPException(status_code=403, detail="UID mismatch")
    db_user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not db_user:
        return crud.create_user(db, user)
    return db_user
