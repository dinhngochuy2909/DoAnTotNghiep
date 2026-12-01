import 'package:flutter/material.dart';

import '../models/venue.dart';
import '../services/explore_highlights.dart';
import '../services/firestore_service.dart';
import '../services/log.dart';
import '../services/news_feed.dart';
import '../theme/app_theme.dart';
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
    ('all', 'Tất cả', '🏆'),
    ('badminton', 'Cầu lông', '🏸'),
    ('pickleball', 'Pickleball', '🏓'),
    ('football', 'Bóng đá', '⚽'),
    ('tennis', 'Tennis', '🎾'),
    ('basketball', 'Bóng rổ', '🏀'),
  ];

  /// Vàng, bạc, đồng cho ba hạng đầu.
  static const _medals = [Color(0xFFF59E0B), Color(0xFF94A3B8), Color(0xFFB45309)];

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

  static String _sportLabel(String type) => _sports.firstWhere((s) => s.$1 == type, orElse: () => (type, 'Thể thao', '🏅')).$2;

  /// Dòng bằng chứng cho thứ hạng.
  String _metric(Venue v) {
    if (_sort == FeaturedSort.price) {
      final low = ExploreHighlights.lowestPrice(v) ?? 0;
      return 'từ ${low ~/ 1000}k';
    }
    return '★ ${v.rating.toStringAsFixed(1)}';
  }

  String _reviewText(Venue v) {
    final n = _reviewCounts[v.id] ?? 0;
    return n == 0 ? '' : ' · $n đánh giá';
  }

  @override
  Widget build(BuildContext context) {
    final ranked = FeaturedScreen.rank(widget.venues, _sort, sport: _sport, reviewCounts: _reviewCounts);
    final width = MediaQuery.of(context).size.width;
    final side = width > 1132 ? (width - 1100) / 2 : 16.0;
    final padding = EdgeInsets.symmetric(horizontal: side);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          _header(side),
          SliverPadding(padding: padding.copyWith(top: 14), sliver: SliverToBoxAdapter(child: _filters())),
          if (ranked.isEmpty)
            SliverToBoxAdapter(child: _empty())
          else ...[
            SliverPadding(
              padding: padding.copyWith(top: 14),
              sliver: SliverToBoxAdapter(child: _podium(ranked.take(3).toList())),
            ),
            if (ranked.length > 3) ...[
              SliverPadding(
                padding: padding.copyWith(top: 22, bottom: 10),
                sliver: const SliverToBoxAdapter(
                  child: Text('Xếp hạng tiếp theo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                ),
              ),
              SliverPadding(
                padding: padding,
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _Appear(delay: i, child: _row(ranked[i + 3], i + 4)),
                    childCount: ranked.length - 3,
                  ),
                ),
              ),
            ],
          ],
          SliverPadding(padding: padding.copyWith(top: 14, bottom: 28), sliver: SliverToBoxAdapter(child: _note())),
        ],
      ),
    );
  }

  // ───────────────────────── Phần đầu và bộ lọc ─────────────────────────

  Widget _header(double side) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 156,
      backgroundColor: AppColors.primaryDark,
      foregroundColor: Colors.white,
      title: const Text('Nổi bật', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          child: Stack(
            children: [
              Positioned(
                right: side - 16,
                bottom: -34,
                child: Icon(Icons.emoji_events_rounded, size: 170, color: Colors.white.withValues(alpha: 0.14)),
              ),
              Positioned(
                left: side,
                right: side + 110,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Bảng xếp hạng sân',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('Theo điểm đánh giá hoặc giá niêm yết',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filters() {
    Widget sortButton(FeaturedSort value, IconData icon, String label) {
      final on = _sort == value;
      return Expanded(
        child: InkWell(
          key: ValueKey('featured-sort-${value.name}'),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: () => setState(() => _sort = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: on ? AppColors.primaryDark : Colors.transparent,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(children: [
            sortButton(FeaturedSort.rating, Icons.star_rounded, 'Đánh giá cao'),
            sortButton(FeaturedSort.price, Icons.savings_rounded, 'Giá mềm'),
          ]),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (key, label, emoji) in _sports)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: ValueKey('featured-sport-$key'),
                    label: Text('$emoji $label'),
                    selected: _sport == key,
                    showCheckmark: false,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(color: _sport == key ? AppColors.primary : AppColors.line),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: _sport == key ? FontWeight.w800 : FontWeight.w500,
                      color: _sport == key ? AppColors.primaryDeep : AppColors.body,
                    ),
                    onSelected: (_) => setState(() => _sport = key),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────── Bục ba hạng đầu ─────────────────────────

  Widget _podium(List<Venue> top) {
    return LayoutBuilder(
      builder: (_, box) {
        Widget card(int i, double height) => _Appear(delay: i, child: _podiumCard(top[i], i + 1, height));
        if (box.maxWidth >= 720 && top.length == 3) {
          // Màn rộng: hạng 1 đứng giữa và cao hơn, như bục trao giải
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: card(1, 268)),
              const SizedBox(width: 14),
              Expanded(child: card(0, 320)),
              const SizedBox(width: 14),
              Expanded(child: card(2, 244)),
            ],
          );
        }
        return Column(
          children: [
            card(0, 232),
            if (top.length > 1) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: card(1, 196)),
                  const SizedBox(width: 10),
                  Expanded(child: top.length > 2 ? card(2, 196) : const SizedBox.shrink()),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _podiumCard(Venue v, int rank, double height) {
    final medal = _medals[rank - 1];
    return _Lift(
      child: SizedBox(
        key: ValueKey('featured-podium-$rank'),
        height: height,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: medal, width: rank == 1 ? 2.5 : 1.5),
            boxShadow: [BoxShadow(color: medal.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl - 2),
            child: Stack(
              fit: StackFit.expand,
              children: [
                VenueImageView(imageUrl: v.displayImage, fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x14000000), Color(0x40000000), Color(0xE6061826)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                Material(type: MaterialType.transparency, child: InkWell(onTap: () => _openDetail(v))),
                Positioned(left: 10, top: 10, child: IgnorePointer(child: _medalBadge(rank, medal))),
                Positioned(
                  right: 10,
                  top: 10,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.pill)),
                      child: Text(_metric(v), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.ink)),
                    ),
                  ),
                ),
                if (v.hasStockImage)
                  Positioned(
                    right: 10,
                    top: 40,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(AppRadius.sm)),
                        child: const Text('Ảnh minh họa', style: TextStyle(fontSize: 9.5, color: Colors.white)),
                      ),
                    ),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IgnorePointer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(v.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: rank == 1 ? 16 : 13.5, height: 1.2)),
                            const SizedBox(height: 3),
                            Text('${v.district} · ${_sportLabel(v.type)}${_reviewText(v)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5)),
                            const SizedBox(height: 2),
                            Text(v.price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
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

  Widget _medalBadge(int rank, Color medal) {
    return Container(
      width: rank == 1 ? 40 : 32,
      height: rank == 1 ? 40 : 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: medal,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Text('$rank', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: rank == 1 ? 18 : 14)),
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

  Widget _row(Venue v, int rank) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Lift(
        child: Material(
          key: ValueKey('featured-row-$rank'),
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          elevation: 1,
          shadowColor: const Color(0x220F172A),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: () => _openDetail(v),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text('$rank',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.faint)),
                  ),
                  const SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: SizedBox(width: 74, height: 74, child: VenueImageView(imageUrl: v.displayImage, fit: BoxFit.cover)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text('${v.district} · ${_sportLabel(v.type)}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                        const SizedBox(height: 4),
                        // Xếp theo giá thì giá niêm yết ở dòng dưới đã nói đủ, không lặp lại "từ ..."
                        if (_sort == FeaturedSort.rating)
                          Text('${_metric(v)}${_reviewText(v)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ctaPressed)),
                        Text(v.price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _bookButton(v, rank, compact: true),
                ],
              ),
            ),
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
