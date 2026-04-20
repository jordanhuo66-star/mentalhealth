from dotenv import load_dotenv
import os
load_dotenv()

url = os.getenv("DATABASE_URL")
print("DATABASE_URL:", url)

from sqlalchemy import create_engine, text, inspect

try:
    engine = create_engine(url)
    with engine.connect() as conn:
        result = conn.execute(text("SELECT version()"))
        print("✅ Connected! PostgreSQL:", result.fetchone()[0])

        inspector = inspect(engine)
        tables = inspector.get_table_names()
        print("📋 Tables in DB:", tables if tables else "(No tables yet)")

        for table in tables:
            cols = [c["name"] for c in inspector.get_columns(table)]
            print(f"   {table}: {cols}")
except Exception as e:
    print("❌ Connection FAILED:", e)
