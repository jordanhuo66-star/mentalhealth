from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime

# User Schemas
class UserBase(BaseModel):
    firebase_uid: str
    email: str
    name: Optional[str] = None

class UserCreate(UserBase):
    pass

class User(UserBase):
    id: int
    created_at: datetime

    class Config:
        from_attributes = True

# Diary Schemas
class DiaryBase(BaseModel):
    title: str
    content: str
    mood: Optional[str] = "📝"
    date: datetime

class DiaryCreate(DiaryBase):
    pass

class Diary(DiaryBase):
    id: int
    user_id: int
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True

# Chat Schemas
class ChatMessageBase(BaseModel):
    sender: str
    text: str
    timestamp: datetime
    is_welcome: bool = False
    is_error: bool = False

class ChatMessageCreate(ChatMessageBase):
    pass

class ChatMessage(ChatMessageBase):
    id: int
    session_id: int

    class Config:
        from_attributes = True

class ChatSessionBase(BaseModel):
    session_date: datetime

class ChatSessionCreate(ChatSessionBase):
    pass

class ChatSession(ChatSessionBase):
    id: int
    user_id: int
    created_at: datetime
    last_message_at: datetime
    message_count: int
    is_active: bool

    class Config:
        from_attributes = True

# Request and Response Models
class ChatRequest(BaseModel):
    message: str
    session_date: str

class ChatResponse(BaseModel):
    status: str   # "ok" | "error" | "alert"
    reply: str
    safe: bool

class DiaryEntry(BaseModel):
    title: str
    content: str
    mood: str
    date: str  # ISO日期字符串

class SentimentAnalysisRequest(BaseModel):
    diary_entries: List[DiaryEntry]

class EmotionScore(BaseModel):
    emotion: str
    score: float
    description: str

class SentimentResult(BaseModel):
    date: str
    primary_emotion: str
    emotion_scores: List[EmotionScore]
    summary: str
    confidence: float

class SentimentAnalysisResponse(BaseModel):
    status: str
    results: List[SentimentResult]
    overall_trend: str
    recommendations: List[str]
