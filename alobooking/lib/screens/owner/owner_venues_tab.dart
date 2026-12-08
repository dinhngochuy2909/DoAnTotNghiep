// ignore_for_file: invalid_use_of_protected_member
part of '../owner_screen.dart';

extension _OwnerVenuesTab on _OwnerScreenState {
  // ==========================================
  // QUẢN LÝ SÂN CỦA TÔI (CRUD + TRẠNG THÁI DUYỆT)
  // ==========================================
  Widget _buildMyVenuesTab() {
    final mine = _myVenues;
    final q = _searchVenueQuery.toLowerCase().trim();
    final filtered = mine.where((v) {
      final matchQuery = q.isEmpty ||
          v.name.toLowerCase().contains(q) ||
          v.address.toLowerCase().contains(q) ||
          v.district.toLowerCase().contains(q);

      final matchStatus = _selectedStatusFilter == 'all' || v.approvalStatus == _selectedStatusFilter;
      return matchQuery && matchStatus;
    }).toList();

    final approvedCount = mine.where((v) => v.isApproved).length;
    final pendingCount = mine.where((v) => v.isPending).length;
    final rejectedCount = mine.where((v) => v.isRejected).length;

    return _ownerPage(
      title: 'Sân của tôi',
      trailing: FilledButton.icon(
        key: const ValueKey('owner-add-venue'),
        onPressed: () => _openVenueDialog(null),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Đăng ký sân mới'),
        style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep, foregroundColor: Colors.white),
      ),
      children: [
        _kpiRow([
          ('Tổng cụm sân', '${mine.length}', null),
          ('Đã duyệt', '$approvedCount', 'Khách đang đặt được'),
          ('Chờ duyệt', '$pendingCount', null),
        ]),
        const SizedBox(height: 12),
        _infoBanner('Sân mới hoặc vừa sửa sẽ chờ quản trị viên duyệt trước khi hiển thị công khai.'),
        const SizedBox(height: 12),
        _filterBar(
          _searchBox(
            'Tìm trong danh sách sân của bạn...',
            _searchVenueQuery,
            (val) => setState(() => _searchVenueQuery = val),
            key: const ValueKey('owner-venue-search'),
          ),
          [
            for (final (value, label) in [
              ('all', 'Tất cả (${mine.length})'),
              ('approved', 'Đã duyệt ($approvedCount)'),
              ('pending', 'Chờ duyệt ($pendingCount)'),
              if (rejectedCount > 0) ('rejected', 'Bị từ chối ($rejectedCount)'),
            ])
              _filterChip(label, _selectedStatusFilter == value, () => setState(() => _selectedStatusFilter = value),
                  key: ValueKey('owner-venue-filter-$value')),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _emptyCard(Icons.stadium_outlined, 'Chưa có sân nào phù hợp với bộ lọc')
        else
          for (final v in filtered) Padding(padding: const EdgeInsets.only(bottom: 10), child: _buildOwnerVenueCard(v)),
      ],
    );
  }

  Widget _buildOwnerVenueCard(Venue v) {
    final (statusText, statusColor, statusBg) = v.isPending
        ? ('Chờ duyệt', _warnText, _warnBg)
        : v.isRejected
            ? ('Bị từ chối', _dangerText, AppColors.dangerSoft)
            : ('Đã duyệt', _okText, AppColors.successSoft);

    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: VenueImageView(imageUrl: v.displayImage, width: 76, height: 60, fit: BoxFit.cover),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(v.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 2),
        Text('${Venue.courtLabel(v.type)} · ${v.price} · ${v.courts} sân · ${v.hours}',
            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.body, fontSize: 12)),
        Text('Mã #${v.id} · ${v.address}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _pill(statusText, statusColor, statusBg),
        _softButton('Chỉnh sửa', AppColors.primaryDeep, AppColors.primaryMist, () => _openVenueDialog(v),
            key: ValueKey('owner-venue-edit-${v.id}')),
        _softButton('Xóa', _dangerText, AppColors.dangerSoft, () => _confirmDeleteVenue(v),
            key: ValueKey('owner-venue-delete-${v.id}')),
      ],
    );

    return _card(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (_, box) => box.maxWidth >= 640
                ? Row(children: [thumb, const SizedBox(width: 12), Expanded(child: info), const SizedBox(width: 12), actions])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [thumb, const SizedBox(width: 12), Expanded(child: info)]),
                      const SizedBox(height: 10),
                      actions,
                    ],
                  ),
          ),
          if (v.isRejected && v.rejectReason.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(AppRadius.sm)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: _dangerText, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Lý do quản trị viên từ chối: ${v.rejectReason}',
                        style: const TextStyle(color: _dangerText, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
