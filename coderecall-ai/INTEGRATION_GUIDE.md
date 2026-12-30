# Integration Guide — Node.js Backend & Flutter App

## 1. Node.js Backend Configuration
In `backend/.env`:
```env
AI_PROVIDER=local
LOCAL_AI_URL=http://127.0.0.1:8000
LOCAL_AI_DAILY_LIMIT=100
```
- When `AI_PROVIDER=local`, `backend/src/services/aiService.js` routes all AI requests to `localAiService.js` (`http://127.0.0.1:8000`).
- `GEMINI_API_KEY` is **not required** in local mode, and the backend will **not** silently fall back to Gemini.
- If the FastAPI server is stopped, the backend returns HTTP `503` with a clear error message.
- To switch back to Gemini at any time, set `AI_PROVIDER=gemini` and provide `GEMINI_API_KEY`.

Start the backend:
```powershell
cd c:\Users\neelb\Desktop\CodeRecall\backend
npm run dev
```
Default backend port is `4000` (`PORT=4000`).

## 2. Flutter Connection URLs
Flutter always talks to the **Node.js backend**, never directly to FastAPI:
- **Android Emulator**: `http://10.0.2.2:4000`
- **Physical Android Phone (same Wi-Fi)**: `http://<YOUR_WINDOWS_LAN_IP>:4000` (find your IP with `ipconfig` in PowerShell).
- **Remote / Outside Wi-Fi**: Use `npm run tunnel` in `backend/` (Pinggy exposes only the Node.js backend, which internally calls `127.0.0.1:8000`).
