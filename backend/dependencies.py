import firebase_admin
from firebase_admin import credentials, auth
from fastapi import Header, HTTPException, Depends
from typing import Optional
import logging
from database import get_db

# Initialize Firebase Admin
try:
    cred = credentials.Certificate("serviceAccountKey.json")
    firebase_admin.initialize_app(cred)
except ValueError:
    pass # Already initialized
except Exception as e:
    logging.warning(f"Firebase Admin initialization: {e}")

def get_current_user_uid(authorization: Optional[str] = Header(None)):
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Invalid or missing Authorization header")
    token = authorization.split(" ")[1]
    try:
        decoded_token = auth.verify_id_token(token)
        return decoded_token["uid"]
    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Invalid authentication token: {e}")
