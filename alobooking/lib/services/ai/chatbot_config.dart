import 'dart:convert';
import 'package:http/http.dart' as http;
import '../firestore_service.dart';
import '../log.dart';
import '../session.dart';

/// Cấu hình trợ lý do quản trị viên đặt ở trang quản trị, lưu tại Firestore `settings/chatbot`.
/// Ai cũng đọc được (chatbot của khách cần), chỉ quản trị viên sửa được, nên KHÔNG bao giờ chứa khóa API:
/// khóa Gemini nằm ở máy chủ trung gian.
class ChatbotConfig {
  /// Model viết câu trả lời; để trống là theo thứ tự mặc định `GeminiService.models`.
  final String model;

  /// Độ tự do khi viết: 0 bám sát dữ liệu, 1 tự nhiên hơn.
  final double temperature;

  /// Độ dài tối đa một câu trả lời, tính bằng token.
  final int maxOutputTokens;

  /// Hướng dẫn thêm (giọng điệu, điều cần nhắc khách), nối sau câu lệnh hệ thống.
  final String extraInstructions;

  /// Tắt thì chatbot chỉ trình bày dữ liệu đã truy xuất, không gọi Gemini.
  final bool useModel;

  static const minTokens = 500, maxTokens = 8000, maxExtraLength = 1000;

  /// Cùng khuôn tên model mà máy chủ trung gian chấp nhận.
  static final modelName = RegExp(r'^gemini-[a-z0-9.\-]{1,60}$');

  const ChatbotConfig({
    this.model = '',
    this.temperature = 0.3,
    this.maxOutputTokens = 2500,
    this.extraInstructions = '',
    this.useModel = true,
  });

  ChatbotConfig copyWith({String? model, double? temperature, int? maxOutputTokens, String? extraInstructions, bool? useModel}) =>
      ChatbotConfig(
        model: model ?? this.model,
        temperature: temperature ?? this.temperature,
        maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
        extraInstructions: extraInstructions ?? this.extraInstructions,
        useModel: useModel ?? this.useModel,
      );

  bool sameAs(ChatbotConfig o) =>
      model == o.model &&
      temperature == o.temperature &&
      maxOutputTokens == o.maxOutputTokens &&
      extraInstructions == o.extraInstructions &&
      useModel == o.useModel;

  /// Trường thiếu hoặc sai thì lấy mặc định, số ngoài khoảng thì kéo về giới hạn.
  factory ChatbotConfig.fromFirestoreFields(Map<String, dynamic> f) {
    const d = ChatbotConfig();
    String? text(String k) => f[k]?['stringValue'] as String?;
    num? number(String k) => num.tryParse('${f[k]?['doubleValue'] ?? f[k]?['integerValue']}');
    final model = text('model') ?? '';
    var extra = (text('extraInstructions') ?? '').trim();
    if (extra.length > maxExtraLength) extra = extra.substring(0, maxExtraLength);
    return ChatbotConfig(
      model: modelName.hasMatch(model) ? model : '',
      temperature: (number('temperature') ?? d.temperature).toDouble().clamp(0.0, 1.0),
      maxOutputTokens: (number('maxOutputTokens') ?? d.maxOutputTokens).toInt().clamp(minTokens, maxTokens),
      extraInstructions: extra,
      useModel: f['useModel']?['booleanValue'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toFirestoreFields() => {
        'model': {'stringValue': model},
        'temperature': {'doubleValue': temperature},
        'maxOutputTokens': {'integerValue': '$maxOutputTokens'},
        'extraInstructions': {'stringValue': extraInstructions},
        'useModel': {'booleanValue': useModel},
      };

  static Uri get _url => Uri.parse('${FirestoreService.baseUrl}/settings/chatbot');

  /// Cấu hình đang lưu; chưa lưu lần nào thì là mặc định; đọc lỗi thì null.
  static Future<ChatbotConfig?> load() async {
    try {
      final res = await http.get(_url, headers: await Session.headers()).timeout(const Duration(seconds: 8));
      if (res.statusCode == 404) return const ChatbotConfig();
      if (res.statusCode != 200) return null;
      return ChatbotConfig.fromFirestoreFields((json.decode(res.body)['fields'] as Map<String, dynamic>?) ?? {});
    } catch (e) {
      logError('ChatbotConfig.load', e);
      return null;
    }
  }

  /// Ghi đè cả cấu hình; luật Firestore chỉ cho quản trị viên.
  static Future<bool> save(ChatbotConfig config) async {
    try {
      final res = await http
          .patch(_url, headers: await Session.headers(json: true), body: json.encode({'fields': config.toFirestoreFields()}))
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (e) {
      logError('ChatbotConfig.save', e);
      return false;
    }
  }
}
