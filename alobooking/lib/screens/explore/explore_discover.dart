// ignore_for_file: invalid_use_of_protected_member
part of '../explore_screen.dart';

extension _ExploreDiscover on _ExploreScreenState {
  /// Giờ vàng hôm nay và (khi có thời tiết thật) lịch 7 ngày: màn rộng đặt hai thẻ cạnh nhau.
  Widget _planSection(bool wide) {
    final week = _weekStrip();
    Widget card(Widget child) => Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: wide && week != null ? 284 : 0),
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: child,
    );
    if (wide) {
      return Padding(
        key: const ValueKey('news-plan'),
        padding: const EdgeInsets.only(top: 2),
        child: week == null
            ? card(_goldenCard())
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: card(_goldenCard())),
                  const SizedBox(width: 16),
                  Expanded(child: card(week)),
                ],
              ),
      );
    }
    return Column(
      key: const ValueKey('news-plan'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Lên kế hoạch ra sân'),
        card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _goldenCard(),
              if (week != null) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(height: 1, color: _ExploreScreenState._line),
                ),
                week,
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _goldenCard() {
    final g = ExploreHighlights.goldenStatus(_clock);
    final during = g.phase == GoldenPhase.during;
    return Column(
      key: const ValueKey('news-golden'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _ExploreScreenState._gold.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wb_twilight_rounded,
                color: _ExploreScreenState._gold,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Giờ vàng hôm nay',
                    style: TextStyle(
                      color: _ExploreScreenState._ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ExploreHighlights.goldenMessage(g),
                    key: const ValueKey('news-golden-message'),
                    style: const TextStyle(
                      color: AppColors.primaryDeep,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            const start = BookingSlots.goldenStartHour / 24;
            const end = BookingSlots.goldenEndHour / 24;
            double x(double f) => w * f;
            Widget tick(double f, String label) => Positioned(
              left: (x(f) - 14).clamp(0, w - 28),
              top: 22,
              width: 28,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 10.5),
              ),
            );
            return SizedBox(
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 8,
                    height: 10,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _ExploreScreenState._line,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  Positioned(
                    left: x(start),
                    width: x(end - start),
                    top: 8,
                    height: 10,
                    child: Container(
                      key: const ValueKey('news-golden-window'),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFBBF24),
                            Color(0xFFF59E0B),
                            Color(0xFFEA580C),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  tick(6 / 24, '6h'),
                  tick(12 / 24, '12h'),
                  tick(start, '${BookingSlots.goldenStartHour}h'),
                  tick(end, '${BookingSlots.goldenEndHour}h'),
                  Positioned(
                    left: (x(g.dayFraction) - 8).clamp(0, w - 16),
                    top: 5,
                    child: Container(
                      key: const ValueKey('news-golden-now'),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: during ? _ExploreScreenState._gold : _ExploreScreenState._ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: const [
                          BoxShadow(color: Color(0x40000000), blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          'Ca giờ vàng ${BookingSlots.goldenLabel} có giá cao hơn một chút so với giờ thường.',
          style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('news-golden-find'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VenueFinderScreen(venues: widget.venues),
            ),
          ),
          icon: const Icon(Icons.search_rounded, size: 18),
          label: const Text('Tìm sân còn trống'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep),
        ),
      ],
    );
  }

  /// Ô "Khám phá theo môn": ảnh minh họa, số địa điểm thật của môn đó; bấm mở màn tìm sân với môn đã chọn.
  Widget _sportTiles(bool wide) {
    final counts = ExploreHighlights.countBySport(widget.venues);
    if (counts.values.every((n) => n == 0)) return const SizedBox.shrink();
    const sports = [
      ('badminton', 'Cầu lông', 21),
      ('pickleball', 'Pickleball', 7),
      ('tennis', 'Tennis', 33),
      ('football', 'Bóng đá', 20),
      ('basketball', 'Bóng rổ', 24),
    ];
    Widget tile(int i) {
              final (type, name, photo) = sports[i];
              final n = counts[type] ?? 0;
              return InkWell(
                key: ValueKey('news-sport-$type'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VenueFinderScreen(
                      venues: widget.venues,
                      initialSport: type,
                    ),
                  ),
                ),
                child: Container(
                  width: wide ? null : 138,
                  clipBehavior: Clip.antiAlias,
                  decoration: _cardDecoration().copyWith(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _HoverZoom(
                        child: VenueImageView(
                          imageUrl: VenuePhotos.pick(type, photo),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00000000),
                              Color(0x00000000),
                              Color(0xCC000000),
                            ],
                            stops: [0, 0.4, 1],
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 6,
                        top: 6,
                        child: StockPhotoLabel(),
                      ),
                      Positioned(
                        left: 12,
                        right: 8,
                        bottom: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '$n địa điểm',
                              style: const TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
    }

    return Column(
      key: const ValueKey('news-sports'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Khám phá theo môn'),
        SizedBox(
          height: wide ? 134 : 172,
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < sports.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: tile(i)),
                    ],
                  ],
                )
              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: sports.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => tile(i),
                ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  /// Dải "Khám phá theo khu vực": các quận/huyện nhiều sân nhất. Mỗi thẻ dùng ảnh minh họa của môn chiếm nhiều nhất
  /// trong khu vực đó (không phải ảnh thật của khu vực nên có nhãn "Ảnh minh họa"); bấm vào để xem các sân ở đó.
  Widget _districtTiles(bool wide) {
    final list = ExploreHighlights.topDistricts(widget.venues);
    if (list.isEmpty) return const SizedBox.shrink();
    const sportNames = {
      'badminton': 'Cầu lông',
      'pickleball': 'Pickleball',
      'football': 'Bóng đá',
      'tennis': 'Tennis',
      'basketball': 'Bóng rổ',
    };
    void openDistrict(String name) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VenueFinderScreen(venues: widget.venues, initialDistrict: name),
      ),
    );

    if (wide) {
      return Column(
        key: const ValueKey('news-districts'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Khám phá theo khu vực'),
          LayoutBuilder(
            builder: (_, constraints) {
              const gap = 10.0;
              final columns = ((constraints.maxWidth + gap) / 150).floor().clamp(1, list.length);
              final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final d in list)
                    SizedBox(
                      width: width > 220 ? 220 : width,
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: const BorderSide(color: _ExploreScreenState._line),
                        ),
                        child: InkWell(
                          key: ValueKey('news-district-${d.name}'),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          onTap: () => openDistrict(d.name),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _ExploreScreenState._ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${d.count} địa điểm',
                                  style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 12),
                                ),
                                Text(
                                  'Nhiều nhất: ${sportNames[d.topSport] ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.primaryDark, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
        ],
      );
    }

    return Column(
      key: const ValueKey('news-districts'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Khám phá theo khu vực'),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final d = list[i];
              final rank = d.name.codeUnits.fold<int>(
                0,
                (h, c) => (h * 31 + c) & 0x3fffffff,
              );
              return InkWell(
                key: ValueKey('news-district-${d.name}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => openDistrict(d.name),
                child: Container(
                  width: 170,
                  clipBehavior: Clip.antiAlias,
                  decoration: _cardDecoration().copyWith(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _HoverZoom(
                        child: VenueImageView(
                          imageUrl: VenuePhotos.pick(d.topSport, rank),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00000000),
                              Color(0x00000000),
                              Color(0xD9000000),
                            ],
                            stops: [0, 0.35, 1],
                          ),
                        ),
                      ),
                      const Positioned(
                        right: 6,
                        top: 6,
                        child: StockPhotoLabel(),
                      ),
                      Positioned(
                        left: 12,
                        right: 8,
                        bottom: 11,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              d.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${d.count} địa điểm',
                              style: const TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Nhiều nhất: ${sportNames[d.topSport] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFBAE6FD),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  /// Dải "Sân nổi bật": vuốt ngang. Mỗi sân kèm đúng lý do và con số lấy từ dữ liệu thật.
  Widget _featuredSection() {
    const kindStyle = {
      FeaturedKind.rated: (Color(0xFFF59E0B), Icons.star_rounded),
      FeaturedKind.cheapest: (Color(0xFF16A34A), Icons.sell_outlined),
      FeaturedKind.mostCourts: (Color(0xFF2563EB), Icons.grid_view_rounded),
    };
    return Column(
      key: const ValueKey('news-featured'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Sân nổi bật'),
        SizedBox(
          height: 228,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _featured.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final f = _featured[i];
              final v = f.venue;
              final st = kindStyle[f.kind]!;
              return InkWell(
                key: ValueKey('news-featured-${v.id}'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VenueDetailScreen(venue: v),
                  ),
                ),
                child: Container(
                  width: 236,
                  clipBehavior: Clip.antiAlias,
                  decoration: _cardDecoration().copyWith(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 118,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _HoverZoom(
                              child: VenueImageView(imageUrl: v.displayImage),
                            ),
                            Positioned(
                              left: 8,
                              top: 8,
                              right: 8,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: st.$1,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        st.$2,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          f.reason,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (v.hasStockImage)
                              const Positioned(
                                right: 6,
                                bottom: 6,
                                child: StockPhotoLabel(),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ExploreScreenState._ink,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 13,
                                  color: _ExploreScreenState._grey,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    v.district.trim().isEmpty
                                        ? Venue.courtLabel(v.type)
                                        : '${Venue.courtLabel(v.type)} · ${v.district.trim()}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _ExploreScreenState._grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              f.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ExploreScreenState._green,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  /// Dải số liệu tổng quan, đếm từ dữ liệu thật (không có số nào nhập tay).
  Widget _stats(bool wide) {
    final st = NewsFeed.stats(widget.venues, _reviews);
    if (st.places == 0) return const SizedBox.shrink();
    Widget tile(String key, IconData icon, Color color, int n, String label) =>
        Container(
          key: ValueKey(key),
          width: wide ? null : 156,
          height: 80,
          margin: wide ? null : const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _ExploreScreenState._line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _ExploreScreenState._fmt(n),
                      style: const TextStyle(
                        color: _ExploreScreenState._ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ExploreScreenState._grey,
                        fontSize: 11.5,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    final tiles = [
      tile('news-stat-places', Icons.stadium_outlined, _ExploreScreenState._green, st.places, 'Địa điểm sân'),
      tile('news-stat-areas', Icons.map_outlined, const Color(0xFF2563EB), st.districts, 'Khu vực có sân'),
      tile('news-stat-sports', Icons.sports_tennis_rounded, const Color(0xFFEA580C), st.sports, 'Môn thể thao'),
      tile('news-stat-reviews', Icons.star_rounded, const Color(0xFFD97706), st.reviews, 'Đánh giá của khách'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('AloBooking trong số liệu'),
        if (wide)
          Row(
            key: const ValueKey('news-stats'),
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: tiles[i]),
              ],
            ],
          )
        else
          SingleChildScrollView(
            key: const ValueKey('news-stats'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: tiles),
          ),
        const SizedBox(height: 6),
      ],
    );
  }
}
