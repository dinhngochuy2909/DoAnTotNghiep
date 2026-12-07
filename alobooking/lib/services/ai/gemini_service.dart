import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../data/contact.dart';
import '../log.dart';
import '../session.dart';
import 'chatbot_config.dart';
import 'rag_service.dart';

/// Một lượt hội thoại gửi cho LLM.
class ChatTurn {
  final bool isUser;
  final String text;
  const ChatTurn(this.isUser, this.text);
}

/// Sinh câu trả lời theo mô hình RAG: chỉ dựa trên dữ liệu đã truy xuất.
class GeminiService {
  /// Khóa API lấy từ biến build: flutter run --dart-define-from-file=dart_defines.json
  /// (không ghi trực tiếp vào code). Có thể nhập tạm lúc chạy ở màn hình dự báo.
  static String apiKey = const String.fromEnvironment('GEMINI_API_KEY');

  static bool get hasApiKey => apiKey.trim().isNotEmpty;

  /// Cổng trung gian giữ khóa Gemini ở máy chủ (`sepay-webhook`, đường dẫn /gemini), dùng cho bản web công khai:
  /// --dart-define=GEMINI_PROXY_URL=https://... Chỉ người đã đăng nhập gọi được.
  static String proxyUrl = const String.fromEnvironment('GEMINI_PROXY_URL');

  /// Gọi tới được Gemini: có khóa ngay trong bản build, hoặc có cổng trung gian và đang đăng nhập.
  static bool get reachable => hasApiKey || (proxyUrl.isNotEmpty && Session.hasToken);

  /// Cấu hình quản trị viên đặt ở trang quản trị; màn chatbot nạp lại mỗi lần mở.
  static ChatbotConfig config = const ChatbotConfig();

  /// Chatbot được dùng Gemini: gọi tới được và quản trị viên không tắt.
  static bool get canUseModel => config.useModel && reachable;

  /// Tổng thời gian chờ cho một câu trả lời, kể cả khi phải thử nhiều model; quá thì dùng phương án cục bộ.
  static Duration answerBudget = const Duration(seconds: 20);

  static Future<http.Response> _generate(String model, String body, Duration timeout) async {
    if (hasApiKey) {
      return http
          .post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'),
              headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey}, body: body)
          .timeout(timeout);
    }
    return http.post(Uri.parse('$proxyUrl/gemini?model=$model'), headers: await Session.headers(json: true), body: body).timeout(timeout);
  }

  /// Model ưu tiên, đặt bằng --dart-define=GEMINI_MODEL=ten-model (trong dart_defines.json).
  static const String _preferredModel = String.fromEnvironment('GEMINI_MODEL');

  /// Danh sách thử lần lượt: model ưu tiên trước, các model còn lại làm dự phòng khi quá tải.
  static List<String> models = [
    if (_preferredModel.isNotEmpty) _preferredModel,
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite-preview',
    'gemini-3-flash-preview',
    'gemini-flash-latest',
  ];

  /// Thứ tự thử khi viết câu trả lời: model quản trị viên chọn trước, các model mặc định làm dự phòng.
  /// Bước hiểu câu hỏi vẫn dùng [models] (bản nhanh) để chatbot không chậm khi chọn model lớn.
  static List<String> get answerModels => [if (config.model.isNotEmpty) config.model, ...models.where((m) => m != config.model)];

  /// Câu lệnh hệ thống, kèm hướng dẫn thêm của quản trị viên nếu có.
  static String systemPrompt(ChatbotConfig c) => c.extraInstructions.isEmpty
      ? _systemPrompt
      : '$_systemPrompt\nHƯỚNG DẪN THÊM CỦA QUẢN TRỊ VIÊN (không được trái các quy tắc trên):\n${c.extraInstructions}';

  static const _systemPrompt = '''
Bạn là trợ lý đặt sân của ứng dụng AloBooking (sân Pickleball, Cầu lông, Bóng đá, Tennis, Bóng rổ tại Hà Nội).

QUY TẮC:
1. Chỉ trả lời dựa trên phần "TRI THỨC ALOBOOKING" và "NGỮ CẢNH" trong tin nhắn. Tuyệt đối không bịa tên sân, địa chỉ, giá, giờ, khuyến mãi hay chính sách.
2. Nếu dữ liệu không có thông tin khách hỏi, nói thẳng là hệ thống chưa có thông tin này và gợi ý liên hệ Hotline/Zalo $contactPhone. Nếu không có sân khớp, nói rõ và đề xuất nới tiêu chí (đổi quận, môn, mức giá).
3. Khi nhắc sân: nêu tên, địa chỉ, giá, giờ mở cửa, đánh giá. Với câu hỏi về lịch trống, dùng đúng dòng "Lịch ..." trong dữ liệu; không khẳng định sân còn trống nếu dữ liệu không nói vậy.
4. Chỉ nói sân có tiện ích nào đó nếu dữ liệu ghi rõ. Không suy diễn; đặc biệt không khẳng định sân "trong nhà"/"có mái che" nếu dữ liệu không ghi. Thời tiết: chỉ dùng mục thoi_tiet_ha_noi (kể cả "du_bao") và nêu đúng số liệu/khả năng mưa theo buổi khách hỏi.
5. Khi gợi ý sân, nhắc khách bấm nút "ĐẶT SÂN" trên thẻ sân hiển thị bên dưới để chọn giờ.
6. TRẢ LỜI ĐÚNG TRỌNG TÂM câu hỏi: nếu khách hỏi giá trung bình/mặt bằng giá, nêu ngay con số trong phần "Thống kê giá" (đúng khung giờ khách hỏi: giờ vàng = ca 16:00–22:00), rồi chỉ nêu tối đa 2-3 sân làm ví dụ. Đừng liệt kê sân khi khách không hỏi tìm sân.
7. Khi có mục "DỰ ĐOÁN": đó là ước lượng thống kê. Luôn nói là dự đoán, nêu mức nhu cầu, tỉ lệ hủy dự kiến, yếu tố chính và độ tin cậy; không hứa chắc chắn.
8. Hiểu các câu hỏi nối tiếp dựa vào lịch sử hội thoại. Trả lời tiếng Việt, thân thiện, ngắn gọn (tối đa ~150 từ), dùng **in đậm** cho thông tin chính, danh sách gạch đầu dòng.
9. Chỉ hỗ trợ chuyện sân thể thao và đặt sân trên AloBooking. Câu hỏi về chuyện khác (kiến thức chung, tin tức, kết quả thi đấu, luật chơi, học tập, giải trí, ăn uống...) thì lịch sự từ chối trong một câu và mời khách hỏi về sân; không trả lời nội dung đó.
''';

  /// Câu trả lời soạn sẵn khi câu hỏi không thuộc phạm vi sân thể thao (không gọi Gemini).
  static const offTopicReply =
      'Xin lỗi, mình chỉ hỗ trợ các câu hỏi về **sân thể thao trên AloBooking**: tìm sân theo môn, khu vực, giá, giờ còn trống; '
      'cách đặt sân, thanh toán, hủy hoặc dời lịch; khuyến mãi và liên hệ sân.\n\n'
      'Bạn thử hỏi kiểu: *"Sân cầu lông ở Cầu Giấy giá rẻ nhất"* hoặc *"Tối nay sân pickleball nào còn trống?"* nhé.';

  static const greetingReply =
      'Chào bạn! Mình là trợ lý đặt sân của AloBooking. Mình giúp bạn **tìm sân** theo môn, quận, giá, giờ còn trống, '
      'hướng dẫn **đặt sân, thanh toán**, chính sách **hủy hoặc dời lịch** và **khuyến mãi**. Bạn muốn tìm sân nào?';

  static const thanksReply = 'Rất vui được giúp bạn! Cần tìm sân hay hỏi gì về đặt sân thì cứ nhắn mình nhé.';

  /// Câu trả lời soạn sẵn cho câu chào hỏi hoặc lạc đề; null nếu câu hỏi về sân.
  static String? scopeReply(RagRetrievalResult rag) {
    switch (rag.intent.scope) {
      case 'off_topic':
        return offTopicReply;
      case 'greeting':
        return RegExp(r'cam on|thank').hasMatch(RagText.norm(rag.query)) ? thanksReply : greetingReply;
    }
    return null;
  }

  /// Gemini có thể trả câu trả lời thành NHIỀU phần (parts); phải ghép tất cả,
  /// nếu chỉ đọc phần đầu thì câu trả lời bị cụt giữa chừng. Bỏ qua phần "suy nghĩ".
  static String _joinParts(dynamic body) {
    final parts = body?['candidates']?[0]?['content']?['parts'];
    if (parts is! List) return '';
    return parts
        .where((p) => p is Map && p['thought'] != true && p['text'] is String)
        .map((p) => p['text'] as String)
        .join();
  }

  /// Bước 1 của RAG: nhờ LLM hiểu câu hỏi (kèm lịch sử) và trả về bộ lọc có cấu trúc.
  /// Trả về null nếu không gọi được; khi đó dùng luật cứng trong RagService.
  static Future<Map<String, dynamic>?> understand(
    String userMessage, {
    List<ChatTurn> history = const [],
  }) async {
    if (!canUseModel) return null;
    try {
      await RagService.ensureLoaded();
      final now = DateTime.now();
      String d(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
      final recent = history.reversed.take(6).toList().reversed.map((t) => '${t.isUser ? 'Khách' : 'Bot'}: ${t.text.replaceAll('\n', ' ')}').join('\n');
      final prompt = '''
Hôm nay là ${d(now)} (thứ ${now.weekday == 7 ? 'CN' : now.weekday + 1}). Khu vực có sân: ${RagService.coverageText()}.

Lịch sử gần nhất:
${recent.isEmpty ? '(chưa có)' : recent}

Câu hỏi mới của khách: "$userMessage"

Phân tích câu hỏi MỚI (dùng lịch sử để hiểu câu nối tiếp như "còn quận khác thì sao", "rẻ hơn thì sao", "sân đó mấy giờ mở"; nếu khách đổi chủ đề thì bỏ điều kiện cũ). Câu nối tiếp chỉ kế thừa môn, quận hoặc tên sân của lượt trước; KHÔNG kế thừa giá, giờ, ngày, tiện ích, giờ vàng nếu khách không nhắc lại. Trả về JSON đúng các khóa:
{
 "scope": "venue nếu hỏi về sân thể thao trên AloBooking (tìm sân, giá, giờ trống, lịch đặt, đặt sân, thanh toán, hủy hoặc dời lịch, khuyến mãi, liên hệ sân, thời tiết hay độ đông để đi chơi, kể cả câu chỉ nêu môn, quận, giờ như 'cầu lông tối nay' và câu nối tiếp cuộc trò chuyện về sân); greeting nếu chỉ chào, cảm ơn hoặc hỏi trợ lý làm được gì; off_topic nếu là chuyện khác (kiến thức chung, tin tức, kết quả thi đấu, luật chơi, học tập, giải trí, ăn uống...)",
 "sport": "pickleball|badminton|football|tennis|basketball|null",
 "districts": ["tên quận/huyện Hà Nội khách nhắc tới, tiếng Việt có dấu"],
 "other_area": "tỉnh/thành ngoài Hà Nội khách nhắc tới hoặc null",
 "max_price_k": số nghìn đồng/giờ tối đa hoặc null,
 "hour": giờ muốn chơi 0-23 hoặc null,
 "date": "YYYY-MM-DD" hoặc null,
 "wants_price_stats": true nếu hỏi mặt bằng giá/giá trung bình/bao nhiêu tiền,
 "golden_hour": true nếu hỏi giờ vàng/cao điểm/buổi tối,
 "cheapest": bool, "top_rated": bool, "nearest": bool,
 "amenities": ["den_dem","gui_xe","may_ban_bong","mai_che"],
 "topics": ["cancel","fixed","payment","promo","guide","weather","contact","forecast"],  // forecast = hỏi dự đoán độ đông/nhu cầu/tỉ lệ hủy đặt sân
 "venue_name": "tên sân cụ thể khách nhắc (kể cả đã nhắc ở lượt trước) hoặc null"
}''';
      final body = json.encode({
        'systemInstruction': {
          'parts': [
            {'text': 'Bạn là bộ phân tích câu hỏi cho chatbot đặt sân thể thao. Chỉ trả về JSON hợp lệ, không giải thích.'}
          ]
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {'temperature': 0, 'maxOutputTokens': 400, 'responseMimeType': 'application/json'},
      });
      // Thử tối đa 2 model: model đầu bị quá tải/lỗi thì dùng model kế tiếp
      for (final model in models.take(2)) {
        try {
          final res = await _generate(model, body, const Duration(seconds: 6));
          if (res.statusCode != 200) continue;
          final text = _joinParts(json.decode(res.body));
          if (text.trim().isEmpty) continue;
          final m = json.decode(text);
          if (m is Map<String, dynamic>) return m;
        } catch (e) {
          logError('Gemini.understand $model', e);
        }
      }
      return null;
    } catch (e) {
      logError('Gemini.understand', e);
      return null;
    }
  }

  /// Trả lời một câu hỏi của khách bằng RAG.
  static Future<String> answer(
    String userMessage, {
    required RagRetrievalResult rag,
    List<ChatTurn> history = const [],
    Map<String, dynamic> liveContext = const {},
  }) async {
    final canned = scopeReply(rag);
    if (canned != null) return canned;
    final prompt = '''
NGỮ CẢNH THỜI GIAN THỰC:
${const JsonEncoder.withIndent('  ').convert(liveContext)}

${rag.augmentedPromptText}

CÂU HỎI CỦA KHÁCH: $userMessage''';

    if (canUseModel) {
      final contents = <Map<String, dynamic>>[
        for (final t in history.reversed.take(8).toList().reversed)
          {
            'role': t.isUser ? 'user' : 'model',
            'parts': [
              {'text': t.text}
            ],
          },
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        },
      ];
      final body = json.encode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt(config)}
          ]
        },
        'contents': contents,
        'generationConfig': {'temperature': config.temperature, 'maxOutputTokens': config.maxOutputTokens},
      });
      const perModel = Duration(seconds: 12);
      final deadline = DateTime.now().add(answerBudget);
      for (final model in answerModels) {
        final left = deadline.difference(DateTime.now());
        if (left <= Duration.zero) break;
        try {
          final res = await _generate(model, body, left < perModel ? left : perModel);
          if (res.statusCode == 200) {
            final text = _joinParts(json.decode(res.body));
            if (text.trim().isNotEmpty) return text.trim();
          }
        } catch (e) {
          logError('Gemini.answer $model', e);
        }
      }
    }
    return localAnswer(rag);
  }

  /// Phương án dự phòng khi không gọi được LLM: trình bày trực tiếp dữ liệu đã truy xuất.
  static String localAnswer(RagRetrievalResult rag) {
    final canned = scopeReply(rag);
    if (canned != null) return canned;
    final b = StringBuffer();
    final it = rag.intent;

    for (final c in rag.chunks.where((c) => c.category != 'venue')) {
      b.writeln('**${c.title}**');
      b.writeln(c.content);
      b.writeln();
    }

    final st = rag.stats;
    if (st != null) {
      // Trả lời thẳng câu hỏi về giá trước, ví dụ sân chỉ để tham khảo
      String k(num v) => '${v.round()}k';
      for (final g in [st, ...rag.moreStats]) {
        final u = g.unit;
        b.writeln('💵 **Giá ${g.label}** (${g.count} sân):\n');
        if (it.goldenHour) {
          b.writeln('• **Ca giờ vàng (16:00–22:00): trung bình ${k(g.avgHigh)}/$u**');
          b.writeln('• Khung giờ thường (ngoài ca vàng): trung bình ${k(g.avgLow)}/$u');
        } else {
          b.writeln('• **Khung giờ thường (ngoài ca vàng): trung bình ${k(g.avgLow)}/$u**');
          b.writeln('• Ca giờ vàng (16:00–22:00): trung bình ${k(g.avgHigh)}/$u');
        }
        b.writeln('• Thấp nhất ${k(g.minLow)}/$u • Cao nhất ${k(g.maxHigh)}/$u');
        b.writeln();
      }
    }

    if (rag.forecastText != null) {
      b.writeln(rag.forecastText!.replaceAll('## ', '').replaceAll('**', '').trim());
      b.writeln();
    }

    if (rag.matchedVenues.isNotEmpty) {
      final shown = st != null ? rag.matchedVenues.take(3).toList() : rag.matchedVenues;
      b.writeln(st != null
          ? '🎯 **Một số sân tham khảo:**\n'
          : '🎯 **Tìm thấy ${rag.matchedVenues.length} sân phù hợp:**\n');
      for (final v in shown) {
        b.writeln('• **${v.name}** (${RagService.sportLabel(v.type)} • ${v.district})');
        b.writeln('  📍 ${v.address}');
        b.writeln('  💵 **${v.price}** • ⏰ ${v.hours} • ⭐ ${v.rating}');
        if (st == null) b.writeln('  ${RagService.availabilityText(v, it.date, hour: it.hour)}');
        b.writeln();
      }
      b.writeln('👉 Bấm **"ĐẶT SÂN"** trên thẻ sân bên dưới để chọn giờ.');
    } else if (it.unknownArea != null) {
      b.writeln('😕 Hiện AloBooking **chưa có sân tại ${it.unknownArea}**. Hệ thống đang có sân ở **Hà Nội**: ${RagService.coverageText()}.');
      b.writeln('\n👉 Bạn thử hỏi theo quận/huyện gần nhất, ví dụ "sân cầu lông Gia Lâm" hoặc "sân bóng đá Long Biên".');
    } else if (it.wantsVenues) {
      b.writeln('😕 Hiện hệ thống **chưa có sân khớp** với yêu cầu của bạn. Thử đổi quận, môn thể thao hoặc mức giá, hoặc gọi Hotline/Zalo **$contactPhone** để được hỗ trợ.');
    }

    if (b.isEmpty) {
      return 'Mình có thể giúp bạn tìm sân (theo môn, quận, giá, giờ), xem lịch đã đặt, hướng dẫn đặt sân, thanh toán, khuyến mãi và chính sách hủy/dời lịch. Bạn muốn hỏi gì? Hỗ trợ trực tiếp: **$contactPhone**.';
    }
    return b.toString().trim();
  }

  // ── Dành cho trang quản trị: xem và thử model ──

  /// Các model trò chuyện mà khóa đang dùng nhìn thấy, mới nhất trước; null nếu không lấy được.
  static Future<List<GeminiModel>?> listModels() async {
    if (!reachable) return null;
    try {
      final res = await (hasApiKey
              ? http.get(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000'), headers: {'x-goog-api-key': apiKey})
              : http.get(Uri.parse('$proxyUrl/gemini'), headers: await Session.headers()))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return GeminiModel.chatModels(json.decode(res.body) as Map<String, dynamic>);
    } catch (e) {
      logError('Gemini.listModels', e);
      return null;
    }
  }

  /// Gửi một câu hỏi ngắn tới [model] bằng đúng cấu hình đang chỉnh, để biết model có chạy không trước khi lưu.
  static Future<({bool ok, String message})> testModel(String model, ChatbotConfig c) async {
    if (!reachable) return (ok: false, message: 'Chưa gọi được Gemini: cần đăng nhập, hoặc chạy ứng dụng với khóa riêng.');
    final body = json.encode({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt(c)}
        ]
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': 'Chào bạn, bạn giúp được gì cho khách đặt sân?'}
          ]
        }
      ],
      'generationConfig': {'temperature': c.temperature, 'maxOutputTokens': c.maxOutputTokens},
    });
    final watch = Stopwatch()..start();
    try {
      final res = await _generate(model, body, const Duration(seconds: 12));
      final seconds = (watch.elapsedMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',');
      if (res.statusCode == 200) {
        final text = _joinParts(json.decode(res.body)).trim();
        return text.isEmpty
            ? (ok: false, message: 'Model trả về rỗng. Tăng độ dài tối đa rồi thử lại.')
            : (ok: true, message: 'Chạy được, trả lời sau $seconds giây:\n${text.replaceAll('**', '')}');
      }
      return (
        ok: false,
        message: switch (res.statusCode) {
          429 => 'Lỗi 429: hết lượt, model phải bật thanh toán, hoặc vừa gọi quá nhiều lần.',
          503 => 'Lỗi 503: model đang quá tải, thử lại sau.',
          404 => 'Lỗi 404: khóa hiện tại không dùng được model này.',
          401 || 403 => 'Lỗi ${res.statusCode}: không có quyền gọi. Đăng nhập lại rồi thử.',
          _ => 'Lỗi ${res.statusCode} từ Gemini.',
        }
      );
    } on TimeoutException {
      return (ok: false, message: 'Quá 12 giây chưa trả lời. Chọn model này thì khách phải chờ rồi mới được chuyển sang bản dự phòng.');
    } catch (e) {
      logError('Gemini.testModel $model', e);
      return (ok: false, message: 'Không gọi được Gemini. Kiểm tra mạng rồi thử lại.');
    }
  }
}

/// Một model Gemini viết được câu trả lời.
class GeminiModel {
  final String id;
  const GeminiModel(this.id);

  /// Bí danh "-latest": Google tự trỏ sang bản mới nhất của dòng đó.
  bool get isLatestAlias => id.endsWith('-latest');

  double get _version => double.tryParse(RegExp(r'^gemini-(\d+(\.\d+)?)').firstMatch(id)?.group(1) ?? '') ?? 0;

  /// Lọc kết quả `models.list` của Google: chỉ giữ model trò chuyện (bỏ giọng nói, hình ảnh, robot...),
  /// bí danh "-latest" đứng đầu, còn lại phiên bản mới trước.
  static List<GeminiModel> chatModels(Map<String, dynamic> body) {
    final chat = RegExp(r'^gemini-(\d|flash|pro)');
    final other = RegExp(r'tts|image|audio|live|transcribe|computer-use|customtools|embedding');
    final list = [
      for (final m in (body['models'] as List? ?? const []).cast<Map<String, dynamic>>())
        if ((m['supportedGenerationMethods'] as List? ?? const []).contains('generateContent')) GeminiModel((m['name'] as String).split('/').last),
    ].where((m) => chat.hasMatch(m.id) && !other.hasMatch(m.id)).toList();
    list.sort((a, b) {
      if (a.isLatestAlias != b.isLatestAlias) return a.isLatestAlias ? -1 : 1;
      final byVersion = b._version.compareTo(a._version);
      return byVersion != 0 ? byVersion : a.id.compareTo(b.id);
    });
    return list;
  }
}
