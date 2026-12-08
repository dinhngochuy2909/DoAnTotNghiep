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
            title: Row(
              children: [
                Icon(isEdit ? Icons.edit_outlined : Icons.add_business_outlined, color: AppColors.primaryDeep),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEdit ? 'Chỉnh sửa sân' : 'Đăng ký cụm sân mới',
                    style: const TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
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
                        decoration: BoxDecoration(color: _warnBg, borderRadius: BorderRadius.circular(AppRadius.md)),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: _warnText, size: 18),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sân mới sẽ được gửi cho quản trị viên duyệt trước khi mở bán.',
                                style: TextStyle(color: _warnText, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _dialogField('Tên cụm sân *', nameCtrl, 'VD: Cụm Sân Pickleball & Badminton Chùa Bộc'),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _dialogDropdown(
                            'Môn thể thao *',
                            selectedType,
                            const {
                              'pickleball': 'Pickleball',
                              'badminton': 'Cầu lông',
                              'football': 'Bóng đá',
                              'tennis': 'Tennis',
                              'basketball': 'Bóng rổ',
                            },
                            (val) => setDialogState(() {
                              selectedType = val;
                              final list = _sampleImages[val] ?? _sampleImages['pickleball']!;
                              imageCtrl.text = list[0];
                              if (!isEdit) courtsCtrl.text = Venue.defaultCourtCount(val).toString();
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _dialogDropdown(
                            'Quận/Huyện *',
                            selectedDist,
                            {for (final d in {..._districts, selectedDist}) d: d},
                            (val) => setDialogState(() => selectedDist = val),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _dialogField('Địa chỉ cụ thể *', addressCtrl, 'VD: 18 Chùa Bộc, Đống Đa, Hà Nội'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _dialogField('Giá thuê/giờ *', priceCtrl, '120k - 220k/h')),
                        const SizedBox(width: 10),
                        Expanded(child: _dialogField('Giờ mở cửa', hoursCtrl, '06:00 – 23:00')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _dialogField('Số sân con trong cụm (1–30) *', courtsCtrl, 'VD: 8'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Hình ảnh sân *', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                        if (imageCtrl.text.startsWith('data:image'))
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded, size: 14, color: _okText),
                              SizedBox(width: 4),
                              Text('Đã tải từ máy', style: TextStyle(color: _okText, fontSize: 11, fontWeight: FontWeight.w700)),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Stack(
                        children: [
                          Container(
                            height: 120,
                            width: double.infinity,
                            color: AppColors.lineSoft,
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
                                  CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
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
                          child: FilledButton.icon(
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
                            icon: const Icon(Icons.upload_file_rounded, size: 16),
                            label: const Text('Tải ảnh từ máy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDark),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => setDialogState(() => showUrlField = !showUrlField),
                          icon: Icon(showUrlField ? Icons.close_rounded : Icons.link_rounded, size: 14),
                          label: Text(showUrlField ? 'Ẩn URL' : 'Dán URL', style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),

                    if (showUrlField) ...[
                      const SizedBox(height: 6),
                      TextField(
                        controller: imageCtrl,
                        style: const TextStyle(color: AppColors.ink, fontSize: 12),
                        decoration: InputDecoration(
                          hintText: 'Dán đường dẫn URL ảnh...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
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
                        const Text('Chọn mẫu: ', style: TextStyle(color: AppColors.muted, fontSize: 11)),
                        ...(_sampleImages[selectedType] ?? _sampleImages['pickleball']!).asMap().entries.map((entry) {
                          final idx = entry.key;
                          final url = entry.value;
                          final isSelected = imageCtrl.text == url;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              label: Text('Mẫu ${idx + 1}', style: TextStyle(
                                fontSize: 10,
                                color: isSelected ? AppColors.primaryDeep : AppColors.body,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                              )),
                              onPressed: () => setDialogState(() => imageCtrl.text = url),
                              backgroundColor: isSelected ? AppColors.primarySoft : AppColors.surface,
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
                child: const Text('Hủy'),
              ),
              FilledButton(
                key: const ValueKey('owner-venue-save'),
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
                style: FilledButton.styleFrom(backgroundColor: AppColors.primaryDeep),
                child: Text(isEdit ? 'Lưu & gửi duyệt' : 'Gửi đăng ký'),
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
        title: const Text('Xóa sân này?', style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        content: Text('Bạn có chắc chắn muốn xóa "${v.name}" khỏi danh sách sân của mình?',
            style: const TextStyle(color: AppColors.body, fontSize: 13.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            key: const ValueKey('owner-venue-confirm-delete'),
            onPressed: () async {
              final deleted = await FirestoreService.deleteVenue(v.id);
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              if (!deleted) {
                _showToast('Không xóa được sân ${v.name}. Kiểm tra kết nối rồi thử lại.', isError: true);
                return;
              }
              setState(() => _allVenues.removeWhere((item) => item.id == v.id));
              _showToast('Đã xóa sân ${v.name}.');
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Xóa sân'),
          ),
        ],
      ),
    );
  }

  Widget _dialogDropdown(String label, String value, Map<String, String> items, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.line),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              style: const TextStyle(color: AppColors.ink, fontSize: 13, fontFamily: AppTheme.fontFamily),
              items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (val) {
                if (val != null) onChanged(val);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _dialogField(String label, TextEditingController ctrl, String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          style: const TextStyle(color: AppColors.ink, fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.faint, fontSize: 12),
            isDense: true,
            enabledBorder: border(AppColors.line),
            focusedBorder: border(AppColors.primary),
            border: border(AppColors.line),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          ),
        ),
      ],
    );
  }
}
