# MindCare - Mental Health Companion App

MindCare is a holistic mental health companion app built with Flutter (Frontend) and FastAPI (Backend). It offers mood tracking, a personal diary with automatic emotion analysis, and an AI-powered conversational chatbot to support user mental well-being.

## Architecture

* **Frontend:** Flutter application (`frondend/`) utilizing Provider for state management, Firebase Auth for user authentication, and FL Chart for visualizing emotional trends.
* **Backend:** Python FastAPI application (`backend/`) using SQLAlchemy and PostgreSQL for persistence, integrating the Gemini API for conversational AI, and running a local Hugging Face transformer model for deep emotion classification based on diary entries.

## Prerequisites

* Flutter SDK (Latest Stable)
* Python 3.10+
* Docker & Docker Compose (for database and backend services)
* Firebase Project Configuration
* Google Gemini API Key

## Setup Guide

### 1. Backend Setup (FastAPI)

Navigate to the `backend` folder and create your `.env` file:
```bash
cd backend
cp .env.example .env
```
Ensure your `.env` contains the required keys:
* `DATABASE_URL` (usually defined inside docker-compose)
* `GEMINI_API_KEY`
* `HF_HOME` (optional Hugging Face cache)

Also, ensure `serviceAccountKey.json` from your Firebase project is placed in the `backend/` directory.

Run the backend using Docker:
```bash
docker-compose up -d
```
*The API will be available at `http://localhost:8000`*

### 2. Frontend Setup (Flutter)

Navigate to the `frondend` folder:
```bash
cd frondend
flutter pub get
```

You must ensure that your generated `firebase_options.dart` from the Firebase CLI is correctly placed in `lib/`.

Run the application:
```bash
flutter run
```

## Features

* **Daily Emotion Tracking**: Logs your mood automatically using advanced NLP on your diary entries.
* **AI Companion**: A safe, context-aware chatbot powered by Gemini that listens and responds empathetically.
* **Mood Analytics**: Visualizes your journey over the last 7, 30, or 90 days.
* **Local Data & Cloud Sync**: Data is synced via PostgreSQL ensuring continuous state across devices.

## Future Plans

* Setting up Push Notifications.
* Adding a user avatar profile system.
* Further decoupling the Flutter UI components into modular parts.

---
*Created by the MindCare Development Team*
