// =============================================================
// Speech to Text + Flutter TTS  -  Thành viên: Đặng Tấn Đạt (2380600411)
// Thư mục: lib/features/speech_tts/   |   Nhánh: feature/speech-tts
// - Tab 1: Giọng nói -> Chữ (speech_to_text)
// - Tab 2: Chữ -> Giọng nói (flutter_tts)
// =============================================================
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

// ----------------------- Bảng màu -----------------------
const Color _kBg1 = Color(0xFF0B1020);
const Color _kBg2 = Color(0xFF1B1A4B);
const Color _kAccent = Color(0xFF22D3EE);
const Color _kAccent2 = Color(0xFF8B5CF6);
const Color _kDanger = Color(0xFFF43F5E);
const Color _kWarn = Color(0xFFFBBF24);

// ======================= MÀN HÌNH CHÍNH =======================
class SpeechTtsScreen extends StatefulWidget {
  const SpeechTtsScreen({super.key}); // BẮT BUỘC const: main.dart gọi const

  @override
  State<SpeechTtsScreen> createState() => _SpeechTtsScreenState();
}

class _SpeechTtsScreenState extends State<SpeechTtsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  // ---------- Speech to Text ----------
  final SpeechToText _speech = SpeechToText();
  bool _sttReady = false; // initialize() thành công
  bool _listening = false;
  String _sttText = '';
  String _sttLang = 'vi_VN'; // 'vi_VN' hoặc 'en_US'
  final Map<String, String> _locales = {}; // localeId THẬT có trên máy
  String? _sttNotice; // nội dung banner cảnh báo
  bool _sttNoticeSevere = true; // true = đỏ/vàng, false = gợi ý nhẹ
  double _level = 0; // âm lượng đã chuẩn hóa 0..1 (làm hiệu ứng micro)
  double _minL = 1000;
  double _maxL = -1000;

  // ---------- Text to Speech ----------
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _ttsController = TextEditingController(
    text: 'Xin chào, mình là Đạt. Đây là demo thư viện Flutter TTS.',
  );
  String _ttsLang = 'vi-VN'; // 'vi-VN' hoặc 'en-US'
  double _rate = 0.5; // tốc độ
  double _pitch = 1.0; // cao độ
  double _volume = 1.0; // âm lượng
  bool _speaking = false;
  bool _ttsLangOk = true;
  String? _ttsError;
  String _spoken = ''; // văn bản đang đọc (để highlight)
  int _hlStart = 0;
  int _hlEnd = 0;
  bool _viVoiceSet = false; // đã ép giọng Việt bằng setVoice (để trả lại khi đọc English)

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _initStt();
    _initTts();
  }

  @override
  void dispose() {
    // Dừng mọi thứ + giải phóng tài nguyên
    _speech.cancel();
    _tts.stop();
    _tabs.dispose();
    _ttsController.dispose();
    super.dispose();
  }

  // =============================================================
  //                       SPEECH TO TEXT
  // =============================================================
  String _norm(String s) => s.toLowerCase().replaceAll('-', '_');

  /// Khởi tạo nhận dạng giọng nói. Tự xin quyền Micro. KHÔNG ném lỗi ra ngoài.
  Future<void> _initStt() async {
    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() {
              _listening = false;
              _level = 0;
            });
          }
        },
        onError: (e) {
          if (!mounted) return;
          final (msg, severe) = _sttErrorText(e.errorMsg);
          setState(() {
            _listening = false;
            _level = 0;
            _sttNotice = msg;
            _sttNoticeSevere = severe;
          });
        },
      );

      if (ok) {
        // Lấy localeId thật sự có trên máy (Android: vi_VN, Web: vi-VN ...)
        final list = await _speech.locales();
        for (final key in const ['vi_VN', 'en_US']) {
          final prefix = key.substring(0, 2);
          String? found;
          for (final l in list) {
            if (_norm(l.localeId) == _norm(key)) {
              found = l.localeId;
              break;
            }
          }
          found ??= () {
            for (final l in list) {
              if (_norm(l.localeId).startsWith(prefix)) return l.localeId;
            }
            return null;
          }();
          if (found != null) _locales[key] = found;
        }
      }

      String? notice;
      bool severe = true;
      if (!ok) {
        final perm = await _speech.hasPermission;
        notice = perm
            ? 'Thiết bị/trình duyệt không hỗ trợ nhận dạng giọng nói. '
            'Android: cần app Google. Web: hãy dùng Chrome.'
            : 'Chưa cấp quyền Micro. Hãy cho phép Micro rồi bấm "Thử lại".';
      } else if (!kIsWeb && !_locales.containsKey('vi_VN')) {
        notice = 'Máy chưa có gói nhận dạng Tiếng Việt. Vào Google > Cài đặt > '
            'Giọng nói > Ngôn ngữ để tải (tải offline để demo không cần mạng).';
      } else if (kIsWeb) {
        notice = 'Chế độ Web: nhận dạng giọng nói cần Internet và quyền Micro của Chrome.';
        severe = false;
      }

      if (!mounted) return;
      setState(() {
        _sttReady = ok;
        _sttNotice = notice;
        _sttNoticeSevere = severe;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sttReady = false;
        _sttNotice = 'Không khởi tạo được nhận dạng giọng nói: $e';
        _sttNoticeSevere = true;
      });
    }
  }

  /// Đổi mã lỗi của plugin thành câu tiếng Việt. Trả về (nội dung, nghiêm trọng?)
  (String, bool) _sttErrorText(String code) {
    switch (code) {
      case 'error_network':
      case 'error_network_timeout':
      case 'error_server':
        return (
        'Mất mạng hoặc chưa tải gói nhận dạng offline. Kiểm tra Internet '
            '(Web bắt buộc có mạng).',
        true
        );
      case 'error_permission':
      case 'not-allowed':
        return ('Chưa cấp quyền Micro cho ứng dụng/trình duyệt.', true);
      case 'error_audio_error':
      case 'audio-capture':
        return (
        'Không thu được âm thanh. Kiểm tra micro '
            '(Emulator: bật "Virtual microphone uses host audio input").',
        true
        );
      case 'error_language_not_supported':
      case 'error_language_unavailable':
        return ('Chưa có gói ngôn ngữ này trên máy.', true);
      case 'error_no_match':
      case 'error_speech_timeout':
      case 'no-speech':
        return ('Chưa nghe thấy giọng nói, hãy bấm micro và nói lại.', false);
      default:
        return ('Lỗi nhận dạng: $code', true);
    }
  }

  String _localeIdFor(String key) {
    final found = _locales[key];
    if (found != null) return found;
    return kIsWeb ? key.replaceAll('_', '-') : key;
  }

  Future<void> _startListening() async {
    if (!_sttReady) {
      await _initStt(); // thử lại (vd: vừa cấp quyền xong)
      if (!_sttReady) return;
    }
    if (_speech.isListening) return;

    _minL = 1000;
    _maxL = -1000;
    setState(() {
      _sttText = '';
      _listening = true;
      _sttNotice = null;
    });

    try {
      await _speech.listen(
        localeId: _localeIdFor(_sttLang),
        listenFor: const Duration(seconds: 60), // nghe tối đa 60 giây
        pauseFor: const Duration(seconds: 5), // im 5 giây thì tự dừng
        listenOptions: SpeechListenOptions(partialResults: true), // chữ hiện realtime
        onResult: (result) {
          if (mounted) setState(() => _sttText = result.recognizedWords);
        },
        onSoundLevelChange: (level) {
          // Android: ~-2..10, iOS: ~-160..0 -> chuẩn hóa về 0..1
          if (level < _minL) _minL = level;
          if (level > _maxL) _maxL = level;
          final range = _maxL - _minL;
          if (mounted) {
            setState(() => _level = range > 1 ? (level - _minL) / range : 0);
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _sttNotice = 'Không bắt đầu nghe được: $e';
        _sttNoticeSevere = true;
      });
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() {
      _listening = false;
      _level = 0;
    });
  }

  void _copyText() {
    Clipboard.setData(ClipboardData(text: _sttText));
    _snack('Đã sao chép văn bản');
  }

  /// Chuyển văn bản vừa nhận dạng sang Tab 2 để đọc to
  void _sendToTts() {
    if (_listening) _stopListening();
    _ttsController.text = _sttText;
    setState(() => _ttsLang = _sttLang == 'vi_VN' ? 'vi-VN' : 'en-US');
    _checkTtsLang();
    _tabs.animateTo(1);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // =============================================================
  //                       TEXT TO SPEECH
  // =============================================================
  Future<void> _initTts() async {
    _tts.setStartHandler(() {
      if (mounted) setState(() => _speaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _speaking = false;
          _hlStart = 0;
          _hlEnd = 0;
        });
      }
    });
    _tts.setErrorHandler((msg) {
      if (mounted) {
        setState(() {
          _speaking = false;
          _ttsError = 'Lỗi phát giọng đọc: $msg';
        });
      }
    });
    // Mỗi khi đọc tới một từ -> đánh dấu vị trí để highlight
    _tts.setProgressHandler((String text, int start, int end, String word) {
      if (mounted) {
        setState(() {
          _hlStart = start;
          _hlEnd = end;
        });
      }
    });
    // Chrome nạp danh sách giọng bất đồng bộ -> chờ một chút rồi mới kiểm tra
    if (kIsWeb) await Future<void>.delayed(const Duration(milliseconds: 800));
    await _checkTtsLang();
  }

  // ---------- Chọn giọng Việt (Chrome/Windows hay không map được 'vi-VN') ----------
  // Nếu không lấy được giọng từ getVoices(), thử lần lượt các tên này cho setLanguage
  static const List<String> _viVariants = [
    'vi-VN',
    'vi_VN',
    'Vietnamese',
    'Microsoft An',
    'Microsoft An (Online)',
    'Microsoft An Online (Natural) - Vietnamese (Vietnam)',
  ];

  /// Tìm giọng đầu tiên thỏa điều kiện trong getVoices(). Trả về {name, locale} hoặc null.
  /// Tham số của [test] đã được viết thường; locale đã đổi '_' thành '-'.
  Future<Map<String, String>?> _findVoice(
      bool Function(String name, String locale) test) async {
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          if (v is! Map) continue;
          final name = '${v['name'] ?? ''}';
          final locale = '${v['locale'] ?? ''}';
          if (test(name.toLowerCase(), locale.toLowerCase().replaceAll('_', '-'))) {
            return {'name': name, 'locale': locale};
          }
        }
      }
    } catch (_) {
      // máy/trình duyệt không hỗ trợ getVoices -> bỏ qua, dùng danh sách variant
    }
    return null;
  }

  /// Giọng Việt: locale bắt đầu bằng 'vi', hoặc tên chứa 'vietnam', hoặc 'Microsoft An'
  /// (dùng \b để KHÔNG nhầm với 'Microsoft Andrew')
  bool _isViVoice(String name, String locale) =>
      locale.startsWith('vi') ||
          name.contains('vietnam') ||
          RegExp(r'microsoft an\b').hasMatch(name);

  /// Áp ngôn ngữ/giọng đọc cho lần đọc sắp tới. Trả về false nếu không chọn được giọng Việt.
  Future<bool> _applyTtsLanguage() async {
    if (_ttsLang == 'vi-VN') {
      // Cách 1: lấy giọng thật từ getVoices() rồi setVoice
      final voice = await _findVoice(_isViVoice);
      if (voice != null) {
        try {
          final loc = voice['locale']!.isEmpty ? 'vi-VN' : voice['locale']!;
          await _tts.setLanguage(loc);
          await _tts.setVoice({'name': voice['name']!, 'locale': loc});
          _viVoiceSet = true;
          return true;
        } catch (_) {}
      }
      // Cách 2: thử lần lượt từng variant, cái nào OK thì dừng
      for (final v in _viVariants) {
        try {
          final r = await _tts.setLanguage(v);
          if (r == 1 || r == true) return true;
        } catch (_) {}
      }
      return false;
    }

    // English: giữ nguyên như cũ
    await _tts.setLanguage(_ttsLang);
    if (_viVoiceSet) {
      // Trước đó đã ép giọng Việt -> trả về giọng en-US, kẻo đọc English bằng giọng Việt
      final en = await _findVoice((n, l) => l == _ttsLang.toLowerCase());
      if (en != null) {
        try {
          await _tts.setVoice({'name': en['name']!, 'locale': en['locale']!});
        } catch (_) {}
      }
      _viVoiceSet = false;
    }
    return true;
  }

  /// Kiểm tra máy có giọng đọc cho ngôn ngữ đang chọn không
  Future<void> _checkTtsLang() async {
    bool ok = true; // không kiểm tra được thì KHÔNG chặn người dùng
    // Tiếng Việt: có bất kỳ giọng Việt nào (vd "Microsoft An") là đủ
    if (_ttsLang == 'vi-VN' && await _findVoice(_isViVoice) != null) {
      if (mounted) setState(() => _ttsLangOk = true);
      return;
    }
    try {
      final r = await _tts.isLanguageAvailable(_ttsLang);
      ok = (r == true || r == 1);
    } catch (_) {}
    if (mounted) setState(() => _ttsLangOk = ok);
  }

  Future<void> _speak() async {
    final text = _ttsController.text.trim();
    if (text.isEmpty) {
      _snack('Hãy nhập văn bản cần đọc');
      return;
    }
    try {
      await _tts.stop();
      final langOk = await _applyTtsLanguage();
      await _tts.setSpeechRate(_rate);
      await _tts.setPitch(_pitch);
      await _tts.setVolume(_volume);
      if (!mounted) return;
      setState(() {
        _spoken = text;
        _hlStart = 0;
        _hlEnd = 0;
        _ttsError =
        langOk ? null : 'Không chọn được giọng Việt, đang dùng giọng mặc định của máy.';
      });
      final r = await _tts.speak(text);
      if (r == 0 && mounted) {
        setState(() => _ttsError = 'Không phát được giọng đọc (kiểm tra gói giọng nói).');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _speaking = false;
          _ttsError = 'Không phát được giọng đọc: $e';
        });
      }
    }
  }

  Future<void> _stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _speaking = false;
        _hlStart = 0;
        _hlEnd = 0;
      });
    }
  }

  // =============================================================
  //                           GIAO DIỆN
  // =============================================================
  @override
  Widget build(BuildContext context) {
    // Theme tối riêng cho màn hình này, không ảnh hưởng các màn của bạn khác
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: _kAccent2,
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kBg1, _kBg2],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: const Text('Speech to Text & Flutter TTS'),
            bottom: TabBar(
              controller: _tabs,
              indicatorColor: _kAccent,
              tabs: const [
                Tab(icon: Icon(Icons.mic), text: 'Giọng nói → Chữ'),
                Tab(icon: Icon(Icons.volume_up), text: 'Chữ → Giọng nói'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabs,
            // Tắt vuốt ngang để khỏi chuyển tab nhầm khi kéo slider lúc demo
            physics: const NeverScrollableScrollPhysics(),
            children: [_buildSttTab(), _buildTtsTab()],
          ),
        ),
      ),
    );
  }

  // ---------- Thẻ kính mờ ----------
  Widget _glass({required Widget child, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: child,
        ),
      ),
    );
  }

  // ---------- Banner cảnh báo ----------
  Widget _banner(String text, {bool severe = true, VoidCallback? onRetry}) {
    final color = severe ? _kWarn : _kAccent;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(severe ? Icons.warning_amber_rounded : Icons.info_outline,
              color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }

  // ---------- Nút micro phát sáng theo âm lượng ----------
  Widget _micButton() {
    final double glow = _listening ? 10 + _level * 40 : 0;
    final colors = _listening
        ? const [_kDanger, Color(0xFFFB7185)]
        : const [_kAccent2, _kAccent];
    return GestureDetector(
      onTap: _listening ? _stopListening : _startListening,
      child: AnimatedScale(
        scale: _listening ? 1 + _level * 0.18 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: colors),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.55),
                blurRadius: glow + 8,
                spreadRadius: glow / 3,
              ),
            ],
          ),
          child: Icon(
            _listening ? Icons.stop_rounded : Icons.mic_rounded,
            size: 46,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // ======================= TAB 1: STT =======================
  Widget _buildSttTab() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        children: [
          if (_sttNotice != null)
            _banner(_sttNotice!,
                severe: _sttNoticeSevere,
                onRetry: _sttReady ? null : _initStt),
          // Chọn ngôn ngữ nhận dạng
          _glass(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.language, color: _kAccent),
                const SizedBox(width: 12),
                const Text('Ngôn ngữ nói:'),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sttLang,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'vi_VN', child: Text('Tiếng Việt (vi_VN)')),
                        DropdownMenuItem(value: 'en_US', child: Text('English (en_US)')),
                      ],
                      onChanged: _listening
                          ? null
                          : (v) => setState(() => _sttLang = v ?? 'vi_VN'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Khung chữ nhận dạng realtime
          Expanded(
            child: _glass(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  child: Text(
                    _sttText.isEmpty
                        ? 'Văn bản nhận dạng sẽ hiện ở đây...'
                        : _sttText,
                    style: TextStyle(
                      fontSize: 28,
                      height: 1.5,
                      color: _sttText.isEmpty ? Colors.white38 : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Sao chép',
                onPressed: _sttText.isEmpty ? null : _copyText,
                icon: const Icon(Icons.copy_rounded),
              ),
              const SizedBox(width: 24),
              _micButton(),
              const SizedBox(width: 24),
              IconButton.filledTonal(
                tooltip: 'Đọc to (chuyển sang tab Chữ → Giọng nói)',
                onPressed: _sttText.isEmpty ? null : _sendToTts,
                icon: const Icon(Icons.record_voice_over_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _listening ? 'Đang nghe... hãy nói đi' : 'Chạm vào micro để bắt đầu nói',
            style: const TextStyle(color: Colors.white70),
          ),
          if (_sttText.isNotEmpty && !_listening)
            TextButton.icon(
              onPressed: () => setState(() => _sttText = ''),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Xóa'),
            ),
        ],
      ),
    );
  }

  // ======================= TAB 2: TTS =======================
  Widget _slider(IconData icon, String label, double value, double min,
      double max, ValueChanged<double> onChanged) {
    return Row(
      children: [
        Icon(icon, size: 20, color: _kAccent),
        const SizedBox(width: 8),
        SizedBox(
          width: 76,
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        Expanded(
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
        SizedBox(
          width: 40,
          child: Text(value.toStringAsFixed(2),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  /// Văn bản đang đọc, từ hiện tại được tô sáng
  Widget _highlightCard() {
    final t = _spoken;
    final s = _hlStart.clamp(0, t.length).toInt();
    final e = _hlEnd.clamp(s, t.length).toInt();
    return _glass(
      child: SizedBox(
        width: double.infinity,
        child: Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 18, height: 1.5, color: Colors.white70),
            children: [
              TextSpan(text: t.substring(0, s)),
              TextSpan(
                text: t.substring(s, e),
                style: const TextStyle(
                  color: Colors.black,
                  backgroundColor: _kAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(text: t.substring(e)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTtsTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (!_ttsLangOk)
          _banner(
            kIsWeb
                ? 'Chưa có giọng đọc cho ngôn ngữ này. Windows: Settings > Time & language > Speech > Add voices > Vietnamese.'
                : 'Chưa có giọng đọc cho ngôn ngữ này. Android: Cài đặt > Ngôn ngữ > Chuyển văn bản thành giọng nói > Google > Cài dữ liệu giọng nói.',
            onRetry: _checkTtsLang,
          ),
        if (_ttsError != null) _banner(_ttsError!),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'vi-VN', label: Text('Tiếng Việt')),
            ButtonSegment(value: 'en-US', label: Text('English')),
          ],
          selected: {_ttsLang},
          onSelectionChanged: (s) {
            setState(() => _ttsLang = s.first);
            _checkTtsLang();
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _ttsController,
          maxLines: 5,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            labelText: 'Nhập văn bản cần đọc',
            labelStyle: const TextStyle(fontSize: 18),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.07),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              avatar: const Text('🇻🇳'),
              label: const Text('Câu mẫu tiếng Việt'),
              onPressed: () {
                _ttsController.text =
                'Chào mừng thầy cô và các bạn đến với phần trình bày của mình.';
                setState(() => _ttsLang = 'vi-VN');
                _checkTtsLang();
              },
            ),
            ActionChip(
              avatar: const Text('🇺🇸'),
              label: const Text('English sample'),
              onPressed: () {
                _ttsController.text =
                'Hello everyone, this is a text to speech demo.';
                setState(() => _ttsLang = 'en-US');
                _checkTtsLang();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _glass(
          child: Column(
            children: [
              _slider(Icons.speed_rounded, 'Tốc độ', _rate, 0.1, 1.0,
                      (v) => setState(() => _rate = v)),
              _slider(Icons.graphic_eq_rounded, 'Cao độ', _pitch, 0.5, 2.0,
                      (v) => setState(() => _pitch = v)),
              _slider(Icons.volume_up_rounded, 'Âm lượng', _volume, 0.0, 1.0,
                      (v) => setState(() => _volume = v)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: _speak,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Đọc', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: _kDanger,
                  foregroundColor: Colors.white,
                ),
                onPressed: _speaking ? _stopSpeaking : null,
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Dừng', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
        if (_speaking && _spoken.isNotEmpty) ...[
          const SizedBox(height: 16),
          _highlightCard(),
        ],
      ],
    );
  }
}