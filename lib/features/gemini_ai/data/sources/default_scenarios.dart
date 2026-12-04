import 'package:material_ui/material_ui.dart';

import '../../models/demo_scenario.dart';

/// Default quick scenarios preserved from the initial Gemini demo.
const List<DemoScenario> defaultDemoScenarios = [
  DemoScenario(
    title: 'Giải thích khái niệm',
    icon: Icons.lightbulb_outline,
    prompt:
        'Hãy giải thích Google Generative AI là gì bằng ngôn ngữ đơn giản, '
        'kèm một ví dụ gần gũi với sinh viên.',
  ),
  DemoScenario(
    title: 'Tóm tắt văn bản',
    icon: Icons.summarize_outlined,
    prompt:
        'Hãy tóm tắt đoạn sau thành 3 ý chính bằng tiếng Việt: '
        'Trí tuệ nhân tạo tạo sinh có thể tạo văn bản, hình ảnh và mã nguồn '
        'từ yêu cầu của con người. Mô hình học các mẫu từ dữ liệu huấn luyện '
        'và tạo nội dung mới phù hợp với ngữ cảnh. Người dùng cần kiểm chứng '
        'thông tin quan trọng và không đưa dữ liệu nhạy cảm vào lời nhắc.',
  ),
  DemoScenario(
    title: 'Hỏi đáp lập trình',
    icon: Icons.code,
    prompt:
        'Trong Dart, Future là gì? Hãy giải thích ngắn gọn và đưa một ví dụ '
        'async/await dễ hiểu.',
  ),
];
