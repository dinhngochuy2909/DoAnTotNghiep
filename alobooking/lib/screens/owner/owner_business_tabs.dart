// ignore_for_file: invalid_use_of_protected_member
part of '../owner_screen.dart';

extension _OwnerBusinessTabs on _OwnerScreenState {
  // ==========================================
  // TAB 2: DOANH THU & THỐNG KÊ SÂN CỦA TÔI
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_myVenues.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: const Text(
                'Bạn chưa có cụm sân nào. Thêm sân ở tab "Sân của tôi"; sau khi quản trị viên duyệt, đơn đặt và doanh thu sẽ hiển thị tại đây.',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.4),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _buildOwnerKpiCard(
                  'Doanh Thu Sân Của Tôi',
                  AdminStats.fmtMoney(totalRev),
                  Icons.monetization_on_outlined,
                  const Color(0xFF0EA5E9),
                  change == null
                      ? '30 ngày qua: ${AdminStats.fmtMoney(month.revenue)}'
                      : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}% so với 30 ngày trước',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildOwnerKpiCard(
                  'Tổng Lượt Đặt',
                  '$activeOrders lượt',
                  Icons.receipt_long_outlined,
                  const Color(0xFF38BDF8),
                  mine.isEmpty ? 'Chưa có đơn' : '$cancelledOrders đơn đã hủy',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildOwnerKpiCard(
                  'Khách Đã Đặt Sân',
                  '${_myCustomers.length} khách',
                  Icons.people_outline,
                  const Color(0xFFFBBF24),
                  'Có hồ sơ trong hệ thống',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bảng thống kê theo từng sân
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Báo Cáo Hiệu Quả Từng Cụm Sân',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5)),
                    Text('Đơn vị: VNĐ', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 14),
                ..._myVenues.map((v) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0EA5E9),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(v.name,
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                        ),
                        Text(
                          v.isApproved ? 'Đang hoạt động' : 'Chờ duyệt',
                          style: TextStyle(
                            color: v.isApproved ? const Color(0xFF10B981) : const Color(0xFFFBBF24),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(AdminStats.fmtMoney(revenueByVenue[v.name.trim().toLowerCase()] ?? 0),
                            style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Lịch sử thu ngân của sân tôi
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Giao Dịch Thu Ngân Gần Đây',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 12),
                ..._myPayments.map((p) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.customer} • ${p.method}', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
                            Text('Mã: ${p.id} • ${p.time}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                          ],
                        ),
                        Text(p.amount, style: const TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold, fontSize: 13.5)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: ĐƠN ĐẶT SÂN CỦA TÔI
  // ==========================================
  Widget _buildBookingsTab() {
    final filtered = _myBookings.where((b) {
      final q = _searchBookingQuery.toLowerCase().trim();
      return q.isEmpty ||
          b.id.toLowerCase().contains(q) ||
          b.customer.toLowerCase().contains(q) ||
          b.venueName.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Đơn của các sân bạn quản lý do chính bạn xác nhận hoặc hủy, không cần admin duyệt.',
              key: ValueKey('owner-bookings-note'),
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12, height: 1.4),
            ),
          ),
          // Search box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: Color(0xFF94A3B8), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _searchBookingQuery = val),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Tìm theo mã đơn BK, tên khách, tên sân...',
                      hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(40),
              alignment: Alignment.center,
              child: const Text('Chưa có đơn đặt sân nào cho các sân của bạn',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14)),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final b = filtered[i];
                Color statusColor = const Color(0xFF10B981);
                if (b.status == 'Chờ xác nhận') statusColor = const Color(0xFFFBBF24);
                if (b.status == 'Đã hủy') statusColor = const Color(0xFFEF4444);

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.event_available, color: Color(0xFF38BDF8), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(b.id, style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 13.5)),
                                const SizedBox(width: 8),
                                Text('• ${b.venueName}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text('${b.customer} (${b.phone}) • ${b.time} - ${b.date}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(b.amount, style: const TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 3),
                          Text(b.status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(width: 8),
                      // Chủ sân tự duyệt đơn của sân mình, không cần admin.
                      if (b.status == 'Chờ xác nhận') ...[
                        IconButton(
                          key: ValueKey('owner-booking-confirm-${b.id}'),
                          icon: const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 22),
                          tooltip: 'Xác nhận đơn',
                          onPressed: () async {
                            final ok = await FirestoreService.confirmBooking(b.id);
                            if (!mounted) return;
                            if (!ok) {
                              _showToast('Không xác nhận được đơn ${b.id}. Kiểm tra kết nối rồi thử lại.', isError: true);
                              return;
                            }
                            setState(() => b.status = 'Đã xác nhận');
                            _showToast('Đã xác nhận đơn ${b.id} (đã nhận tiền chuyển khoản)!');
                          },
                        ),
                        IconButton(
                          key: ValueKey('owner-booking-cancel-${b.id}'),
                          icon: const Icon(Icons.cancel_outlined, color: Color(0xFFEF4444), size: 22),
                          tooltip: 'Hủy đơn',
                          onPressed: () => _confirmCancelBooking(b),
                        ),
                      ],
                      if (b.status == 'Đã xác nhận')
                        IconButton(
                          key: ValueKey('owner-booking-complete-${b.id}'),
                          icon: const Icon(Icons.done_all, color: Color(0xFFA78BFA), size: 22),
                          tooltip: 'Đánh dấu hoàn thành',
                          onPressed: () async {
                            final ok = await FirestoreService.updateBookingStatus(b.id, 'Hoàn thành');
                            if (!mounted) return;
                            if (!ok) {
                              _showToast('Không cập nhật được đơn ${b.id}. Kiểm tra kết nối rồi thử lại.', isError: true);
                              return;
                            }
                            setState(() => b.status = 'Hoàn thành');
                            _showToast('Đơn ${b.id} đã hoàn thành!');
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Hủy đơn của khách: hỏi lại trước vì khách sẽ thấy đơn chuyển sang "Đã hủy".
  void _confirmCancelBooking(BookingItem b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Hủy đơn này?', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
          'Đơn ${b.id} của ${b.customer} (${b.time} - ${b.date}) sẽ chuyển sang "Đã hủy". '
          'Nếu khách đã chuyển khoản, bạn cần tự hoàn tiền cho khách.',
          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Giữ đơn')),
          FilledButton(
            key: const ValueKey('owner-booking-confirm-cancel'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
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
  // TAB 4: KHÁCH HÀNG CỦA SÂN TÔI
  // ==========================================
  Widget _buildCustomersTab() {
    final filtered = _myCustomers.where((c) {
      final q = _searchCustomerQuery.toLowerCase().trim();
      return q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.email.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: Color(0xFF94A3B8), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _searchCustomerQuery = val),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Tìm khách hàng theo tên, SĐT...',
                      hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) {
              final c = filtered[i];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF38BDF8),
                      child: Text(c.name.isNotEmpty ? c.name[0] : 'K', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('SĐT: ${c.phone} • Môn: ${c.favoriteSport}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(c.totalSpent, style: const TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold, fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text('${c.bookingsCount} lượt đặt', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerKpiCard(String title, String val, IconData icon, Color color, String sub) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 6),
          Text(val, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildStatusFilterChip(String label, String key) {
    final selected = _selectedStatusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedStatusFilter = key),
      selectedColor: const Color(0xFF38BDF8),
      backgroundColor: const Color(0xFF0F172A),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF94A3B8),
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: selected ? const Color(0xFF38BDF8) : const Color(0xFF334155)),
    );
  }
}
