import 'dart:async';

import 'package:flutter/material.dart';

import '../data/venue_photos.dart';
import '../models/news_post.dart';
import '../models/venue.dart';
import '../services/booking_slots.dart';
import '../services/explore_highlights.dart';
import '../services/firestore_service.dart';
import '../services/news_feed.dart';
import '../services/weather/weather_service.dart';
import '../widgets/news_visuals.dart';
import '../widgets/venue_image_view.dart';
import 'news_detail_screen.dart';
import 'venue_detail_screen.dart';
import 'venue_finder_screen.dart';
import '../services/log.dart';

part 'explore/explore_hero.dart';
part 'explore/explore_discover.dart';
part 'explore/explore_news.dart';

/// Dữ liệu một lần tải dòng tin: tin admin đăng, đánh giá của khách, và cờ báo tải lỗi một phần/toàn bộ.
typedef NewsBundle = ({
  List<NewsPost> posts,
  List<ReviewItem> reviews,
  bool failed,
});
typedef NewsLoader = Future<NewsBundle> Function();
typedef WeatherLoader = Future<WeatherData> Function();

Future<NewsBundle> _loadFromFirestore() async {
  FirestoreService.lastLoadFailed = false;
  final r = await Future.wait<Object?>([
    FirestoreService.getNews(),
    FirestoreService.getAllReviews(),
  ]);
  return (
    posts: r[0] as List<NewsPost>,
    reviews: r[1] as List<ReviewItem>,
    failed: FirestoreService.lastLoadFailed,
  );
}

/// Màn hình KHÁM PHÁ: dòng tin cập nhật những điều mới của AloBooking — ưu đãi, sự kiện, thông báo do admin đăng,
/// cùng sân mới được duyệt và đánh giá mới của khách (tự sinh từ dữ liệu thật, không có tin nào bịa).
class ExploreScreen extends StatefulWidget {
  final List<Venue> venues;

  /// Chỉ dùng khi kiểm thử: thay cho việc đọc Firestore / đồng hồ hệ thống.
  final NewsLoader? newsLoader;
  final WeatherLoader? weatherLoader;
  final DateTime? now;

  /// Chỉ dùng khi kiểm thử: bật tự chuyển ảnh banner theo chu kỳ này. Bình thường ảnh tự chuyển mỗi 6 giây
  /// và tắt khi đã cố định giờ (kiểm thử) hoặc khi người dùng bật "giảm chuyển động".
  final Duration? heroInterval;

  const ExploreScreen({
    super.key,
    required this.venues,
    this.newsLoader,
    this.weatherLoader,
    this.now,
    this.heroInterval,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const _green = Color(0xFF0369A1);
  static const _ink = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _line = Color(0xFFE2E8F0);

  /// Các ảnh nền xoay vòng ở banner đầu trang, mỗi môn một ảnh (đều lấy từ kho ảnh minh họa).
  static final List<String> _heroPhotos = [
    for (final (sport, rank) in const [
      ('football', 23),
      ('badminton', 21),
      ('tennis', 33),
      ('pickleball', 7),
      ('basketball', 24),
    ])
      VenuePhotos.pick(sport, rank).replaceFirst('w=800&h=450', 'w=1200&h=520'),
  ];

  /// Thứ tự các nhãn lọc.
  static const _filterOrder = [
    NewsKind.promo,
    NewsKind.event,
    NewsKind.newVenue,
    NewsKind.update,
    NewsKind.notice,
    NewsKind.sport,
    NewsKind.review,
  ];

  /// Nội dung dài hơn mức này thì thu gọn và có nút "Xem thêm".
  static const _collapseOver = 200;

  late DateTime _now;

  /// Đồng hồ cập nhật mỗi 30 giây cho thẻ giờ vàng và lời chào (không dùng cho nhãn "x giờ trước" của tin).
  late DateTime _clock;
  Timer? _tick;
  Timer? _heroTimer;
  int _heroIndex = 0;
  bool _loading = true;
  bool _failed = false;
  List<NewsEntry> _entries = const [];
  List<ReviewItem> _reviews = const [];
  List<FeaturedVenue> _featured = const [];
  WeatherData? _weather;
  NewsKind? _kind;
  final Set<String> _expanded = {};

  late final Map<int, Venue> _venueById = {
    for (final v in widget.venues) v.id: v,
  };

  @override
  void initState() {
    super.initState();
    _now = widget.now ?? DateTime.now();
    _clock = _now;
    // Khi kiểm thử đã cố định giờ thì không chạy đồng hồ.
    if (widget.now == null) {
      _tick = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() => _clock = DateTime.now());
      });
    }
    final slide =
        widget.heroInterval ??
        (widget.now == null ? const Duration(seconds: 6) : null);
    if (slide != null) {
      _heroTimer = Timer.periodic(slide, (_) {
        if (!mounted) return;
        if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return;
        setState(() => _heroIndex = (_heroIndex + 1) % _heroPhotos.length);
      });
    }
    _load();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _heroTimer?.cancel();
    super.dispose();
  }

  /// Thời tiết thật của Hà Nội cho lời chào ở banner. Tải riêng, lỗi thì chỉ ẩn phần thời tiết.
  Future<void> _loadWeather() async {
    try {
      final w =
          await (widget.weatherLoader ?? WeatherService.getCurrentWeather)();
      if (mounted) setState(() => _weather = w);
    } catch (e) {
      logError('explore_screen._loadWeather', e);
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    _loadWeather();
    NewsBundle b;
    try {
      b = await (widget.newsLoader ?? _loadFromFirestore)();
    } catch (e) {
      logError('explore_screen._load', e);
      b = (
        posts: const <NewsPost>[],
        reviews: const <ReviewItem>[],
        failed: true,
      );
    }
    if (!mounted) return;
    final now = widget.now ?? DateTime.now();
    setState(() {
      _now = now;
      _failed = b.failed;
      _reviews = b.reviews;
      _featured = ExploreHighlights.featured(
        venues: widget.venues,
        reviews: b.reviews,
      );
      _entries = NewsFeed.build(
        posts: b.posts,
        venues: widget.venues,
        reviews: b.reviews,
        now: now,
      );
      _loading = false;
    });
  }

  List<NewsEntry> get _visible => _kind == null
      ? _entries
      : _entries.where((e) => e.kind == _kind).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'KHÁM PHÁ',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 20,
            fontStyle: FontStyle.italic,
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('news-refresh'),
            tooltip: 'Tải lại',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _green,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              sliver: SliverList(delegate: SliverChildListDelegate(_items())),
            ),
          ],
        ),
      ),
    );
  }

  /// Giữ cột tin ở bề rộng dễ đọc trên màn hình lớn.
  Widget _narrow(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );

  List<Widget> _items() {
    // Lần tải đầu chưa có tin: banner và khung xương thay cho vòng quay trống trơn.
    if (_loading && _entries.isEmpty) {
      return [_narrow(_hero()), _narrow(_skeleton())];
    }

    final out = <Widget>[
      _narrow(_hero()),
      if (!_loading) _narrow(_stats()),
      if (!_loading && _kind == null) ...[
        _narrow(_planSection()),
        _narrow(_sportTiles()),
        _narrow(_districtTiles()),
        if (_featured.isNotEmpty) _narrow(_featuredSection()),
      ],
      _narrow(_filters()),
    ];
    if (_failed && _entries.isNotEmpty) out.add(_narrow(_failedBanner()));

    final list = _visible;
    if (list.isEmpty) {
      out.add(_narrow(_emptyState()));
      return out;
    }

    // Tin đứng đầu danh sách (nếu có ảnh bìa) được trình bày lớn hơn để thành điểm nhấn.
    final featuredId = list.first.kind == NewsKind.review
        ? null
        : list.first.id;

    var revealIndex = 0;
    final pinned = list.where((e) => e.pinned).toList();
    if (pinned.isNotEmpty) {
      out.add(_narrow(_heading('Tin ghim', icon: Icons.push_pin_outlined)));
      for (final e in pinned) {
        out.add(
          _narrow(
            _Reveal(
              key: ValueKey('reveal-${e.id}'),
              index: revealIndex++,
              child: _card(e, featured: e.id == featuredId),
            ),
          ),
        );
      }
    }

    String? lastDay;
    for (final e in list.where((e) => !e.pinned)) {
      final day = NewsFeed.dayLabel(e.time, _now);
      final key = '${e.time.year}-${e.time.month}-${e.time.day}';
      if (key != lastDay) {
        out.add(_narrow(_heading(day)));
        lastDay = key;
      }
      out.add(
        _narrow(
          _Reveal(
            key: ValueKey('reveal-${e.id}'),
            index: revealIndex++,
            child: _card(e, featured: e.id == featuredId),
          ),
        ),
      );
    }
    return out;
  }

  static const _gold = Color(0xFFF59E0B);

  /// Tên đầy đủ của ngày trong lịch thời tiết: "Hôm nay", "Ngày mai", "Thứ ba, 24/11".
  String _dayName(DateTime d) {
    final today = DateTime(_clock.year, _clock.month, _clock.day);
    final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Ngày mai';
    const names = [
      'Thứ hai',
      'Thứ ba',
      'Thứ tư',
      'Thứ năm',
      'Thứ sáu',
      'Thứ bảy',
      'Chủ nhật',
    ];
    return '${names[d.weekday - 1]}, ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  }

  /// Lịch thời tiết 7 ngày từ dữ liệu thật; null khi không lấy được thời tiết thật.
  Widget? _weekStrip() {
    final w = _weather;
    if (w == null || !w.isLive || w.daily.isEmpty) return null;
    final days = w.daily;
    final best = ExploreHighlights.bestDay(days);
    final today = DateTime(_clock.year, _clock.month, _clock.day);

    const tagText = {
      RainTag.fine: 'Đẹp trời',
      RainTag.maybe: 'Có thể mưa',
      RainTag.likely: 'Dễ mưa',
    };
    const tagColor = {
      RainTag.fine: Color(0xFF15803D),
      RainTag.maybe: Color(0xFFB45309),
      RainTag.likely: Color(0xFFB91C1C),
    };

    return Column(
      key: const ValueKey('news-week'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.calendar_month_outlined, size: 18, color: _green),
            SizedBox(width: 8),
            Text(
              'Ngày nào ra sân đẹp?',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = days[i];
              final tag = ExploreHighlights.rainTag(d);
              final isBest = identical(d, best);
              final isToday =
                  DateTime(d.date.year, d.date.month, d.date.day) == today;
              return Container(
                key: ValueKey(
                  'news-day-${d.date.year}-${d.date.month}-${d.date.day}',
                ),
                width: 82,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isBest ? const Color(0xFFF0F9FF) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isBest ? const Color(0xFF16A34A) : _line,
                    width: isBest ? 2 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      isToday ? 'Hôm nay' : ExploreHighlights.dayShort(d.date),
                      style: TextStyle(
                        color: _ink,
                        fontSize: 12.5,
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${d.date.day.toString().padLeft(2, '0')}/${d.date.month.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: _grey, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 28,
                      child: Center(child: SkyIcon(d.sky, size: 24)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.tempMax.round()}°/${d.tempMin.round()}°',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.water_drop_outlined,
                          size: 12,
                          color: Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${d.rainProb}%',
                          style: const TextStyle(
                            color: Color(0xFF2563EB),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      tagText[tag]!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: tagColor[tag],
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isBest)
                      const Text(
                        '★ Đẹp nhất',
                        style: TextStyle(
                          color: Color(0xFF0369A1),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          best == null
              ? 'Tuần này ngày nào cũng có khả năng mưa từ 40%: hãy ưu tiên sân có mái che.'
              : 'Ngày đẹp nhất để ra sân: ${_dayName(best.date)} (khả năng mưa ${best.rainProb}%).',
          key: const ValueKey('news-week-best'),
          style: const TextStyle(
            color: Color(0xFF334155),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  static String _fmt(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: _line),
    boxShadow: const [
      BoxShadow(color: Color(0x0F0F172A), blurRadius: 14, offset: Offset(0, 6)),
    ],
  );
}

/// Thẻ hiện dần (mờ -> rõ, trượt lên nhẹ) với độ trễ theo thứ tự; thẻ ở xa chỉ chạy khi cuộn tới.
/// Người dùng bật "giảm chuyển động" thì hiện ngay, không hiệu ứng.
class _Reveal extends StatelessWidget {
  final int index;
  final Widget child;

  const _Reveal({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    final delay = index.clamp(0, 5) * 80;
    final total = 420 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 18),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Phóng ảnh lên một chút khi rê chuột (máy tính), tự cắt phần tràn.
class _HoverZoom extends StatefulWidget {
  final Widget child;

  const _HoverZoom({required this.child});

  @override
  State<_HoverZoom> createState() => _HoverZoomState();
}

class _HoverZoomState extends State<_HoverZoom> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: ClipRect(
        child: AnimatedScale(
          scale: _hover ? 1.05 : 1,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Nhấp nháy nhẹ cho khung xương khi đang tải. Bật "giảm chuyển động" thì đứng yên.
class _Pulse extends StatefulWidget {
  final Widget child;

  const _Pulse({super.key, required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.45,
        end: 1,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}
