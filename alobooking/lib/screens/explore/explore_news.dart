// ignore_for_file: invalid_use_of_protected_member
part of '../explore_screen.dart';

extension _ExploreNews on _ExploreScreenState {
  Widget _filters() {
    int count(NewsKind k) => _entries.where((e) => e.kind == k).length;
    Widget chip(
      String key,
      String label,
      int n,
      bool selected,
      VoidCallback onTap, {
      required IconData icon,
      required Color iconColor,
    }) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          key: ValueKey(key),
          avatar: Icon(
            icon,
            size: 16,
            color: selected ? Colors.white : iconColor,
          ),
          label: Text('$label ($n)'),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => onTap(),
          selectedColor: _ExploreScreenState._green,
          backgroundColor: Colors.white,
          side: BorderSide(color: selected ? _ExploreScreenState._green : _ExploreScreenState._line),
          labelStyle: TextStyle(
            color: selected ? Colors.white : _ExploreScreenState._ink,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SingleChildScrollView(
        key: const ValueKey('news-chips'),
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(
              'news-chip-all',
              'Tất cả',
              _entries.length,
              _kind == null,
              () => setState(() => _kind = null),
              icon: Icons.apps_rounded,
              iconColor: _ExploreScreenState._green,
            ),
            for (final k in _ExploreScreenState._filterOrder)
              chip(
                'news-chip-${k.name}',
                k.label,
                count(k),
                _kind == k,
                () => setState(() => _kind = k),
                icon: NewsKindStyle.of(k).icon,
                iconColor: NewsKindStyle.of(k).strong,
              ),
          ],
        ),
      ),
    );
  }

  /// Tiêu đề một mục của trang.
  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
    child: Text(
      text,
      style: const TextStyle(color: _ExploreScreenState._ink, fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );

  /// Đầu mục tin; màn rộng có nút tải lại ở đây vì thanh trên là thanh điều hướng chung.
  Widget _newsHeader(bool wide) => Row(
    children: [
      Expanded(child: _sectionTitle('Tin tức & Cộng đồng')),
      if (wide) _refreshButton(),
    ],
  );

  Widget _heading(String text, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: _ExploreScreenState._grey),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: const TextStyle(
              color: _ExploreScreenState._grey,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _failedBanner() {
    return Container(
      key: const ValueKey('news-failed-banner'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Một số tin chưa tải được nên danh sách có thể chưa đầy đủ. Kéo xuống hoặc bấm làm mới để thử lại.',
              style: TextStyle(
                color: Color(0xFF78350F),
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final String key;
    final String title;
    final String sub;
    final IconData icon;
    if (_entries.isEmpty && _failed) {
      key = 'news-error';
      icon = Icons.cloud_off_rounded;
      title = 'Không tải được tin';
      sub = FirestoreService.lastLoadFailed ? FirestoreService.failureMessage() : 'Kiểm tra kết nối mạng rồi thử lại.';
    } else if (_entries.isEmpty) {
      key = 'news-empty';
      icon = Icons.newspaper_rounded;
      title = 'Chưa có tin mới';
      sub = 'Ưu đãi và sự kiện do AloBooking đăng, sân mới được duyệt và đánh giá mới của khách sẽ hiện ở đây.';
    } else {
      key = 'news-empty-filter';
      icon = Icons.filter_list_off_rounded;
      title = 'Chưa có tin thuộc loại "${_kind?.label ?? ''}"';
      sub = 'Chọn "Tất cả" để xem mọi tin.';
    }
    return Container(
      key: ValueKey(key),
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(icon, size: 40, color: _ExploreScreenState._grey),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ExploreScreenState._ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 13.5, height: 1.45),
          ),
          if (key == 'news-error') ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const ValueKey('news-retry'),
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Thử lại'),
              style: FilledButton.styleFrom(backgroundColor: _ExploreScreenState._green),
            ),
          ],
        ],
      ),
    );
  }

  void _open(NewsEntry e, Venue? venue) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewsDetailScreen(
          entry: e,
          venue: venue,
          now: _now,
          venues: widget.venues,
          reviews: _reviews,
          entries: _entries,
        ),
      ),
    );
  }

  /// [compact]: trong thẻ nhỏ chỉ còn mũi tên để tên sân không bị cắt cụt.
  Widget _venueStrip(NewsEntry e, Venue venue, {bool compact = false}) {
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => VenueDetailScreen(venue: venue)));
    final sub = [
      Venue.courtLabel(venue.type),
      if (venue.district.trim().isNotEmpty) venue.district.trim(),
      if (venue.hasStockImage) 'ảnh minh họa',
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _ExploreScreenState._line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: compact ? 36 : 44,
              height: compact ? 36 : 44,
              child: VenueImageView(imageUrl: venue.displayImage),
            ),
          ),
          SizedBox(width: compact ? 8 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  venue.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ExploreScreenState._ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (compact)
            IconButton(
              key: ValueKey('news-venue-${e.id}'),
              tooltip: 'Xem sân',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_right_rounded, color: _ExploreScreenState._green),
              onPressed: open,
            )
          else
            TextButton(
              key: ValueKey('news-venue-${e.id}'),
              onPressed: open,
              style: TextButton.styleFrom(foregroundColor: _ExploreScreenState._green),
              child: const Text('Xem sân', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  /// [compact]: thẻ nhỏ trong lưới màn rộng, nội dung cắt hai dòng, bấm tiêu đề để đọc đủ.
  Widget _card(NewsEntry e, {bool featured = false, bool compact = false}) {
    final style = NewsKindStyle.of(e.kind);
    final venue = e.venueId == 0 ? null : _venueById[e.venueId];
    final expanded = _expanded.contains(e.id);
    final long =
        !compact && (e.body.length > _ExploreScreenState._collapseOver || '\n'.allMatches(e.body).length >= 4);
    final isReview = e.kind == NewsKind.review;
    // Ảnh bìa: ảnh của tin; không có thì dùng ảnh của sân gắn kèm; không có nữa thì nền chuyển sắc theo loại tin.
    // Đánh giá của khách không dùng ảnh bìa lớn, chỉ có ảnh nhỏ của sân ở dải bên dưới.
    final coverUrl = newsCoverUrl(e, venue);
    // Tin thể thao không có ảnh và không rõ môn nào: bìa mỏng hơn cho đỡ trống.
    final slimCover = e.kind == NewsKind.sport && coverUrl.isEmpty;

    return Container(
      key: ValueKey('news-card-${e.id}'),
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isReview)
            InkWell(
              key: ValueKey('news-cover-${e.id}'),
              onTap: () => _open(e, venue),
              child: _HoverZoom(
                child: NewsCover(
                  kind: e.kind,
                  imageUrl: coverUrl,
                  aspectRatio: featured ? 16 / 8 : (slimCover ? 16 / 5 : 16 / 7),
                  timeLabel: NewsFeed.ago(e.time, _now),
                  pinned: e.pinned,
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(compact ? 12 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isReview) ...[
                  Row(
                    children: [
                      NewsKindBadge(kind: e.kind),
                      if (e.pinned) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.push_pin, size: 14, color: style.strong),
                      ],
                      const Spacer(),
                      Text(
                        NewsFeed.ago(e.time, _now),
                        style: const TextStyle(color: _ExploreScreenState._grey, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                InkWell(
                  key: ValueKey('news-open-${e.id}'),
                  onTap: () => _open(e, venue),
                  child: Text(
                    e.title,
                    maxLines: compact ? 3 : null,
                    overflow: compact ? TextOverflow.ellipsis : null,
                    style: TextStyle(
                      color: _ExploreScreenState._ink,
                      fontSize: featured ? 19 : (compact ? 14 : 16.5),
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                ),
                if (e.stars > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Icon(
                          i <= e.stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: const Color(0xFFF59E0B),
                        ),
                    ],
                  ),
                ],
                if (e.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    e.body.trim(),
                    maxLines: compact ? 2 : (expanded || !long ? null : 4),
                    overflow: compact || (long && !expanded) ? TextOverflow.ellipsis : TextOverflow.clip,
                    style: TextStyle(
                      color: const Color(0xFF334155),
                      fontSize: compact ? 12.5 : 14,
                      height: 1.5,
                    ),
                  ),
                  if (long)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: ValueKey('news-more-${e.id}'),
                        onPressed: () => setState(
                          () => expanded
                              ? _expanded.remove(e.id)
                              : _expanded.add(e.id),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          foregroundColor: _ExploreScreenState._green,
                        ),
                        child: Text(
                          expanded ? 'Thu gọn' : 'Xem thêm',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
                if (venue != null) ...[
                  const SizedBox(height: 10),
                  _venueStrip(e, venue, compact: compact),
                ],
                const SizedBox(height: 10),
                Text(
                  e.creditLine,
                  key: ValueKey('news-credit-${e.id}'),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
