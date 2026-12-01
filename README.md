# Giữa kỳ - Lập trình trên thiết bị di động (Chủ đề 12: AI/Tools)

Ứng dụng Flutter/Dart tích hợp 5 công cụ AI. Nhóm 5 thành viên, mỗi người phụ trách một chức năng.

- Nhóm trưởng: Lê Nhật Quỳnh (MSSV 2380601882)
- Repo: https://github.com/LeNhatQuynh-2380601882/giua-ky-ai-tools

## Phân chia công việc

| Thành viên | Chức năng | Thư mục (chỉ được sửa thư mục của mình) |
|---|---|---|
| Thành viên 1 | Google ML Kit | `lib/features/ml_kit/` |
| Thành viên 2 | Google Generative AI (Gemini) | `lib/features/gemini_ai/` |
| Lê Nhật Quỳnh (Nhóm trưởng) | Dart OpenAI | `lib/features/openai/` |
| Thành viên 4 | Speech to Text & Flutter TTS | `lib/features/speech_tts/` |
| Thành viên 5 | OpenCV Dart | `lib/features/opencv/` |

`lib/main.dart` (Menu chính) do Nhóm trưởng quản lý, các thành viên không tự ý sửa.

## Cấu trúc thư mục

```
lib/
├── main.dart                      # Menu chính, 5 nút
└── features/
    ├── ml_kit/ml_kit_screen.dart
    ├── gemini_ai/gemini_ai_screen.dart
    ├── openai/openai_screen.dart
    ├── speech_tts/speech_tts_screen.dart
    └── opencv/opencv_screen.dart
```

## Bắt đầu nhanh

1. Cài Flutter, Android Studio, VS Code.
2. Tải code và vào thư mục dự án:
   ```bash
   git clone https://github.com/LeNhatQuynh-2380601882/giua-ky-ai-tools.git
   cd giua-ky-ai-tools
   flutter pub get
   ```
3. Copy `.env.example` thành `.env` và điền khóa API của bạn (file `.env` không bao giờ được đẩy lên GitHub).
4. Chạy app: `flutter run` hoặc nhấn F5 trong VS Code.

## Quy tắc chính

- Chỉ code trong thư mục của mình, không sửa `lib/main.dart` hay thư mục của người khác.
- Báo vào nhóm chat **trước khi** thêm package mới vào `pubspec.yaml`.
- Mỗi người làm trên nhánh riêng `feature/<ten-chuc-nang>`, xong thì tạo Pull Request để Nhóm trưởng kiểm tra và Merge.
- Không commit `.env`, file build (`.apk`, `.aab`, `build/`) hay thư mục IDE.

Hướng dẫn Git chi tiết từng bước: xem [HUONG_DAN_NHOM.md](HUONG_DAN_NHOM.md).
