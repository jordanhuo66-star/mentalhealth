from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List
import schemas, crud
from dependencies import get_db, get_current_user_uid
import os, json, logging, sys
from langdetect import detect
import google.generativeai as genai

# Add src directory to sys.path to resolve internal imports
sys.path.append(os.path.join(os.path.dirname(os.path.dirname(__file__)), "src"))
from emotion_analyzer import EmotionAnalyzer

router = APIRouter()

# Setup GenAI for sentiment analysis
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
genai.configure(api_key=GEMINI_API_KEY)
model = genai.GenerativeModel('gemini-2.5-flash')

# Initialize the robust local emotion analyzer once on startup
print("Loading EmotionAnalyzer for diary auto-emoji...")
emotion_analyzer = EmotionAnalyzer()
print("EmotionAnalyzer loaded successfully.")

EMOTION_EMOJI_MAP = {
    "joy": "😊",
    "sadness": "😢",
    "anger": "😠",
    "fear": "😨",
    "surprise": "😲",
    "love": "❤️",
    "PEACE": "😌",
    "MELANCHOLY": "🌧️",
    "BITTERSWEET": "🥲",
    "NOSTALGIA": "🕰️",
    "RELIEF": "😮‍💨",
    "UNCERTAINTY": "🤔",
    "unknown": "📝"
}

@router.get("/diaries", response_model=List[schemas.Diary])
def read_diaries(skip: int = 0, limit: int = 100, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """获取用户所有日记"""
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return crud.get_user_diaries(db, user_id=user.id, skip=skip, limit=limit)

@router.post("/diaries", response_model=schemas.Diary)
def create_diary(diary: schemas.DiaryCreate, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """创建新日记或覆盖同一时间的旧日记"""
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
        
    # Analyze the emotion directly from diary.content to generate the emoji string
    try:
        analysis_result = emotion_analyzer.analyze(diary.content)
        dominant = analysis_result.get("dominant_emotion", "unknown")
        # Ensure we pick from map, default to 📝
        auto_emoji = EMOTION_EMOJI_MAP.get(dominant, "📝")
    except Exception as e:
        logging.error(f"Failed to analyze emotion for diary: {e}")
        auto_emoji = "📝"
        
    # Use AI-detected emotion emoji as the mood value for emotion tracking charts.
    # The frontend mood selector is informational; the backend auto-detects from content
    # to ensure consistent, objective emotion tracking across the Mood Tracker feature.
    diary.mood = auto_emoji
        
    import models
    # Check if a diary with the exact same date/time already exists for this user (Flutter workaround)
    existing_diary = db.query(models.Diary).filter(
        models.Diary.user_id == user.id, 
        models.Diary.date == diary.date
    ).first()
    
    if existing_diary:
        return crud.update_user_diary(db, diary_id=existing_diary.id, diary_update=diary, user_id=user.id)
        
    return crud.create_user_diary(db, diary=diary, user_id=user.id)

@router.delete("/diaries/{diary_id}")
def delete_user_diary(diary_id: int, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """删除日记"""
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    success = crud.delete_diary(db, diary_id=diary_id, user_id=user.id)
    if not success:
        raise HTTPException(status_code=404, detail="Diary not found or unauthorized")
    return {"status": "success", "message": "Diary deleted"}

@router.put("/diaries/{diary_id}", response_model=schemas.Diary)
def update_diary(diary_id: int, diary: schemas.DiaryCreate, db: Session = Depends(get_db), firebase_uid: str = Depends(get_current_user_uid)):
    """更新日记"""
    user = crud.get_user_by_firebase_uid(db, firebase_uid)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
        
    # Analyze the emotion again in case the content changed
    try:
        analysis_result = emotion_analyzer.analyze(diary.content)
        dominant = analysis_result.get("dominant_emotion", "unknown")
        auto_emoji = EMOTION_EMOJI_MAP.get(dominant, "📝")
    except Exception as e:
        logging.error(f"Failed to analyze emotion for diary update: {e}")
        auto_emoji = "📝"
        
    # Use AI-detected emotion emoji (same as create_diary)
    diary.mood = auto_emoji
        
    updated_diary = crud.update_user_diary(db, diary_id=diary_id, diary_update=diary, user_id=user.id)
    if not updated_diary:
        raise HTTPException(status_code=404, detail="Diary not found or unauthorized")
    return updated_diary

@router.post("/analyze-sentiment", response_model=schemas.SentimentAnalysisResponse)
def analyze_sentiment(req: schemas.SentimentAnalysisRequest):
    """分析日记条目的情绪，使用本地先进的情感模型，无需 Gemini 配额"""
    try:
        results = []
        all_emotions = []
        
        for entry in req.diary_entries:
            try:
                # 使用本地情感分析器，不依赖耗配额的外部 API
                analysis = emotion_analyzer.analyze(entry.content)
                dominant = analysis.get("dominant_emotion", "unknown")
                dist = analysis.get("global_distribution", {})
                traj = analysis.get("trajectory", "FLAT")
                
                emotion_scores = []
                max_score = 0.0
                for emo, score in dist.items():
                    emotion_scores.append(schemas.EmotionScore(
                        emotion=emo,
                        score=float(score),
                        description="Local analysis"
                    ))
                    if score > max_score:
                        max_score = float(score)
                        
                if traj == "ASCENDING":
                    summary = "The emotional trajectory is ascending."
                elif traj == "DESCENDING":
                    summary = "The emotional trajectory is descending."
                else:
                    summary = "The emotional trajectory is relatively stable."
                
                result = schemas.SentimentResult(
                    date=entry.date,
                    primary_emotion=dominant,
                    emotion_scores=emotion_scores,
                    summary=summary,
                    confidence=max_score
                )
                
                results.append(result)
                all_emotions.append(dominant)
                
            except Exception as inner_e:
                logging.error(f"Local emotion analysis failed: {inner_e}")
                
        if results:
            positive_emotions = ["joy", "love", "PEACE", "RELIEF", "😊", "❤️", "😌"]
            positive_count = sum(1 for emotion in all_emotions if emotion in positive_emotions)
            
            if positive_count > len(all_emotions) * 0.5:
                overall_trend = "Overall emotional trend is positive"
                recommendations = ["Keep up the positive attitude", "Record moments that bring you joy", "Give yourself appropriate rewards"]
            elif positive_count < len(all_emotions) * 0.3:
                overall_trend = "Emotional fluctuations need attention"
                recommendations = ["Maintain a regular sleep schedule", "Try light exercise or meditation", "Share your feelings with friends or family"]
            else:
                overall_trend = "Emotional state is relatively stable"
                recommendations = ["Maintain your daily routine", "Enjoy peaceful moments", "Keep expressing yourself"]
        else:
            overall_trend = "Not enough data to analyze trends"
            recommendations = []
        
        return schemas.SentimentAnalysisResponse(
            status="success",
            results=results,
            overall_trend=overall_trend,
            recommendations=recommendations
        )
        
    except Exception as e:
        logging.error(f"Sentiment analysis error: {e}")
        raise HTTPException(status_code=500, detail=f"Sentiment analysis failed: {str(e)}")
