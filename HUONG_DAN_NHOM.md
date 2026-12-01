# Hướng dẫn làm việc nhóm

Dành cho các bạn chưa rành Git. Đọc kỹ 4 phần dưới đây trước khi code.

## 1. Mỗi người chỉ code trong thư mục của mình

| Thành viên | Chức năng | Thư mục được phép sửa | Tên nhánh |
|---|---|---|---|
| Thành viên 1 | Google ML Kit | `lib/features/ml_kit/` | `feature/ml-kit` |
| Thành viên 2 | Google Generative AI (Gemini) | `lib/features/gemini_ai/` | `feature/gemini-ai` |
| Lê Nhật Quỳnh (Nhóm trưởng) | Dart OpenAI | `lib/features/openai/` | `feature/openai` |
| Thành viên 4 | Speech to Text & Flutter TTS | `lib/features/speech_tts/` | `feature/speech-tts` |
| Thành viên 5 | OpenCV Dart | `lib/features/opencv/` | `feature/opencv` |

Quy tắc:
- Chỉ tạo và sửa file **bên trong thư mục của mình**. Muốn thêm file, tạo thêm trong thư mục đó.
- **Không sửa** `lib/main.dart` và thư mục của người khác. Cần đổi gì ở đó, nhắn Nhóm trưởng.
- Không sửa `pubspec.yaml` khi chưa báo nhóm (xem phần 2).
- Không bao giờ commit file `.env` hay khóa API.

## 2. Quy định cài thư viện (`pubspec.yaml`)

`pubspec.yaml` là file dùng chung, nhiều người cùng sửa rất dễ xung đột.

1. **Báo vào nhóm chat trước** khi thêm package mới: tên package và lý do.
2. Chờ Nhóm trưởng đồng ý để tránh trùng lặp và xung đột phiên bản.
3. Sau đó chạy `flutter pub add <ten-package>` và chỉ commit đúng thay đổi của `pubspec.yaml` và `pubspec.lock`.
4. Sau khi kéo code mới về, luôn chạy `flutter pub get`.

## 3. Cấu hình file `.env` (khóa API)

1. Copy file `.env.example` thành `.env` ngay thư mục gốc dự án.
2. Điền khóa API của bạn vào `.env`, ví dụ `OPENAI_API_KEY=sk-...` hoặc `GEMINI_API_KEY=...`.
3. File `.env` đã bị Git chặn, nên sẽ không bị đẩy lên GitHub. Tuyệt đối không gửi khóa API qua chat hay ảnh chụp màn hình.

## 4. Quy trình Git từng bước

Làm theo đúng thứ tự mỗi khi làm việc.

### Bước 1: Tải dự án về máy (chỉ làm một lần)

```
git clone https://github.com/LeNhatQuynh-2380601882/giua-ky-ai-tools.git
cd giua-ky-ai-tools
flutter pub get
```

### Bước 2: Tạo nhánh riêng

Dùng đúng tên nhánh trong bảng ở phần 1.

```
git checkout -b feature/<ten-chuc-nang>
```

Ví dụ: `git checkout -b feature/ml-kit`

### Bước 3: Code trong thư mục được giao

- Sửa code trong thư mục của bạn và cấu hình file `.env` (phần 3).
- Chạy thử bằng `flutter run` hoặc nhấn F5 trong VS Code.

### Bước 4: Đẩy code lên nhánh riêng

```
git add .
git commit -m "feat: mo ta ngan gon viec vua lam"
git push origin feature/<ten-chuc-nang>
```

Ví dụ: `git commit -m "feat: them chuc nang nhan dien van ban"`

Commit nhỏ và thường xuyên. Trước khi `git add .`, chạy `git status` để chắc chắn không có file lạ (nhất là `.env`).

### Bước 5: Tạo Pull Request (PR)

1. Vào trang GitHub của repo, bấm **Compare & pull request** (hoặc tab *Pull requests* → *New pull request*).
2. Chọn nhánh của bạn, viết mô tả ngắn việc đã làm, bấm **Create pull request**.
3. Nhóm trưởng sẽ kiểm tra và **Merge**. Bạn không tự merge.

## Cập nhật code mới từ nhánh chính

Khi Nhóm trưởng đã merge code mới, bạn lấy về như sau:

```
git checkout main
git pull origin main
git checkout feature/<ten-chuc-nang>
git merge main
```

## Lỗi thường gặp

- **Gõ nhầm commit vào nhánh `main`**: báo Nhóm trưởng, đừng tự `push`.
- **Git báo conflict**: dừng lại và nhắn nhóm. Thường là do sửa file không thuộc thư mục của mình.
- **Lỡ commit file `.env`**: báo Nhóm trưởng ngay và đổi khóa API đó.
