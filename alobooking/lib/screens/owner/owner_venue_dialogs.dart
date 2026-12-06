// ignore_for_file: invalid_use_of_protected_member
part of '../owner_screen.dart';

extension _OwnerVenueDialogs on _OwnerScreenState {
  // ==========================================
  // DIALOG THÊM / SỬA SÂN CHO CHỦ SÂN
  // ==========================================
  void _openVenueDialog(Venue? existing) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    String selectedType = existing?.type ?? 'pickleball';
    String selectedDist = existing?.district ?? 'Đống Đa';
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final priceCtrl = TextEditingController(text: existing?.price ?? '120k - 220k/h');
    final hoursCtrl = TextEditingController(text: existing?.hours ?? '06:00 – 23:00');
    final courtsCtrl = TextEditingController(text: (existing?.courts ?? Venue.defaultCourtCount(selectedType)).toString());
    final tagsCtrl = TextEditingController(
        text: existing?.tags.join(', ') ?? 'Mái che cao, Đèn LED, Thảm chuẩn, Chỗ đỗ xe');
    final imageCtrl = TextEditingController(
      text: existing?.image ?? _sampleImages['pickleball']![0],
    );
    bool isUploadingImage = false;
    bool showUrlField = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(isEdit ? Icons.edit : Icons.add_circle, color: const Color(0xFF38BDF8)),
                const SizedBox(width: 8),
                Text(
                  isEdit ? 'Chỉnh Sửa Sân Của Tôi' : 'Đăng Ký Cụm Sân Mới (Chờ Duyệt)',
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isEdit)
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBBF24).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFBBF24).withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: Color(0xFFFBBF24), size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sân tạo mới sẽ gửi yêu cầu kiểm duyệt tới Super Admin trước khi được mở bán chính thức.',
                                style: TextStyle(color: Color(0xFFFBBF24), fontSize: 11.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _dialogField('Tên Cụm Sân *', nameCtrl, 'VD: Cụm Sân Pickleball & Badminton Chùa Bộc'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Môn Thể Thao *', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFF334155)),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedType,
                                    isExpanded: true,
                                    dropdownColor: const Color(0xFF0F172A),
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    items: const [
                                      DropdownMenuItem(value: 'pickleball', child: Text('🏓 Pickleball')),
                                      DropdownMenuItem(value: 'badminton', child: Text('🏸 Cầu lông')),
                                      DropdownMenuItem(value: 'football', child: Text('⚽ Bóng đá')),
                                      DropdownMenuItem(value: 'tennis', child: Text('🎾 Tennis')),
                                      DropdownMenuItem(value: 'basketball', child: Text('🏀 Bóng rổ')),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setDialogState(() {
                                          selectedType = val;
                                          final list = _sampleImages[val] ?? _sampleImages['pickleball']!;
                                          imageCtrl.text = list[0];
                                          if (!isEdit) courtsCtrl.text = Venue.defaultCourtCount(val).toString();
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Quận/Huyện *', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFF334155)),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedDist,
                                    isExpanded: true,
                                    dropdownColor: const Color(0xFF0F172A),
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    items: {..._districts, selectedDist}.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                                    onChanged: (val) {
                                      if (val != null) setDialogState(() => selectedDist = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _dialogField('Địa Chỉ Cụ Thể *', addressCtrl, 'VD: 18 Chùa Bộc, Đống Đa, Hà Nội'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _dialogField('Giá Thuê/Giờ *', priceCtrl, '120k - 220k/h')),
                        const SizedBox(width: 10),
                        Expanded(child: _dialogField('Giờ Mở Cửa', hoursCtrl, '06:00 – 23:00')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _dialogField('Số Sân Con Trong Cụm (1–30) *', courtsCtrl, 'VD: 8'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hình Ảnh Sân *', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        if (imageCtrl.text.startsWith('data:image'))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('✓ Đã tải từ máy', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          Container(
                            height: 120,
                            width: double.infinity,
                            color: const Color(0xFF0F172A),
                            child: VenueImageView(
                              imageUrl: imageCtrl.text,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (isUploadingImage)
                            Container(
                              height: 120,
                              width: double.infinity,
                              color: Colors.black.withValues(alpha: 0.55),
                              alignment: Alignment.center,
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(color: Color(0xFF38BDF8), strokeWidth: 2),
                                  SizedBox(height: 6),
                                  Text('Đang tải và tối ưu ảnh...', style: TextStyle(color: Colors.white, fontSize: 11)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Hàng nút chọn ảnh
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isUploadingImage
                                ? null
                                : () async {
                                    setDialogState(() => isUploadingImage = true);
                                    try {
                                      final picked = await pickAndProcessImage();
                                      if (picked != null && picked.isNotEmpty) {
                                        setDialogState(() => imageCtrl.text = picked);
                                      }
                                    } catch (e) {
                                      debugPrint('Error picking image: $e');
                                    } finally {
                                      setDialogState(() => isUploadingImage = false);
                                    }
                                  },
                            icon: const Icon(Icons.upload_file, size: 16),
                            label: const Text(
                              '📁 TẢI ẢNH TỪ MÁY TÍNH',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => setDialogState(() => showUrlField = !showUrlField),
                          icon: Icon(showUrlField ? Icons.close : Icons.link, size: 14),
                          label: Text(showUrlField ? 'Ẩn URL' : 'Dán URL', style: const TextStyle(fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF94A3B8),
                            side: const BorderSide(color: Color(0xFF475569)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),

                    if (showUrlField) ...[
                      const SizedBox(height: 6),
                      TextField(
                        controller: imageCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'Dán đường dẫn URL ảnh...',
                          hintStyle: const TextStyle(color: Color(0xFF64748B)),
                          filled: true,
                          fillColor: const Color(0xFF0F172A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          isDense: true,
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                    ],

                    const SizedBox(height: 8),
                    // Wrap thay cho Row: kho ảnh mẫu có hàng chục ảnh nên phải xuống dòng
                    Wrap(
                      spacing: 0,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Chọn mẫu: ', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                        ...(_sampleImages[selectedType] ?? _sampleImages['pickleball']!).asMap().entries.map((entry) {
                          final idx = entry.key;
                          final url = entry.value;
                          final isSelected = imageCtrl.text == url;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              label: Text('Mẫu ${idx + 1}', style: TextStyle(
                                fontSize: 10,
                                color: isSelected ? const Color(0xFF38BDF8) : Colors.white70,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              )),
                              onPressed: () => setDialogState(() => imageCtrl.text = url),
                              backgroundColor: isSelected ? const Color(0xFF0284C7).withValues(alpha: 0.3) : const Color(0xFF0F172A),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: Color(0xFF94A3B8))),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty || addressCtrl.text.trim().isEmpty) {
                    _showToast('Vui lòng nhập tên cụm sân và địa chỉ!', isError: true);
                    return;
                  }

                  final tagsList = tagsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                  final courtCount = (int.tryParse(courtsCtrl.text.trim()) ?? Venue.defaultCourtCount(selectedType)).clamp(1, 30);

                  if (isEdit) {
                    final updated = existing.copyWith(
                      name: nameCtrl.text.trim(),
                      type: selectedType,
                      district: selectedDist,
                      address: addressCtrl.text.trim(),
                      price: priceCtrl.text.trim(),
                      hours: hoursCtrl.text.trim(),
                      tags: tagsList.isNotEmpty ? tagsList : existing.tags,
                      image: imageCtrl.text.trim().isNotEmpty ? imageCtrl.text.trim() : existing.image,
                      courtCount: courtCount,
                      // Sửa sân cũng chuyển về pending để Admin duyệt lại nếu cần
                      approvalStatus: 'pending',
                    );
                    final saved = await FirestoreService.updateVenue(updated);
                    if (!saved) {
                      _showToast('Không lưu được thay đổi. Kiểm tra kết nối rồi thử lại.', isError: true);
                      return;
                    }
                    final idx = _allVenues.indexWhere((v) => v.id == updated.id);
                    if (idx != -1) {
                      setState(() => _allVenues[idx] = updated);
                    }
                    _showToast('Đã cập nhật sân. Đang chờ Admin duyệt lại thông tin!');
                  } else {
                    // Mã sân là mã tài liệu: lấy số lớn nhất đang có cộng 1. Hai chủ sân đăng ký cùng lúc mà trùng mã
                    // thì lần ghi sau bị Firestore từ chối (mã đã tồn tại) và được báo lại ở dưới.
                    final newId = _allVenues.fold<int>(0, (top, v) => v.id > top ? v.id : top) + 1;
                    final newVenue = Venue(
                      id: newId,
                      name: nameCtrl.text.trim(),
                      type: selectedType,
                      district: selectedDist,
                      distance: '1.2km',
                      address: addressCtrl.text.trim(),
                      hours: hoursCtrl.text.trim(),
                      tags: tagsList.isNotEmpty ? tagsList : ['Sân chuẩn', 'Có đèn đêm'],
                      rating: 4.8,
                      price: priceCtrl.text.trim(),
                      lat: 21.0180,
                      lng: 105.8250,
                      image: imageCtrl.text.trim().isNotEmpty ? imageCtrl.text.trim() : _sampleImages['pickleball']![0],
                      logo: _sampleImages['pickleball']![0],
                      ownerId: _currentOwnerId,
                      ownerName: _currentOwnerName,
                      courtCount: courtCount,
                      approvalStatus: 'pending', // Yêu cầu admin duyệt
                    );
                    final created = await FirestoreService.addVenue(newVenue);
                    if (!created) {
                      _showToast('Không đăng ký được sân. Kiểm tra kết nối rồi thử lại.', isError: true);
                      return;
                    }
                    setState(() => _allVenues.insert(0, newVenue));
                    _showToast('Đăng ký sân thành công! Hồ sơ đang chờ Super Admin phê duyệt.');
                  }
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0EA5E9),
                  foregroundColor: Colors.white,
                ),
                child: Text(isEdit ? 'Lưu & Gửi Duyệt' : 'Gửi Đăng Ký Sân'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteVenue(Venue v) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Xác Nhận Xóa Sân', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: Text('Bạn có chắc chắn muốn xóa "${v.name}" khỏi danh sách sân của mình?',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          ElevatedButton(
            onPressed: () async {
              await FirestoreService.deleteVenue(v.id);
              if (!mounted || !ctx.mounted) return;
              setState(() => _allVenues.removeWhere((item) => item.id == v.id));
              Navigator.pop(ctx);
              _showToast('Đã xóa sân ${v.name}!', isError: true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: const Text('Xóa Sân', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController ctrl, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF334155)),
          ),
          child: TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }
}
