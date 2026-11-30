// ignore_for_file: invalid_use_of_protected_member
part of '../owner_screen.dart';

extension _OwnerVenuesTab on _OwnerScreenState {
  // ==========================================
  // TAB 1: QUẢN LÝ SÂN CỦA TÔI (CRUD + TRẠNG THÁI DUYỆT)
  // ==========================================
  Widget _buildMyVenuesTab() {
    final filtered = _myVenues.where((v) {
      final q = _searchVenueQuery.toLowerCase().trim();
      final matchQuery = q.isEmpty ||
          v.name.toLowerCase().contains(q) ||
          v.address.toLowerCase().contains(q) ||
          v.district.toLowerCase().contains(q);

      final matchStatus = _selectedStatusFilter == 'all' || v.approvalStatus == _selectedStatusFilter;
      return matchQuery && matchStatus;
    }).toList();

    final approvedCount = _myVenues.where((v) => v.isApproved).length;
    final pendingCount = _myVenues.where((v) => v.isPending).length;
    final rejectedCount = _myVenues.where((v) => v.isRejected).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. BANNER THÔNG BÁO VỀ QUY TRÌNH DUYỆT BÀI CỦA ADMIN
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0284C7).withValues(alpha: 0.2),
                  const Color(0xFF1E293B),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF0284C7).withValues(alpha: 0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_user_outlined, color: Color(0xFF38BDF8), size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chính Sách Kiểm Duyệt Bài Đăng Sân Thể Thao',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Khi bạn thêm mới hoặc cập nhật sân, bài đăng sẽ ở trạng thái "Chờ duyệt". Super Admin sẽ kiểm duyệt trong vòng 2-4 giờ để đảm bảo tính xác thực trước khi hiển thị công khai trên ứng dụng cho khách hàng.',
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. KPI THỐNG KÊ NHANH SÂN BÃI
          Row(
            children: [
              Expanded(
                child: _buildOwnerKpiCard(
                  'Tổng Cụm Sân',
                  '${_myVenues.length}',
                  Icons.stadium_outlined,
                  const Color(0xFF38BDF8),
                  'Thuộc quyền quản lý',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildOwnerKpiCard(
                  'Đã Duyệt (Công Khai)',
                  '$approvedCount',
                  Icons.check_circle_outline,
                  const Color(0xFF10B981),
                  'Khách đang đặt được',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildOwnerKpiCard(
                  'Chờ Admin Duyệt',
                  '$pendingCount',
                  Icons.hourglass_top,
                  const Color(0xFFFBBF24),
                  'Đang xử lý hồ sơ',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. SEARCH & BUTTON THÊM SÂN
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: Color(0xFF94A3B8), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                onChanged: (val) => setState(() => _searchVenueQuery = val),
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                decoration: const InputDecoration(
                                  hintText: 'Tìm trong danh sách sân của bạn...',
                                  hintStyle: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                            if (_searchVenueQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () => setState(() => _searchVenueQuery = ''),
                                child: const Icon(Icons.close, color: Color(0xFF94A3B8), size: 16),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => _openVenueDialog(null),
                      icon: const Icon(Icons.add_circle, size: 18),
                      label: const Text('ĐĂNG KÝ SÂN MỚI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0EA5E9),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Lọc theo trạng thái kiểm duyệt
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildStatusFilterChip('Tất cả (${_myVenues.length})', 'all'),
                      const SizedBox(width: 6),
                      _buildStatusFilterChip('Đã duyệt ($approvedCount)', 'approved'),
                      const SizedBox(width: 6),
                      _buildStatusFilterChip('Chờ duyệt ($pendingCount)', 'pending'),
                      if (rejectedCount > 0) ...[
                        const SizedBox(width: 6),
                        _buildStatusFilterChip('Bị từ chối ($rejectedCount)', 'rejected'),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. DANH SÁCH SÂN
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(40),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.sports_tennis, color: Color(0xFF64748B), size: 48),
                  SizedBox(height: 12),
                  Text('Chưa có sân nào phù hợp với bộ lọc', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14)),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final v = filtered[i];
                return _buildOwnerVenueCard(v);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOwnerVenueCard(Venue v) {
    Color statusBg = const Color(0xFF10B981).withValues(alpha: 0.15);
    Color statusColor = const Color(0xFF10B981);
    String statusText = '🟢 Đã duyệt • Công khai';
    IconData statusIcon = Icons.check_circle;

    if (v.isPending) {
      statusBg = const Color(0xFFFBBF24).withValues(alpha: 0.15);
      statusColor = const Color(0xFFFBBF24);
      statusText = '🟡 Chờ Admin duyệt';
      statusIcon = Icons.hourglass_top;
    } else if (v.isRejected) {
      statusBg = const Color(0xFFEF4444).withValues(alpha: 0.15);
      statusColor = const Color(0xFFEF4444);
      statusText = '🔴 Bị từ chối duyệt';
      statusIcon = Icons.cancel;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: v.isPending ? const Color(0xFFFBBF24).withValues(alpha: 0.5) : const Color(0xFF334155),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ảnh sân
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: VenueImageView(
                  imageUrl: v.displayImage,
                  width: 90,
                  height: 70,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),

              // Thông tin sân
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.name,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, color: statusColor, size: 12),
                              const SizedBox(width: 4),
                              Text(statusText, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${v.address} • Quận ${v.district}',
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text('Giá thuê: ${v.price}', style: const TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold, fontSize: 12.5)),
                        const SizedBox(width: 12),
                        Text('Giờ mở: ${v.hours}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.5)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (v.isRejected && v.rejectReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFFEF4444), size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Lý do Admin từ chối: ${v.rejectReason}',
                        style: const TextStyle(color: Color(0xFFEF4444), fontSize: 11.5)),
                  ),
                ],
              ),
            ),
          ],

          const Divider(color: Color(0xFF334155), height: 16),

          // Action row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mã sân: #${v.id} • Thể loại: ${v.type.toUpperCase()}',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
              ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _openVenueDialog(v),
                    icon: const Icon(Icons.edit, size: 14, color: Color(0xFF38BDF8)),
                    label: const Text('Chỉnh sửa', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _confirmDeleteVenue(v),
                    icon: const Icon(Icons.delete_outline, size: 14, color: Color(0xFFEF4444)),
                    label: const Text('Xóa sân', style: TextStyle(color: Color(0xFFEF4444), fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
