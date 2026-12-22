# Hướng dẫn chạy local (ERP RestaurantAI)

## 1. Cấu hình biến môi trường

Sao chép `.env.example` thành `.env` ở thư mục gốc và chỉnh sửa thông tin kết nối PostgreSQL / OpenAI:

```powershell
Copy-Item .env.example .env
```

Các biến chính:
- `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`: kết nối PostgreSQL chính.
- `AI_DB_URL`: URL SQLAlchemy cho các bảng lịch sử AI.
- `OPENAI_API_KEY`: API key cho AI Chat Text-to-SQL (để trống nếu muốn dùng fallback rule-based).
- `DISABLE_AI`: đặt `1` khi chưa cần chạy AI Camera (OpenCV/YOLO).
- `VITE_API_URL`: URL backend cho Frontend (mặc định `http://127.0.0.1:8000`).

> **Lưu ý:** Cần khởi động PostgreSQL (mặc định cổng `5433`) kèm các bảng tiếng Việt trước khi gọi các API dữ liệu thật. Bạn có thể chọn 1 trong 2 cách sau:
>
> **Cách A (Nhanh nhất, không cần Docker):** dùng `pgserver` đã cài trong `.venv` (tự tạo `.pgdata` và nạp [backend/schema.sql](backend/schema.sql)):
> ```powershell
> .\.venv\Scripts\python.exe backend\run_local_pg.py
> ```
>
> **Cách B (Dùng Docker Desktop):**
> ```powershell
> docker compose up -d
> ```
>
> **Tài khoản đăng nhập mẫu (mật khẩu `123`):**
> - Quản lý (`QuanLy`): `0931021475` hoặc `0901234567`
> - Nhân viên (`NhanVien`): `0901234568`

## 2. Chạy Backend (FastAPI)

Tạo virtualenv (khuyến nghị) và cài thư viện từ thư mục gốc:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r backend\requirements.txt
```

Nếu muốn bật AI Camera (YOLOv8 + OpenCV), cài thêm:

```powershell
pip install -r backend\requirements-ai.txt
```

Chạy server từ **thư mục gốc** (bắt buộc dùng dạng module `backend.main:app` vì có relative import `.routers.chat`):

```powershell
# Tắt AI Camera khi dev nhanh
$env:DISABLE_AI="1"
uvicorn backend.main:app --reload --port 8000
```

Kiểm tra backend tại:
- Health check: `http://127.0.0.1:8000/health`
- Swagger docs: `http://127.0.0.1:8000/docs`

## 3. Chạy Frontend (React + Vite)

Mở terminal khác tại thư mục gốc:

```powershell
npm install
npm run dev
```

Mở trình duyệt tại `http://localhost:3000`.

## 4. Build Frontend

```powershell
npm run build
```
