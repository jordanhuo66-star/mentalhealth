# MindCare 心理健康 App — 项目审查报告

经过对前端（Flutter）和后端（FastAPI + PostgreSQL）代码的全面审查，以下是按优先级分类的问题和改进建议。

---

## 🔴 严重问题（Critical）

### 1. 敏感凭据泄露到 Git 仓库

以下文件包含敏感信息，且没有被 `.gitignore` 排除，可能已被推送到远程仓库！

| 文件 | 泄露内容 |
|---|---|
| backend/.env | GEMINI_API_KEY、数据库密码 |
| backend/serviceAccountKey.json | Firebase Admin SDK 完整私钥 |
| frondend/lib/firebase_options.dart | Firebase 项目 API Key 和配置 |

**建议:**
- 立即在项目根目录添加 `.gitignore` 并排除 `backend/.env`、`backend/serviceAccountKey.json`
- 如果这些文件已 push 到远程仓库，**必须轮换所有泄露的密钥**（Gemini API Key、Firebase 私钥、数据库密码）
- 使用 `git filter-branch` 或 BFG Repo-Cleaner 从历史中清除

### 2. CORS 配置过于宽松

```python
# backend/main.py
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # 允许任何来源
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

**建议:** 限制 `allow_origins` 为你的前端域名列表。

### 3. 前端目录拼写错误 `frondend` → `frontend`

整个 Flutter 前端目录命名为 `frondend`，Dart 包名也是 `frondend`。这会影响可维护性。

---

## 🟠 重要问题（High）

### 4. 缺少用户认证状态监听

main.dart 中没有 `AuthStateChanges` 监听器。App 永远打开 `WelcomeScreen`，退出登录后也不会自动返回登录页。

```dart
// 建议：使用 StreamBuilder 监听认证状态
home: StreamBuilder<User?>(
  stream: FirebaseAuth.instance.authStateChanges(),
  builder: (context, snapshot) {
    if (snapshot.hasData) return const HomeScreen();
    return const WelcomeScreen();
  },
),
```

### 5. providers 目录为空，但 main.dart 引用了 Provider

`lib/providers/` 目录是空的，但 `main.dart` 中注册了 `ChatProvider()` 和 `DiaryProvider()`。
**这会导致编译错误。**

### 6. `datetime.utcnow()` 已弃用

所有 models.py 和 crud.py 中的时间处理使用了已弃用的 `datetime.datetime.utcnow()`。

**建议:** 使用 `datetime.datetime.now(datetime.timezone.utc)`。

### 7. API Service 缺少错误处理和超时

api_service.dart 中的所有 HTTP 请求：
- 没有设置超时 (timeout)
- getDiaries 等方法在非 200 状态码下默默返回空列表，吞掉了错误
- syncUser 完全不检查响应状态码

### 8. 心情选择器功能未实现

Home 页的心情按钮 `onTap` 为空实现。

### 9. 设置页面功能全部是 "Coming Soon" 占位

Edit Profile、Notifications、Privacy、Help & Support 全部是对话框占位。

---

## 🟡 中等问题（Medium）

### 10. 日记心情选择器与后端自动分析冲突

前端提供了手动心情选择器（8 种心情），但后端在保存时会覆盖前端传入的心情值：

```python
# diary.py L68
diary.mood = auto_emoji  # 覆盖前端的心情值
```

### 11. `Dairy` 拼写错误（应为 `Diary`）

AppBar title: "Dairy Notes" (home_screen.dart L172)

### 12. 中英文混杂的 UI 文本

emotion_screen.dart 中混合了中文（'重试'、'暂无分析结果'）和英文。
**建议:** 统一语言或实现国际化。

### 13. requirements.txt 包含不需要的依赖

flask 和 flask-cors 不需要（项目使用 FastAPI）。

### 14. Daily Inspiration 每日语录是硬编码的

每次打开 App 都显示同一句话。

### 15. chat_screen.dart 超过 1000 行

**建议:** 拆分为独立组件。

### 16. 缺乏数据库迁移管理

当前使用 `create_all()` 创建表，无法处理 schema 变更。
**建议:** 使用 Alembic。

---

## 🔵 改进建议（Low）

### 17. 缺少单元测试
### 18. withOpacity() 即将弃用（11+ 个文件）
### 19. 缺少加载骨架屏
### 20. 后端无速率限制
### 21. Docker Compose 不完整（仅 DB，无后端服务）
### 22. 无项目根 README
### 23. 清除聊天只清除本地，未调用后端 API
### 24. 页面切换无过渡动画

---

## 📋 总结

| 优先级 | 问题数 | 关键项 |
|---|---|---|
| 🔴 Critical | 3 | 密钥泄露、CORS、目录命名 |
| 🟠 High | 6 | 认证状态同步、Provider 缺失、空功能 |
| 🟡 Medium | 7 | 心情覆盖、拼写错误、中英混杂、缺少迁移 |
| 🔵 Low | 8 | 测试覆盖、骨架屏、速率限制、Docker |

**最紧急的任务是修复第 1 项（密钥泄露）。**
