// ignore_for_file: invalid_use_of_protected_member
part of '../explore_screen.dart';

extension _ExploreHero on _ExploreScreenState {
  /// Banner đầu trang: ảnh nền, lời chào theo giờ, thời tiết thật của Hà Nội kèm gợi ý ra sân, số tin hiện có.
  /// Thời tiết chỉ hiện khi lấy được dữ liệu thật; không bao giờ hiện số đoán.
  Widget _hero() {
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF075985), Color(0xFF0891B2)],
        ),
      ),
    );
    final w = _weather;
    final weather = w == null ? null : ExploreHighlights.weatherChip(w);
    final tip = w == null ? null : ExploreHighlights.weatherTip(w);
    final evening = _clock.hour < 5 || _clock.hour >= 18;

    Widget pill(Widget child, {Key? key}) => Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );

    return Container(
      key: const ValueKey('news-hero'),
      constraints: const BoxConstraints(minHeight: 176),
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _ExploreScreenState._green,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33075985),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: SizedBox.expand(
                key: ValueKey('news-hero-photo-$_heroIndex'),
                child: VenueImageView(
                  imageUrl: _ExploreScreenState._heroPhotos[_heroIndex],
                  errorWidget: fallback,
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xE60C4A6E),
                    Color(0xB3075985),
                    Color(0x33000000),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // chừa chỗ bên phải cho nhãn "Ảnh minh họa" ở góc trên, tránh đè lên viên thời tiết
                  Padding(
                    padding: const EdgeInsets.only(right: 96),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        pill(
                          key: const ValueKey('news-greeting'),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                evening
                                    ? Icons.nights_stay_rounded
                                    : Icons.wb_sunny_rounded,
                                size: 14,
                                color: const Color(0xFFFDE047),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                ExploreHighlights.greeting(_clock),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (weather != null)
                          pill(
                            key: const ValueKey('news-weather'),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Hà Nội · ',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SkyIcon(w!.sky, size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  weather,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Có gì mới ở AloBooking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _loading
                        ? 'Đang cập nhật…'
                        : (_failed && _entries.isEmpty
                              ? 'Chưa tải được tin. Kéo xuống hoặc bấm làm mới để thử lại.'
                              : '${_entries.length} tin gần đây: ưu đãi, sự kiện, sân mới và đánh giá của khách.'),
                    style: const TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                  if (tip != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 15,
                            color: Color(0xFFFDE047),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            tip,
                            key: const ValueKey('news-weather-tip'),
                            style: const TextStyle(
                              color: Color(0xFFFEF9C3),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                const StockPhotoLabel(),
                const SizedBox(height: 6),
                Row(
                  key: const ValueKey('news-hero-dots'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _ExploreScreenState._heroPhotos.length; i++)
                      GestureDetector(
                        key: ValueKey('news-hero-dot-$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _heroIndex = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 4,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: i == _heroIndex ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: i == _heroIndex ? 0.95 : 0.5,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Khung xương hiện trong lúc tải tin lần đầu: nhấp nháy nhẹ, báo trước hình dáng của thẻ tin.
  Widget _skeleton() {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(6),
      ),
    );
    Widget card() => Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 7,
            child: Container(color: const Color(0xFFE2E8F0)),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(200, 16),
                const SizedBox(height: 10),
                LayoutBuilder(builder: (_, c) => bar(c.maxWidth, 12)),
                const SizedBox(height: 6),
                LayoutBuilder(builder: (_, c) => bar(c.maxWidth * 0.7, 12)),
              ],
            ),
          ),
        ],
      ),
    );
    return _Pulse(
      key: const ValueKey('news-loading'),
      child: Column(children: [card(), card()]),
    );
  }
}
