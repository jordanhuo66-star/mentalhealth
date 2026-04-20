# Backend PostgreSQL Setup Instructions

Now that the code is implemented, follow these steps to get your backend running with the local database:

## 1. Create the Database
- Open **pgAdmin 4**.
- Connect to your local server.
- Right-click "Databases" -> **Create** -> **Database...**
- Name: `mental_health_app`
- Click Save.

## 2. Update dependencies
Open your terminal in the `backend` folder and run:
```bash
pip install sqlalchemy psycopg2-binary pydantic-settings
```

## 3. Initialize Tables
Run the initialization script:
```bash
python init_db.py
```
This will create the necessary tables (`users`, `diaries`, `chat_sessions`, `chat_messages`) in your PostgreSQL database.

## 4. Restart the API
Restart your FastAPI server:
```bash
python main.py
```

---

## Next Step
Once the backend is working, I will proceed to update the Flutter app to use these new endpoints instead of direct Firestore calls.
