from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
from datetime import datetime
import schemas, crud, models
from dependencies import get_db, get_current_user_uid
from utils import check_sensitive
from langdetect import detect
import google.generativeai as genai
import os
import logging

router = APIRouter()

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
genai.configure(api_key=GEMINI_API_KEY)

from fastapi.responses import StreamingResponse
import json

@router.post("/chat")
def chat(req: schemas.ChatRequest, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """Chat with the AI, maintaining conversation memory and streaming the response."""
    user_message = req.message.strip()
    
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    try:
        lang = detect(user_message)
    except:
        lang = "en"

    if check_sensitive(user_message):
        logging.warning("⚠️ 检测到敏感内容（具体内容已隐藏）")
        if lang == "zh-cn":
            reply_text = ("我听到你现在可能很难受，我很关心你。\n"
                          "请务必联系专业人士，这里有一些求助资源：\n"
                          "- 马来西亚心理危机热线：03-4265 7995\n")
        else:
            reply_text = ("I hear that you might be going through a very difficult time.\n"
                          "Please reach out to a professional for immediate help. Here are some resources:\n"
                          "- Befrienders KL (Malaysia): +60 3-4265 7995\n")
        
        def alert_gen():
            yield "data: " + json.dumps({"status": "alert", "text": reply_text}) + "\n\n"
        return StreamingResponse(alert_gen(), media_type="text/event-stream")

    # Reconstruct history from the DB
    try:
        date_obj = datetime.strptime(req.session_date, "%Y-%m-%d")
    except ValueError:
        raise HTTPException(status_code=400, detail="Invalid session_date format. Expected YYYY-MM-DD")
        
    session = crud.get_today_session(db, user_id=user.id, session_date=date_obj)
    
    gemini_history = []
    if session:
        db_messages = crud.get_session_messages(db, session_id=session.id)
        for msg in db_messages:
            if msg.is_error or msg.is_welcome:
                continue
            role = "user" if msg.sender == "user" else "model"
            gemini_history.append({"role": role, "parts": [msg.text]})

    if lang == "zh-cn":
        sys_instr = "你是一个温暖、充满同理心的初级心理辅导师。你的回复应该像真人朋友在聊天软件里一样：简短、口语化、接地气、并且充满情绪价值。绝对不要使用学术词汇或大段说明。每次回复控制在2到3句话，不要写小作文。可以适当加表情符号。如果遇到专业危机，必须温和建议寻求专业医生。"
    else:
        sys_instr = "You are a warm, empathetic peer supporter. Talk locally and colloquially like a real friend via instant messaging. Give brief, compassionate responses—absolutely no more than 2-3 short sentences. Never write long essays. Use simple words and emojis naturally."

    model = genai.GenerativeModel('gemini-2.5-flash', system_instruction=sys_instr)
    chat_session = model.start_chat(history=gemini_history)

    def generate():
        try:
            response = chat_session.send_message(user_message, stream=True)
            for chunk in response:
                if chunk.text:
                    # properly escape and stream
                    yield "data: " + json.dumps({"status": "ok", "text": chunk.text}) + "\n\n"
        except Exception as e:
            yield "data: " + json.dumps({"status": "error", "text": f"⚠️ AI Request Error: {str(e)}"}) + "\n\n"
            
    return StreamingResponse(generate(), media_type="text/event-stream")

@router.post("/chat/save", response_model=schemas.ChatMessage)
def save_chat_message(message: schemas.ChatMessageCreate, session_date: str, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    date_obj = datetime.strptime(session_date, "%Y-%m-%d")
    session = crud.get_today_session(db, user_id=user.id, session_date=date_obj)
    if not session:
        session = crud.create_chat_session(db, user_id=user.id, session_date=date_obj)
    
    return crud.add_chat_message(db, session_id=session.id, message=message)

@router.get("/chat/sessions", response_model=List[schemas.ChatSession])
def get_user_sessions(db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.get_user_chat_sessions(db, user_id=user.id)

@router.delete("/chat/sessions/{session_id}")
def delete_user_session(session_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    success = crud.delete_chat_session(db, session_id=session_id, user_id=user.id)
    if not success:
        raise HTTPException(status_code=404, detail="Session not found or unauthorized")
    return {"status": "success", "message": "Session deleted"}

@router.get("/chat/messages/{session_id}", response_model=List[schemas.ChatMessage])
def get_messages_by_session(session_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    session = db.query(models.ChatSession).filter(models.ChatSession.id == session_id, models.ChatSession.user_id == user.id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
    return crud.get_session_messages(db, session_id=session_id)

@router.get("/chat/history", response_model=List[schemas.ChatMessage])
def get_chat_history(session_date: str, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    date_obj = datetime.strptime(session_date, "%Y-%m-%d")
    session = crud.get_today_session(db, user_id=user.id, session_date=date_obj)
    if not session:
        return []
    return crud.get_session_messages(db, session_id=session.id)
