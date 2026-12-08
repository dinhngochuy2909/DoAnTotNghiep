import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/contact.dart';
import '../models/venue.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/floating_chat_button.dart';
import '../widgets/venue_image_view.dart';
import '../services/ai/chatbot_config.dart';
import '../services/ai/gemini_service.dart';
import '../services/ai/rag_service.dart';
import '../services/weather/weather_service.dart';
import '../services/firestore_service.dart';
import 'visual_booking_screen.dart';
import 'venue_detail_screen.dart';
import '../services/log.dart';

// ─── MODEL TIN NHẮN ───
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final List<Venue> matchedVenues;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? time,
    this.matchedVenues = const [],
  }) : time = time ?? DateTime.now();
}

// ─── CHATBOT SCREEN ───
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with TickerProviderStateMixin {
  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  // Context data được cache lại để không phải load lại mỗi lần gửi
  Map<String, dynamic> _cachedContext = {};
  bool _contextLoaded = false;

  static const List<String> _suggestions = [
    'Sân Pickleball nào còn trống tối nay?',
    'Sân Cầu Lông Đống Đa giá rẻ nhất',
    'Trời mưa thì nên chọn sân nào?',
    'Thanh toán như thế nào?',
    'Chính sách hủy sân & dời lịch',
    'Đặt lịch cố định tháng giảm bao nhiêu?',
    'Sân Pickleball nào có máy bắn bóng?',
    'Sân Bóng Đá có đèn đêm Hà Đông',
    'Sân Tennis mở cửa muộn Ba Đình',
  ];

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  bool _hidingFab = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Chỉ ẩn nút trợ lý nổi khi màn này ở trên cùng: mở "Đặt sân" hay "Chi tiết" từ đây thì nút hiện lại.
    _hideFab(ModalRoute.isCurrentOf(context) ?? true);
  }

  /// Đổi bộ đếm sau khung hình để không setState giữa lúc đang dựng.
  void _hideFab(bool hide) {
    if (hide == _hidingFab) return;
    _hidingFab = hide;
    WidgetsBinding.instance.addPostFrameCallback((_) => FloatingChatButton.openScreens.value += hide ? 1 : -1);
  }

  Future<void> _initChat() async {
    // Hiển thị tin chào ngay lập tức
    _addAIMessage('Đang tải dữ liệu hệ thống và thời tiết Hà Nội...');

    // Load context
    await _loadContext();

    // Gửi lời chào thông minh
    _messages.clear();
    if (mounted) setState(() {});

    await _sendWelcomeMessage();
  }

  Future<void> _loadContext() async {
    try {
      final results = await Future.wait([
        FirestoreService.getSlots(),
        WeatherService.getCurrentWeather(),
        RagService.ensureLoaded(force: true),
        ChatbotConfig.load(),
      ]);

      final bookings = results[0] as List<BookingItem>;
      final weather = results[1] as WeatherData;
      // Model và cách trả lời do quản trị viên đặt; đọc lỗi thì giữ cấu hình đang có
      GeminiService.config = results[3] as ChatbotConfig? ?? GeminiService.config;

      _cachedContext = _buildContext(bookings, weather);
      _contextLoaded = true;
    } catch (e) {
      logError('chatbot_screen._loadContext', e);
      _cachedContext = _buildContext([], null);
      _contextLoaded = true;
    }
  }

  Map<String, dynamic> _buildContext(List<BookingItem> bookings, WeatherData? weather) {
    final now = DateTime.now();
    final todayStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayStr = '${yesterday.day.toString().padLeft(2, '0')}/${yesterday.month.toString().padLeft(2, '0')}/${yesterday.year}';

    // Thống kê đặt sân
    final todayBookings = bookings.where((b) => b.date == todayStr).toList();
    final yesterdayBookings = bookings.where((b) => b.date == yesterdayStr).toList();

    // Giờ cao điểm
    final hourCount = <int, int>{};
    for (final b in bookings) {
      try {
        final timeParts = b.time.split(' - ');
        if (timeParts.isNotEmpty) {
          final hour = int.tryParse(timeParts[0].split(':')[0]) ?? 0;
          hourCount[hour] = (hourCount[hour] ?? 0) + 1;
        }
      } catch (e) {
        logError('chatbot_screen._buildContext', e);
      }
    }
    final sortedHours = hourCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final peakHours = sortedHours.take(3).map((e) => '${e.key}h (${e.value} lượt)').toList();

    // Thống kê theo loại sân
    final venueTypeCount = <String, int>{};
    final cancelledCount = bookings.where((b) => b.status.contains('Hủy')).length;

    for (final b in bookings) {
      final type = _detectVenueType('${b.venueName} ${b.field}');
      venueTypeCount[type] = (venueTypeCount[type] ?? 0) + 1;
    }
    final sortedTypes = venueTypeCount.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final popularSport = sortedTypes.isNotEmpty ? sortedTypes.first.key : 'Chưa có dữ liệu';

    // Thống kê tuần
    final thisWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final thisWeekBookings = bookings.where((b) {
      try {
        final parts = b.date.split('/');
        if (parts.length == 3) {
          final d = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          return d.isAfter(thisWeekStart.subtract(const Duration(days: 1))) && d.isBefore(now.add(const Duration(days: 1)));
        }
      } catch (e) {
        logError('chatbot_screen._buildContext', e);
      }
      return false;
    }).length;

    // Tỷ lệ hủy
    final cancelRate = bookings.isNotEmpty
        ? (cancelledCount / bookings.length * 100).toStringAsFixed(1)
        : '0';

    // Thứ trong tuần
    const weekdays = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
    final weekday = weekdays[now.weekday - 1];
    final isWeekend = now.weekday == 6 || now.weekday == 7;

    // Ngày lễ
    final holiday = _detectHoliday(now);

    return {
      'thoi_gian_hien_tai': {
        'ngay': todayStr,
        'gio': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
        'thu': weekday,
        'cuoi_tuan': isWeekend,
        'ngay_le': holiday,
      },
      'thoi_tiet_ha_noi': weather?.toMap() ?? {
        'trang_thai': 'Không lấy được dữ liệu thời tiết',
        'nhiet_do': 'N/A',
        'do_am': 'N/A',
      },
      'thong_ke_dat_san': {
        'tong_don_hom_nay': todayBookings.length,
        'tong_don_hom_qua': yesterdayBookings.length,
        'tong_don_tuan_nay': thisWeekBookings,
        'tong_don_toan_he_thong': bookings.length,
        'ty_le_huy': '$cancelRate%',
        'gio_cao_diem': peakHours,
        'loai_san_pho_bien': popularSport,
        'phan_loai_theo_san': sortedTypes.take(4).map((e) => '${e.key}: ${e.value} lượt').toList(),
      },
    };
  }

  String _detectVenueType(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('pickleball')) return 'Pickleball';
    if (lower.contains('cầu lông') || lower.contains('badminton')) return 'Cầu lông';
    if (lower.contains('bóng đá') || lower.contains('football') || lower.contains('soccer')) return 'Bóng đá';
    if (lower.contains('tennis')) return 'Tennis';
    if (lower.contains('bóng rổ') || lower.contains('basketball')) return 'Bóng rổ';
    return 'Khác';
  }

  String _detectHoliday(DateTime date) {
    // Ngày lễ dương lịch
    if (date.month == 1 && date.day == 1) return 'Tết Dương Lịch 🎊';
    if (date.month == 4 && date.day == 30) return 'Ngày Giải Phóng Miền Nam 🇻🇳';
    if (date.month == 5 && date.day == 1) return 'Quốc Tế Lao Động 👷';
    if (date.month == 9 && date.day == 2) return 'Quốc Khánh Việt Nam 🇻🇳';
    if (date.month == 12 && date.day == 25) return 'Giáng Sinh 🎄';

    // Kiểm tra gần lễ (trong vòng 3 ngày)
    final upcoming = [
      DateTime(date.year, 1, 1),
      DateTime(date.year, 4, 30),
      DateTime(date.year, 5, 1),
      DateTime(date.year, 9, 2),
    ];
    for (final holiday in upcoming) {
      final diff = holiday.difference(date).inDays;
      if (diff > 0 && diff <= 3) {
        return 'Sắp đến ngày lễ (còn $diff ngày)';
      }
    }

    return 'Không có ngày lễ';
  }

  Future<void> _sendWelcomeMessage() async {
    final now = DateTime.now();
    const weekdays = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
    final weekday = weekdays[now.weekday - 1];
    final isWeekend = now.weekday >= 6;

    final todayBookings = _cachedContext['thong_ke_dat_san']?['tong_don_hom_nay'] ?? 0;
    final weather = _cachedContext['thoi_tiet_ha_noi'] ?? {};
    final temp = weather['nhiet_do'] ?? 'N/A';
    final weatherDesc = weather['trang_thai'] ?? 'không xác định';

    final greeting = _buildGreeting(now.hour);

    final venueCount = RagService.venueCount;
    final welcomeMsg = '''$greeting! Mình là **trợ lý đặt sân AloBooking**.

**Hôm nay:** $weekday, ${now.day}/${now.month}/${now.year}
**Thời tiết Hà Nội:** $temp | $weatherDesc
**Đặt sân hôm nay:** **$todayBookings đơn**${isWeekend ? '\nCuối tuần, sân thường kín nhanh, nên đặt sớm.' : ''}

Mình đọc trực tiếp dữ liệu hệ thống${venueCount > 0 ? ' (**$venueCount sân** đang hoạt động)' : ''} để trả lời về:
• Tìm sân theo môn, quận, giá, giờ mở cửa, tiện ích
• Lịch đã đặt của từng sân
• Thanh toán, khuyến mãi
• Hủy/dời lịch, đặt cố định theo tháng

Bạn cần tìm sân nào?''';

    _addAIMessage(welcomeMsg);
  }

  String _buildGreeting(int hour) {
    if (hour < 6) return 'Chào đêm khuya';
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 14) return 'Chào buổi trưa';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  void _addAIMessage(String text) {
    if (!mounted) return;
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: false));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading) return;

    final userMsg = text.trim();
    _textController.clear();

    // Lịch sử hội thoại (trước tin nhắn hiện tại), bỏ lời chào đầu tiên
    final turns = _messages
        .skip(1)
        .map((m) => ChatTurn(m.isUser, m.text))
        .toList();
    final userHistory = turns.where((t) => t.isUser).map((t) => t.text).toList();

    setState(() {
      _messages.add(ChatMessage(text: userMsg, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    if (!_contextLoaded) {
      await _loadContext();
    }

    String aiResponse;
    List<Venue> matchedVenues = const [];
    try {
      // Truy xuất từ dữ liệu thật (sân đã duyệt + lịch đặt trên Firestore)
      // Bước 1: LLM hiểu câu hỏi (có lịch sử) → bộ lọc; lỗi thì dùng luật cứng
      final llmIntent = await GeminiService.understand(userMsg, history: turns);
      final rag = await RagService.retrieve(userMsg, history: userHistory, llmIntent: llmIntent);
      matchedVenues = rag.matchedVenues;
      aiResponse = await GeminiService.answer(
        userMsg,
        rag: rag,
        history: turns,
        liveContext: {
          'thoi_gian': _cachedContext['thoi_gian_hien_tai'],
          // Thời tiết mới nhất (có cache 10 phút) kèm dự báo, để trả lời "chiều mai có mưa không"
          'thoi_tiet_ha_noi': (await WeatherService.getCurrentWeather()).toMap(),
        },
      );
    } catch (e) {
      logError('chatbot_screen._sendMessage', e);
      aiResponse =
          'Xin lỗi, mình chưa tải được dữ liệu lúc này. Bạn thử lại sau hoặc gọi Hotline/Zalo **$contactPhone** nhé.';
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
        _messages.add(ChatMessage(
          text: aiResponse,
          isUser: false,
          matchedVenues: matchedVenues,
        ));
      });
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _hideFab(false);
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Xóa hội thoại và đọc lại dữ liệu hệ thống.
  Future<void> _newChat() async {
    setState(() {
      _messages.clear();
      _contextLoaded = false;
      _cachedContext = {};
      _isLoading = false;
    });
    await _initChat();
  }

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final wide = AppNav.isWide(context);
    final chat = Column(
      children: [
        if (!wide) _buildSuggestionChips(),
        Expanded(child: _buildMessageList()),
        _buildInputBar(),
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: wide ? const AppTopNav() : _buildPhoneAppBar(),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_buildSidebar(), Expanded(child: chat)],
            )
          : chat,
    );
  }

  PreferredSizeWidget _buildPhoneAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      shape: const Border(bottom: BorderSide(color: AppColors.line)),
      leading: IconButton(
        key: const ValueKey('chat-back'),
        tooltip: 'Quay lại',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.maybePop(context),
      ),
      titleSpacing: 0,
      title: const Text(
        'Trợ lý đặt sân AI',
        style: TextStyle(color: AppColors.ink, fontSize: 16, fontWeight: FontWeight.w800),
      ),
      actions: [
        IconButton(
          key: const ValueKey('chat-new'),
          tooltip: 'Cuộc trò chuyện mới',
          style: IconButton.styleFrom(backgroundColor: AppColors.primarySoft, foregroundColor: AppColors.primaryDeep),
          icon: const Icon(Icons.add_rounded),
          onPressed: _newChat,
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  /// Thanh bên trên máy tính: quay lại, cuộc trò chuyện mới và câu hỏi gợi ý.
  Widget _buildSidebar() {
    return Container(
      width: 288,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.line)),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('chat-back'),
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Quay lại'),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Trợ lý đặt sân', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('chat-new'),
            onPressed: _newChat,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Cuộc trò chuyện mới'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep, minimumSize: const Size(0, 44)),
          ),
          const SizedBox(height: 20),
          const Text('Câu hỏi gợi ý', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.muted)),
          const SizedBox(height: 8),
          for (var i = 0; i < _suggestions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  key: ValueKey('chat-suggest-$i'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => _sendMessage(_suggestions[i]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Text(_suggestions[i], style: const TextStyle(fontSize: 13, color: AppColors.body)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Câu hỏi gợi ý trên điện thoại: một hàng cuộn ngang.
  Widget _buildSuggestionChips() {
    return Container(
      color: AppColors.surface,
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _suggestions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) => OutlinedButton(
          key: ValueKey('chat-suggest-$i'),
          onPressed: () => _sendMessage(_suggestions[i]),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.body,
            shape: const StadiumBorder(),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text(_suggestions[i], style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }

  Widget _buildMessageList() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = AppNav.sidePadding(constraints.maxWidth, maxWidth: 900, min: 12);
        final width = constraints.maxWidth - side * 2;
        return ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(side, 14, side, 8),
          itemCount: _messages.length + (_isLoading ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _messages.length) return _buildTypingIndicator();
            return _buildMessageBubble(_messages[index], width);
          },
        );
      },
    );
  }

  Widget _botAvatar() => Container(
        width: 30,
        height: 30,
        margin: const EdgeInsets.only(right: 8, top: 2),
        decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
        child: const Icon(Icons.smart_toy_outlined, color: AppColors.primaryDeep, size: 17),
      );

  /// [width]: bề rộng vùng hội thoại.
  Widget _buildMessageBubble(ChatMessage message, double width) {
    final isUser = message.isUser;
    final time = '${message.time.hour.toString().padLeft(2, '0')}:${message.time.minute.toString().padLeft(2, '0')}';
    final room = isUser ? width : width - 38;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _botAvatar(),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(maxWidth: math.min(isUser ? room * 0.82 : room, 640)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primaryDeep : AppColors.surface,
                    border: isUser ? null : Border.all(color: AppColors.line),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(AppRadius.lg),
                      topRight: const Radius.circular(AppRadius.lg),
                      bottomLeft: Radius.circular(isUser ? AppRadius.lg : 4),
                      bottomRight: Radius.circular(isUser ? 4 : AppRadius.lg),
                    ),
                  ),
                  child: _buildMessageText(message.text, isUser),
                ),
                if (!isUser && message.matchedVenues.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildMatchedVenues(message.matchedVenues, room),
                ],
                Padding(
                  padding: const EdgeInsets.only(top: 3, left: 2, right: 2),
                  child: Text(time, style: const TextStyle(color: AppColors.faint, fontSize: 10.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sân tìm được: màn rộng xếp thẻ có ảnh theo hàng, màn hẹp xếp thẻ ngang theo cột.
  Widget _buildMatchedVenues(List<Venue> venues, double width) {
    if (width < 520) {
      return Column(
        children: [
          for (final v in venues) Padding(padding: const EdgeInsets.only(bottom: 8), child: _venueRow(v)),
        ],
      );
    }
    final columns = ((width + 10) / 210).floor().clamp(2, 4);
    final cardWidth = math.min((width - 10 * (columns - 1)) / columns, 240.0);
    return Wrap(spacing: 10, runSpacing: 10, children: [for (final v in venues) _venueCard(v, cardWidth)]);
  }

  static const _sportNames = {
    'badminton': 'Cầu lông',
    'pickleball': 'Pickleball',
    'football': 'Bóng đá',
    'tennis': 'Tennis',
    'basketball': 'Bóng rổ',
  };

  static String _where(Venue v) => v.distance.isEmpty ? v.district : '${v.district} · ${v.distance}';

  BoxDecoration get _venueBox => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      );

  Widget _photoTag(Widget child, Color background) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: child,
      );

  Widget _venueCard(Venue venue, double width) {
    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: _venueBox,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 108,
                width: width,
                child: VenueImageView(imageUrl: venue.displayImage, fit: BoxFit.cover, width: width, height: 108),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: _photoTag(
                  Text(
                    _sportNames[venue.type.toLowerCase()] ?? 'Thể thao',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                  AppColors.surface,
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: _photoTag(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: AppColors.cta, size: 13),
                      const SizedBox(width: 3),
                      Text(
                        venue.ratingLabel,
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const Color(0xC70F172A),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  venue.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  _where(venue),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  venue.price,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _bookButton(venue)),
                    const SizedBox(width: 6),
                    _detailButton(venue),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _venueRow(Venue venue) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: _venueBox,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              width: 72,
              height: 72,
              child: VenueImageView(imageUrl: venue.displayImage, fit: BoxFit.cover, width: 72, height: 72),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  venue.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_where(venue)} · ${venue.price}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [_bookButton(venue), _detailButton(venue)]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _smallButtonText = TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 12, fontWeight: FontWeight.w700);

  Widget _bookButton(Venue venue) => FilledButton(
        onPressed: () => _open(VisualBookingScreen(venue: venue)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.cta,
          foregroundColor: AppColors.ink,
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: _smallButtonText,
        ),
        child: const Text('Đặt sân'),
      );

  Widget _detailButton(Venue venue) => OutlinedButton(
        onPressed: () => _open(VenueDetailScreen(venue: venue)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDeep,
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: _smallButtonText,
        ),
        child: const Text('Chi tiết'),
      );

  Widget _buildMessageText(String text, bool isUser) {
    final baseColor = isUser ? Colors.white : AppColors.ink;
    final boldColor = isUser ? Colors.white : AppColors.primaryDeep;
    final base = TextStyle(color: baseColor, fontSize: 13.5, height: 1.5);
    final bold = TextStyle(color: boldColor, fontSize: 13.5, fontWeight: FontWeight.bold, height: 1.5);

    final spans = <InlineSpan>[];
    final boldRe = RegExp(r'\*\*(.+?)\*\*');
    final lines = text.split('\n');

    for (var i = 0; i < lines.length; i++) {
      var line = lines[i];

      // Gạch đầu dòng markdown (* / - / •), thụt lề theo cấp
      final m = RegExp(r'^(\s*)([*\-•])\s+(.*)$').firstMatch(line);
      if (m != null) {
        final level = (m.group(1)!.length / 2).floor().clamp(0, 3);
        final bullet = level == 0 ? '•' : '◦';
        line = '${'    ' * level}$bullet ${m.group(3)}';
      }

      var last = 0;
      for (final bm in boldRe.allMatches(line)) {
        if (bm.start > last) spans.add(TextSpan(text: _stripMd(line.substring(last, bm.start)), style: base));
        spans.add(TextSpan(text: bm.group(1), style: bold));
        last = bm.end;
      }
      if (last < line.length) spans.add(TextSpan(text: _stripMd(line.substring(last)), style: base));
      if (i < lines.length - 1) spans.add(TextSpan(text: '\n', style: base));
    }

    return SelectableText.rich(TextSpan(children: spans));
  }

  /// Bỏ các ký tự markdown còn sót (*, _, #) để không hiện dấu thô.
  String _stripMd(String s) =>
      s.replaceAll(RegExp(r'^#{1,6}\s*'), '').replaceAll('*', '').replaceAll('`', '');

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _botAvatar(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDot(0),
                const SizedBox(width: 4),
                _buildDot(150),
                const SizedBox(width: 4),
                _buildDot(300),
                const SizedBox(width: 8),
                const Text('Đang tra cứu dữ liệu...', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int delayMs) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return AnimatedContainer(
          duration: Duration(milliseconds: 300 + delayMs),
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.4 + value * 0.6),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }

  Widget _buildInputBar() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: color),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('chat-input'),
                    controller: _textController,
                    enabled: !_isLoading,
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendMessage,
                    style: const TextStyle(fontSize: 14, color: AppColors.ink),
                    decoration: InputDecoration(
                      hintText: 'Hỏi về sân, giá, lịch đặt, chính sách...',
                      hintStyle: const TextStyle(color: AppColors.faint, fontSize: 13.5),
                      filled: true,
                      fillColor: AppColors.bg,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      enabledBorder: border(AppColors.line),
                      disabledBorder: border(AppColors.line),
                      focusedBorder: border(AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const ValueKey('chat-send'),
                  tooltip: 'Gửi',
                  onPressed: _isLoading ? null : () => _sendMessage(_textController.text),
                  style: IconButton.styleFrom(backgroundColor: AppColors.primaryDeep, minimumSize: const Size(44, 44)),
                  icon: Icon(_isLoading ? Icons.hourglass_top_rounded : Icons.send_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
