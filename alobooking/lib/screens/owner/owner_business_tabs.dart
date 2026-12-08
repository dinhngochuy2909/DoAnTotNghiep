// ignore_for_file: invalid_use_of_protected_member
part of '../owner_screen.dart';

/// Chữ đậm màu trên nền nhạt cho các nhãn trạng thái, đủ độ tương phản để đọc.
const _okText = Color(0xFF15803D);
const _warnText = Color(0xFF92400E);
const _warnBg = Color(0xFFFEF3C7);
const _dangerText = Color(0xFFB91C1C);

extension _OwnerBusinessTabs on _OwnerScreenState {
  // ==========================================
  // KHUNG DÙNG CHUNG CỦA CÁC MỤC
  // ==========================================
  Widget _ownerPage({required String title, Widget? trailing, required List<Widget> children}) {
    return LayoutBuilder(
      builder: (_, box) {
        final pad = box.maxWidth >= 700 ? 24.0 : 14.0;
        final side = box.maxWidth - 1100 > pad * 2 ? (box.maxWidth - 1100) / 2 : pad;
        return ListView(
          padding: EdgeInsets.fromLTRB(side, pad, side, 32),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title, style: const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w800)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        );
      },
    );
  }

  Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(14)}) {
    return Container(
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }

  Widget _emptyCard(IconData icon, String text) {
    return _card(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.faint),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _infoBanner(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryDeep),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.primaryDeep, fontSize: 12.5, height: 1.4))),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color, Color background, {Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }

  Widget _softButton(String label, Color color, Color background, VoidCallback onPressed, {Key? key}) {
    return TextButton(
      key: key,
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: background,
        foregroundColor: color,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }

  Widget _searchBox(String hint, String value, ValueChanged<String> onChanged, {Key? key}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color),
        );
    return TextFormField(
      key: key,
      initialValue: value,
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.ink, fontSize: 13.5),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.muted),
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.faint, fontSize: 13),
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.primary),
        border: border(AppColors.line),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap, {Key? key}) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primaryDeep,
      backgroundColor: AppColors.surface,
      shape: const StadiumBorder(),
      side: BorderSide(color: selected ? AppColors.primaryDeep : AppColors.line),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.body,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      onSelected: (_) => onTap(),
    );
  }

  /// Ô tìm kiếm cạnh dãy chip lọc; màn hẹp thì xếp chồng, chip vuốt ngang.
  Widget _filterBar(Widget search, List<Widget> chips) {
    return _card(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (_, box) {
          final row = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[if (i > 0) const SizedBox(width: 6), chips[i]],
              ],
            ),
          );
          if (box.maxWidth >= 760) {
            return Row(
              children: [
                Expanded(child: search),
                const SizedBox(width: 12),
                ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth - 280), child: row),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [search, const SizedBox(height: 8), row],
          );
        },
      ),
    );
  }

  /// Các ô số liệu: đủ rộng thì chia đều một hàng, hẹp thì xếp chồng.
  Widget _kpiRow(List<(String, String, String?)> items) {
    Widget kpi((String, String, String?) item) {
      final (label, value, note) = item;
      return _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(color: AppColors.ink, fontSize: 21, fontWeight: FontWeight.w800)),
            ),
            if (note != null) ...[
              const SizedBox(height: 2),
              Text(note, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
            ],
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (_, box) {
        if (box.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(height: 8), kpi(items[i])],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: kpi(items[i])),
              ],
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // DOANH THU & THỐNG KÊ SÂN CỦA TÔI
  // ==========================================
  Widget _buildRevenueTab() {
    final mine = _myBookings;
    final totalRev = mine
        .where((b) => AdminStats.countsAsRevenue(b.status))
        .fold<int>(0, (a, b) => a + AdminStats.parseMoney(b.amount));
    final month = AdminStats.compute(bookings: mine, venues: _myVenues, period: AdminPeriod.month);
    final change = AdminStats.change(month.revenue, month.prevRevenue);
    final activeOrders = mine.where((b) => !BookingSlots.isCancelled(b.status)).length;
    final cancelledOrders = mine.length - activeOrders;
    final revenueByVenue = <String, int>{};
    for (final b in mine.where((b) => AdminStats.countsAsRevenue(b.status))) {
      final k = b.venueName.trim().toLowerCase();
      revenueByVenue[k] = (revenueByVenue[k] ?? 0) + AdminStats.parseMoney(b.amount);
    }
    final best = revenueByVenue.values.fold<int>(0, (top, v) => v > top ? v : top);
    final payments = _myPayments;

    return _ownerPage(
      title: 'Doanh thu & thống kê',
      children: [
        if (_myVenues.isEmpty) ...[
          _infoBanner('Bạn chưa có cụm sân nào. Thêm sân ở mục "Sân của tôi"; sau khi quản trị viên duyệt, '
              'đơn đặt và doanh thu sẽ hiển thị tại đây.'),
          const SizedBox(height: 12),
        ],
        _kpiRow([
          (
            'Doanh thu 30 ngày',
            AdminStats.fmtMoney(month.revenue),
            change == null ? 'Chưa có số liệu để so sánh' : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}% so với 30 ngày trước',
          ),
          ('Tổng lượt đặt', '$activeOrders', mine.isEmpty ? 'Chưa có đơn' : '$cancelledOrders đơn đã hủy'),
          ('Khách đã đặt sân', '${_myCustomers.length}', 'Tính theo đơn đặt sân của bạn'),
        ]),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Text('Doanh thu theo cụm sân',
                      style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
                  Text('Tổng cộng: ${AdminStats.fmtMoney(totalRev)}',
                      key: const ValueKey('owner-revenue-total'),
                      style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ],
              ),
              const SizedBox(height: 8),
              if (_myVenues.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Chưa có cụm sân nào.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                ),
              for (final v in _myVenues) _revenueBar(v, revenueByVenue[v.name.trim().toLowerCase()] ?? 0, best),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Giao dịch thu ngân gần đây',
                  style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 6),
              if (payments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Chưa có giao dịch nào.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                ),
              for (var i = 0; i < payments.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.line),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${payments[i].customer} · ${payments[i].method}',
                                style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
                            Text('Mã: ${payments[i].id} · ${payments[i].time}',
                                style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(payments[i].amount,
                          style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w800, fontSize: 13.5)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _revenueBar(Venue v, int revenue, int best) {
    final name = Text(
      v.isApproved ? v.name : '${v.name} (chờ duyệt)',
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.body, fontSize: 12.5),
    );
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(
        value: best == 0 ? 0 : revenue / best,
        minHeight: 8,
        color: AppColors.primaryDeep,
        backgroundColor: AppColors.lineSoft,
      ),
    );
    final amount = Text(AdminStats.fmtMoney(revenue),
        textAlign: TextAlign.right,
        style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 12.5));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (_, box) => box.maxWidth >= 520
            ? Row(
                children: [
                  Expanded(flex: 3, child: name),
                  const SizedBox(width: 14),
                  Expanded(flex: 5, child: bar),
                  const SizedBox(width: 14),
                  SizedBox(width: 110, child: amount),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [Expanded(child: name), const SizedBox(width: 10), amount]),
                  const SizedBox(height: 6),
                  bar,
                ],
              ),
      ),
    );
  }

  // ==========================================
  // ĐƠN ĐẶT SÂN CỦA TÔI
  // ==========================================
  Widget _buildBookingsTab() {
    final mine = _myBookings;
    final q = _searchBookingQuery.toLowerCase().trim();
    final filtered = mine.where((b) {
      final matchQuery = q.isEmpty ||
          b.id.toLowerCase().contains(q) ||
          b.customer.toLowerCase().contains(q) ||
          b.venueName.toLowerCase().contains(q);
      final matchStatus = switch (_bookingStatusFilter) {
        'all' => true,
        'Đã hủy' => BookingSlots.isCancelled(b.status),
        _ => b.status == _bookingStatusFilter,
      };
      return matchQuery && matchStatus;
    }).toList();
    final pending = mine.where((b) => AdminStats.isPending(b.status)).length;
    final today = BookingSlots.formatDate(DateTime.now());
    final todayCount = mine.where((b) => b.date == today && !BookingSlots.isCancelled(b.status)).length;

    return _ownerPage(
      title: 'Đơn đặt sân',
      trailing: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _pill('Chờ xác nhận: $pending', _warnText, _warnBg, key: const ValueKey('owner-pending-count')),
          _pill('Hôm nay: $todayCount đơn', _okText, AppColors.successSoft, key: const ValueKey('owner-today-count')),
        ],
      ),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'Đơn của các sân bạn quản lý do chính bạn xác nhận hoặc hủy, không cần admin duyệt.',
            key: ValueKey('owner-bookings-note'),
            style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
          ),
        ),
        _filterBar(
          _searchBox(
            'Tìm theo mã đơn BK, tên khách, tên sân...',
            _searchBookingQuery,
            (val) => setState(() => _searchBookingQuery = val),
            key: const ValueKey('owner-booking-search'),
          ),
          [
            for (final (value, label) in const [
              ('all', 'Tất cả'),
              ('Chờ xác nhận', 'Chờ xác nhận'),
              ('Đã xác nhận', 'Đã xác nhận'),
              ('Hoàn thành', 'Hoàn thành'),
              ('Đã hủy', 'Đã hủy'),
            ])
              _filterChip(label, _bookingStatusFilter == value, () => setState(() => _bookingStatusFilter = value),
                  key: ValueKey('owner-booking-filter-$value')),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _emptyCard(Icons.receipt_long_outlined,
              mine.isEmpty ? 'Chưa có đơn đặt sân nào cho các sân của bạn' : 'Không có đơn nào khớp bộ lọc')
        else
          LayoutBuilder(
            builder: (_, box) => box.maxWidth >= 860
                ? _bookingTable(filtered)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final b in filtered) Padding(padding: const EdgeInsets.only(bottom: 10), child: _bookingCard(b)),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _bookingStatus(String status) {
    if (BookingSlots.isCancelled(status)) return _pill(status, _dangerText, AppColors.dangerSoft);
    if (AdminStats.isPending(status)) return _pill(status, _warnText, _warnBg);
    if (status == 'Hoàn thành') return _pill(status, AppColors.primaryDeep, AppColors.primarySoft);
    return _pill(status, _okText, AppColors.successSoft);
  }

  /// Chủ sân tự duyệt đơn của sân mình, không cần admin.
  List<Widget> _bookingActions(BookingItem b) => [
        if (b.status == 'Chờ xác nhận') ...[
          _softButton('Xác nhận', _okText, AppColors.successSoft, () => _confirmBooking(b),
              key: ValueKey('owner-booking-confirm-${b.id}')),
          _softButton('Hủy', _dangerText, AppColors.dangerSoft, () => _confirmCancelBooking(b),
              key: ValueKey('owner-booking-cancel-${b.id}')),
        ],
        if (b.status == 'Đã xác nhận')
          _softButton('Hoàn thành', AppColors.primaryDeep, AppColors.primarySoft, () => _completeBooking(b),
              key: ValueKey('owner-booking-complete-${b.id}')),
      ];

  Widget _bookingTable(List<BookingItem> list) {
    Widget line(List<Widget> cells, {EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10)}) {
      return Padding(
        padding: padding,
        child: Row(
          children: [
            SizedBox(width: 112, child: cells[0]),
            const SizedBox(width: 10),
            Expanded(flex: 10, child: cells[1]),
            const SizedBox(width: 10),
            Expanded(flex: 13, child: cells[2]),
            const SizedBox(width: 10),
            Expanded(flex: 9, child: cells[3]),
            const SizedBox(width: 10),
            SizedBox(width: 84, child: cells[4]),
            const SizedBox(width: 10),
            SizedBox(width: 112, child: Align(alignment: Alignment.centerLeft, child: cells[5])),
            const SizedBox(width: 10),
            SizedBox(width: 160, child: cells[6]),
          ],
        ),
      );
    }

    Widget head(String text) =>
        Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 11.5, fontWeight: FontWeight.w700));
    Widget two(String top, String bottom) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(top,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
            if (bottom.isNotEmpty)
              Text(bottom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
          ],
        );

    return _card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.lineSoft,
            child: line([
              head('Mã đơn'),
              head('Khách hàng'),
              head('Sân'),
              head('Ngày giờ'),
              head('Số tiền'),
              head('Trạng thái'),
              head('Thao tác'),
            ]),
          ),
          for (final b in list) ...[
            const Divider(height: 1, color: AppColors.line),
            line([
              Text(b.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.primaryDeep, fontSize: 12.5, fontWeight: FontWeight.w800)),
              two(b.customer, b.phone),
              two(b.venueName, b.field),
              two(b.date, b.time),
              Text(b.amount, style: const TextStyle(color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
              _bookingStatus(b.status),
              Wrap(spacing: 6, runSpacing: 4, children: _bookingActions(b)),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _bookingCard(BookingItem b) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(b.id,
                    style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              _bookingStatus(b.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(b.venueName, style: const TextStyle(color: AppColors.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('${b.customer} · ${b.phone}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          Text([b.date, b.time, b.field].where((s) => s.isNotEmpty).join(' · '),
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(b.amount, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 14)),
              Wrap(spacing: 6, children: _bookingActions(b)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBooking(BookingItem b) async {
    final ok = await FirestoreService.confirmBooking(b.id);
    if (!mounted) return;
    if (!ok) {
      _showToast('Không xác nhận được đơn ${b.id}. Kiểm tra kết nối rồi thử lại.', isError: true);
      return;
    }
    setState(() => b.status = 'Đã xác nhận');
    _showToast('Đã xác nhận đơn ${b.id} (đã nhận tiền chuyển khoản)!');
  }

  Future<void> _completeBooking(BookingItem b) async {
    final ok = await FirestoreService.updateBookingStatus(b.id, 'Hoàn thành');
    if (!mounted) return;
    if (!ok) {
      _showToast('Không cập nhật được đơn ${b.id}. Kiểm tra kết nối rồi thử lại.', isError: true);
      return;
    }
    setState(() => b.status = 'Hoàn thành');
    _showToast('Đơn ${b.id} đã hoàn thành!');
  }

  /// Hủy đơn của khách: hỏi lại trước vì khách sẽ thấy đơn chuyển sang "Đã hủy".
  void _confirmCancelBooking(BookingItem b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy đơn này?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Text(
          'Đơn ${b.id} của ${b.customer} (${b.time} - ${b.date}) sẽ chuyển sang "Đã hủy". '
          'Nếu khách đã chuyển khoản, bạn cần tự hoàn tiền cho khách.',
          style: const TextStyle(color: AppColors.body, fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Giữ đơn')),
          FilledButton(
            key: const ValueKey('owner-booking-confirm-cancel'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await FirestoreService.updateBookingStatus(b.id, 'Đã hủy');
              if (!mounted) return;
              if (!ok) {
                _showToast('Không hủy được đơn ${b.id}. Kiểm tra kết nối rồi thử lại.', isError: true);
                return;
              }
              setState(() => b.status = 'Đã hủy');
              _showToast('Đã hủy đơn ${b.id}.');
            },
            child: const Text('Hủy đơn'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // KHÁCH HÀNG CỦA SÂN TÔI
  // ==========================================
  Widget _buildCustomersTab() {
    final all = _myCustomers;
    final q = _searchCustomerQuery.toLowerCase().trim();
    final filtered = all
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q) || c.phone.contains(q) || c.email.toLowerCase().contains(q))
        .toList();

    return _ownerPage(
      title: 'Khách quen',
      trailing: _pill('${all.length} khách', AppColors.primaryDeep, AppColors.primarySoft),
      children: [
        _card(
          padding: const EdgeInsets.all(12),
          child: _searchBox(
            'Tìm khách hàng theo tên, SĐT...',
            _searchCustomerQuery,
            (val) => setState(() => _searchCustomerQuery = val),
            key: const ValueKey('owner-customer-search'),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _emptyCard(Icons.people_alt_outlined, all.isEmpty ? 'Chưa có khách nào đặt sân của bạn' : 'Không tìm thấy khách phù hợp')
        else
          _card(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.line),
                  _customerRow(filtered[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _customerRow(CustomerItem c) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          InitialsAvatar(name: c.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text('SĐT: ${c.phone} · Môn: ${c.favoriteSport}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(c.totalSpent, style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text('${c.bookingsCount} lượt đặt', style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
            ],
          ),
        ],
      ),
    );
  }
}
