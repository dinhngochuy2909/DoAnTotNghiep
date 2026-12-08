import 'package:flutter/material.dart';

import '../models/venue.dart';
import '../services/explore_highlights.dart';
import '../services/firestore_service.dart';
import '../services/log.dart';
import '../services/news_feed.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';
import '../widgets/venue_image_view.dart';
import 'venue_detail_screen.dart';
import 'visual_booking_screen.dart';

/// Cách xếp hạng ở màn Nổi bật. Chỉ dùng số có thật: điểm đánh giá đang lưu và giá niêm yết.
enum FeaturedSort { rating, price }

/// Màn hình NỔI BẬT: bục ba sân đứng đầu và bảng xếp hạng tiếp theo, lọc được theo môn.
class FeaturedScreen extends StatefulWidget {
  final List<Venue> venues;

  /// Danh sách sân yêu thích dùng chung với trang chủ (thả tim ở trang chi tiết thì trang chủ cũng thấy).
  final Set<int>? favorites;

  /// Nơi lấy đánh giá của khách để ghi số lượt đánh giá; thay được trong kiểm thử.
  final Future<List<ReviewItem>> Function()? loadReviews;

  const FeaturedScreen({super.key, required this.venues, this.favorites, this.loadReviews});

  /// Số sân tối đa trong bảng xếp hạng.
  static const maxRanked = 10;

  /// Chỉ xếp hạng cụm sân đặt được thật trên AloBooking: đã duyệt, không phải sân minh họa hay địa điểm lấy từ
  /// dữ liệu mở, và có niêm yết giá.
  static List<Venue> rank(List<Venue> venues, FeaturedSort sort, {String sport = 'all', Map<int, int> reviewCounts = const {}}) {
    final pool = venues
        .where((v) => NewsFeed.isPublic(v) && !v.isImportedListing && v.hasListedPrice)
        .where((v) => sport == 'all' || v.type == sport)
        .where((v) => sort != FeaturedSort.rating || v.rating > 0)
        .toList();
    int reviews(Venue v) => reviewCounts[v.id] ?? 0;
    int price(Venue v) => ExploreHighlights.lowestPrice(v) ?? 1 << 30;
    int byRating(Venue a, Venue b) {
      var c = b.rating.compareTo(a.rating);
      if (c == 0) c = reviews(b).compareTo(reviews(a));
      return c != 0 ? c : a.name.compareTo(b.name);
    }

    pool.sort(sort == FeaturedSort.rating
        ? byRating
        : (a, b) {
            final c = price(a).compareTo(price(b));
            return c != 0 ? c : byRating(a, b);
          });
    return pool.take(maxRanked).toList();
  }

  @override
  State<FeaturedScreen> createState() => _FeaturedScreenState();
}

class _FeaturedScreenState extends State<FeaturedScreen> {
  static const _sports = [
    ('all', 'Tất cả môn'),
    ('badminton', 'Cầu lông'),
    ('pickleball', 'Pickleball'),
    ('football', 'Bóng đá'),
    ('tennis', 'Tennis'),
    ('basketball', 'Bóng rổ'),
  ];

  var _sort = FeaturedSort.rating;
  var _sport = 'all';
  var _reviewCounts = <int, int>{};
  late final Set<int> _favorites = widget.favorites ?? <int>{};

  @override
  void initState() {
    super.initState();
    _loadReviewCounts();
  }

  Future<void> _loadReviewCounts() async {
    try {
      final reviews = await (widget.loadReviews ?? FirestoreService.getAllReviews)();
      final counts = <int, int>{};
      for (final r in reviews) {
        counts[r.venueId] = (counts[r.venueId] ?? 0) + 1;
      }
      if (mounted) setState(() => _reviewCounts = counts);
    } catch (e) {
      // Không đọc được đánh giá thì chỉ thiếu số lượt đánh giá, bảng xếp hạng vẫn dùng được
      logError('featured_screen._loadReviewCounts', e);
    }
  }

  void _openDetail(Venue v) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VenueDetailScreen(
          venue: v,
          isFavorite: _favorites.contains(v.id),
          onToggleFavorite: (id) {
            if (!_favorites.remove(id)) _favorites.add(id);
          },
        ),
      ),
    );
  }

  void _openBooking(Venue v) => Navigator.push(context, MaterialPageRoute(builder: (_) => VisualBookingScreen(venue: v)));

  static String _sportLabel(String type) => _sports.firstWhere((s) => s.$1 == type, orElse: () => (type, 'Thể thao')).$2;

  /// Dòng bằng chứng cho thứ hạng: điểm đánh giá hoặc giá thấp nhất.
  String _metric(Venue v) {
    if (_sort == FeaturedSort.price) {
      final low = ExploreHighlights.lowestPrice(v) ?? 0;
      return 'từ ${low ~/ 1000}k';
    }
    return v.rating.toStringAsFixed(1);
  }

  static const _star = Icon(Icons.star_rounded, size: 14, color: AppColors.cta);

  String _reviewText(Venue v) {
    final n = _reviewCounts[v.id] ?? 0;
    return n == 0 ? '' : ' · $n đánh giá';
  }

  @override
  Widget build(BuildContext context) {
    final ranked = FeaturedScreen.rank(widget.venues, _sort, sport: _sport, reviewCounts: _reviewCounts);
    final wide = AppNav.isWide(context);
    final width = MediaQuery.sizeOf(context).width;
    final side = AppNav.sidePadding(width, maxWidth: 1100, min: wide ? 24 : 16);
    final padding = EdgeInsets.symmetric(horizontal: side);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: wide
          ? AppTopNav(current: AppSection.featured, venues: AppNav.fallback(widget.venues))
          : AppBar(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
              shape: const Border(bottom: BorderSide(color: AppColors.line)),
              title: const Text('Nổi bật', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.ink)),
            ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(padding: padding.copyWith(top: wide ? 28 : 14), sliver: SliverToBoxAdapter(child: _header(wide))),
          if (ranked.isEmpty)
            SliverToBoxAdapter(child: _empty())
          else ...[
            SliverPadding(
              padding: padding.copyWith(top: 20),
              sliver: SliverToBoxAdapter(child: _podium(ranked.take(3).toList())),
            ),
            if (ranked.length > 3)
              SliverPadding(
                padding: padding.copyWith(top: 20),
                sliver: SliverToBoxAdapter(child: _rest(ranked, wide)),
              ),
          ],
          SliverPadding(padding: padding.copyWith(top: 16, bottom: 28), sliver: SliverToBoxAdapter(child: _note())),
        ],
      ),
    );
  }

  // ───────────────────────── Phần đầu và bộ lọc ─────────────────────────

  Widget _header(bool wide) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide) const Text('Nổi bật', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink)),
        Text('Bảng xếp hạng sân',
            style: TextStyle(fontSize: wide ? 14 : 20, fontWeight: wide ? FontWeight.w500 : FontWeight.w800, color: wide ? AppColors.muted : AppColors.ink)),
        if (!wide)
          const Text('Theo điểm đánh giá hoặc giá niêm yết', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [Expanded(child: title), SizedBox(width: 300, child: _sortToggle())],
          )
        else ...[
          title,
          const SizedBox(height: 12),
          _sortToggle(),
        ],
        const SizedBox(height: 14),
        _sportChips(),
      ],
    );
  }

  Widget _sortToggle() {
    Widget button(FeaturedSort value, IconData icon, String label) {
      final on = _sort == value;
      return Expanded(
        child: InkWell(
          key: ValueKey('featured-sort-${value.name}'),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () => setState(() => _sort = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: on ? AppColors.primaryDeep : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: on ? Colors.white : AppColors.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: on ? Colors.white : AppColors.body)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(children: [
        button(FeaturedSort.rating, Icons.star_rounded, 'Đánh giá cao'),
        button(FeaturedSort.price, Icons.savings_rounded, 'Giá mềm'),
      ]),
    );
  }

  Widget _sportChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (key, label) in _sports)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('featured-sport-$key'),
                label: Text(label),
                selected: _sport == key,
                showCheckmark: false,
                selectedColor: AppColors.primaryDeep,
                backgroundColor: AppColors.surface,
                shape: const StadiumBorder(),
                side: BorderSide(color: _sport == key ? AppColors.primaryDeep : AppColors.line),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: _sport == key ? FontWeight.w700 : FontWeight.w500,
                  color: _sport == key ? Colors.white : AppColors.body,
                ),
                onSelected: (_) => setState(() => _sport = key),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────────────────── Bục ba hạng đầu ─────────────────────────

  static TextStyle _nameStyle(bool small) =>
      TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: small ? 13 : 15.5, height: 1.25);

  /// Số dòng (1 hoặc 2) mà tên dài nhất cần ở bề rộng thẻ này, để các thẻ cạnh nhau cao bằng nhau.
  int _nameLines(BuildContext context, List<Venue> venues, double cardWidth, {bool small = false}) {
    final style = DefaultTextStyle.of(context).style.merge(_nameStyle(small));
    var most = 1;
    for (final v in venues) {
      final painter = TextPainter(
        text: TextSpan(text: v.name, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 2,
      )..layout(maxWidth: cardWidth - (small ? 20 : 28));
      if (painter.computeLineMetrics().length > most) most = 2;
      painter.dispose();
    }
    return most;
  }

  Widget _podium(List<Venue> top) {
    return LayoutBuilder(
      builder: (context, box) {
        Widget card(int i, double photo, int lines, {bool small = false}) =>
            _Appear(delay: i, child: _podiumCard(top[i], i + 1, photo, lines, small: small));
        if (box.maxWidth >= 720 && top.length == 3) {
          // Màn rộng: hạng 1 đứng giữa và cao hơn, như bục trao giải
          final lines = _nameLines(context, top, (box.maxWidth - 32) / 3);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: card(1, 180, lines)),
              const SizedBox(width: 16),
              Expanded(child: card(0, 200, lines)),
              const SizedBox(width: 16),
              Expanded(child: card(2, 180, lines)),
            ],
          );
        }
        final pairLines = _nameLines(context, top.skip(1).toList(), (box.maxWidth - 10) / 2, small: true);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card(0, 170, _nameLines(context, [top.first], box.maxWidth)),
            if (top.length > 1) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: card(1, 108, pairLines, small: true)),
                  const SizedBox(width: 10),
                  Expanded(child: top.length > 2 ? card(2, 108, pairLines, small: true) : const SizedBox.shrink()),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _podiumCard(Venue v, int rank, double photoHeight, int nameLines, {bool small = false}) {
    final first = rank == 1;
    final nameStyle = _nameStyle(small);
    final nameHeight = MediaQuery.textScalerOf(context).scale(nameStyle.fontSize!) * 1.25 * nameLines;
    return _Lift(
      child: Container(
        key: ValueKey('featured-podium-$rank'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: first ? AppShadows.card : AppShadows.soft,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: first ? AppColors.primary : AppColors.line, width: first ? 2 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _openDetail(v),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: photoHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VenueImageView(imageUrl: v.displayImage, fit: BoxFit.cover),
                      Positioned(left: 10, top: 10, child: _rankBadge(rank)),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.pill)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_sort == FeaturedSort.rating) ...[_star, const SizedBox(width: 3)],
                              Text(_metric(v), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink)),
                            ],
                          ),
                        ),
                      ),
                      if (v.hasStockImage)
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(AppRadius.sm)),
                            child: const Text('Ảnh minh họa', style: TextStyle(fontSize: 9.5, color: Colors.white)),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(small ? 10 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (first) ...[
                        Text(
                          _sort == FeaturedSort.rating ? 'Điểm đánh giá cao nhất' : 'Giá mềm nhất',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primaryDark),
                        ),
                        const SizedBox(height: 4),
                      ],
                      SizedBox(
                        height: nameHeight,
                        width: double.infinity,
                        child: Text(v.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: nameStyle),
                      ),
                      const SizedBox(height: 4),
                      Text('${v.district} · ${_sportLabel(v.type)}${_reviewText(v)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                      const SizedBox(height: 2),
                      Text(v.price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w800, fontSize: 13)),
                      SizedBox(height: small ? 8 : 12),
                      SizedBox(width: double.infinity, child: _bookButton(v, rank)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Hạng 1 nền vàng, hạng 2 và 3 nền trắng.
  Widget _rankBadge(int rank) {
    final first = rank == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: first ? AppColors.cta : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Text('#$rank', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: first ? 14 : 12.5)),
    );
  }

  Widget _bookButton(Venue v, int rank, {bool compact = false}) {
    return ElevatedButton(
      key: ValueKey('featured-book-$rank'),
      onPressed: () => _openBooking(v),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cta,
        foregroundColor: AppColors.ink,
        elevation: 0,
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 8, vertical: 10),
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      ),
      child: Text(compact ? 'Đặt' : 'Đặt lịch', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
    );
  }

  // ───────────────────────── Hạng 4 trở đi ─────────────────────────

  Widget _rest(List<Venue> ranked, bool wide) {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Text('Xếp hạng tiếp theo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
          ),
          for (var i = 3; i < ranked.length; i++) ...[
            if (i > 3) const Divider(height: 1, indent: 12, endIndent: 12, color: AppColors.line),
            _Appear(delay: i - 3, child: _row(ranked[i], i + 1, wide)),
          ],
        ],
      ),
    );
  }

  Widget _row(Venue v, int rank, bool wide) {
    final price = Text(v.price,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primaryDeep));
    return Material(
      key: ValueKey('featured-row-$rank'),
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _openDetail(v),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text('#$rank', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.muted)),
              ),
              const SizedBox(width: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(width: 48, height: 48, child: VenueImageView(imageUrl: v.displayImage, fit: BoxFit.cover)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '${v.district} · ${_sportLabel(v.type)}'),
                          if (_sort == FeaturedSort.rating) ...[
                            const TextSpan(text: ' · '),
                            const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _star),
                            TextSpan(text: ' ${v.rating.toStringAsFixed(1)}'),
                          ],
                          TextSpan(text: _reviewText(v)),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                    if (!wide) price,
                  ],
                ),
              ),
              if (wide) ...[const SizedBox(width: 12), price],
              const SizedBox(width: 12),
              _bookButton(v, rank, compact: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty() {
    return const Padding(
      key: ValueKey('featured-empty'),
      padding: EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 48, color: AppColors.faint),
          SizedBox(height: 10),
          Text('Chưa có sân nào để xếp hạng ở môn này.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _note() {
    return const Text(
      'Xếp theo điểm đánh giá đang lưu của sân hoặc giá thấp nhất đã niêm yết. Không gồm sân minh họa và địa điểm lấy từ '
      'dữ liệu mở. Ảnh sân chưa có ảnh thật là ảnh minh họa theo môn.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
    );
  }
}

/// Hiện dần và trượt nhẹ lên, thẻ sau trễ hơn thẻ trước một chút. Máy bật "giảm chuyển động" thì hiện ngay.
class _Appear extends StatelessWidget {
  final int delay;
  final Widget child;

  const _Appear({required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final wait = delay.clamp(0, 6) * 70;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + wait),
      curve: Interval(wait / (320 + wait), 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: c)),
      child: child,
    );
  }
}

/// Nhấc nhẹ khi rê chuột (trên web).
class _Lift extends StatefulWidget {
  final Widget child;

  const _Lift({required this.child});

  @override
  State<_Lift> createState() => _LiftState();
}

class _LiftState extends State<_Lift> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedSlide(
        offset: Offset(0, _hover ? -0.015 : 0),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
