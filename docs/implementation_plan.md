# Full Stack Refactoring Plan

This plan aims to dramatically improve the code quality, scalability, maintainability, and user experience of both the FastAPI backend and Flutter frontend.

## User Review Required

> [!WARNING]
> This is a **massive** set of changes across the entire project. Please review each section below to ensure you agree with this architectural direction before we proceed.
> You might notice some files moving, folder names changing, and backend APIs being reorganized. This is entirely normal for standardizing a production-ready application.

## Proposed Changes

### Backend Refactoring & Features
We will clean up `main.py` and implement proper AI conversation context.

#### [NEW] `backend/routers/chat.py`
Move all `/chat/*` routes here.
- Initialize `google.generativeai` SDK for proper AI interaction (replacing manual `requests.post`).
- When a user sends a message, fetch their history for the current session from PostgreSQL.
- Structure the history into Google Gemini's required `[{"role": "user", ...}, {"role": "model", ...}]` format.
- Pass this full context to Gemini so the AI has "memory".

#### [NEW] `backend/routers/diary.py`
- Move all `/diaries/*` routes here.
- Move the `/analyze-sentiment` logic here since it relates to reading diary content.

#### [NEW] `backend/routers/users.py`
- Move `/users` synchronization logic here.

#### [MODIFY] `backend/main.py`
- Strip out all the direct endpoint functions.
- Import `chat`, `diary`, and `users` routers.
- Use `app.include_router(chat.router, prefix="/api")` to mount them.
- Keep ONLY global configuration (CORS, Firebase initialization) here.

---

### Frontend Standards & State Management
We will convert the Flutter codebase from "simple setState scripts" into a clean, maintainable, state-driven application.

#### [MODIFY] `frondend/pubspec.yaml`
- Add `provider: ^6.1.2` for safe State Management across screens.
- Add `fluttertoast: ^8.2.4` for elegant global error popups (Snackbars/Toasts).

#### [NEW] `frondend/lib/providers/chat_provider.dart`
- Create a `ChangeNotifier` to hold `_totalChatSessions`, `_totalMessages`, and `Future` logic.
- `ChatHomeScreen` will just "listen" to this provider and redraw automatically, instead of calling APIs itself.

#### [NEW] `frondend/lib/providers/diary_provider.dart`
- Similar logic for diary list, avoiding complex `setState` prop-drilling in diary screens.

#### [MODIFY] `frondend/lib/services/api_service.dart`
- Add `try-catch` blocks and global error handling interceptors.
- Format exceptions cleanly so UI layers can show pretty Error Dialogs/Toasts.

#### Folder Structure Normalization
Rename all Capitalized folders to standard Dart `snake_case` conventions.
- `frondend/lib/screens/Home/` → `frondend/lib/screens/home/`
- `frondend/lib/screens/Login/` → `frondend/lib/screens/login/`
- `frondend/lib/screens/Signup/` → `frondend/lib/screens/signup/`
- Update all corresponding `import` statements across the app (`main.dart`, routing files) to use the new lowercase paths.

## Verification Plan

### Automated Tests
- I will run the API tests locally from backend using Python's `requests` to verify memory injected into Gemini.
- I will verify `/health` and router endpoints load successfully.

### Manual Verification
- You will need to spin up the Flutter application.
- Test chatting with the bot and referencing the **previous** message to confirm it remembers context.
- Verify that Login/Home screens load successfully after folder renaming.
- Intentionally turn off internet and try clicking a button to verify the new Error Toast shows up.
