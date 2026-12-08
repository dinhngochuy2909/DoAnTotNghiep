import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Bộ thành phần giao diện dùng chung cho khu quản trị: nội dung nền sáng, thẻ trắng viền mảnh, thanh bên xanh than.
class AdminUi {
  // Nền & bề mặt của phần nội dung
  static const bg = AppColors.bg;
  static const surface = AppColors.surface;
  static const surfaceAlt = AppColors.primaryMist;
  static const border = AppColors.line;

  // Chữ trên nền sáng
  static const text = AppColors.ink;
  static const muted = Color(0xFF475569);
  static const faint = AppColors.muted;

  // Thanh bên
  static const sidebar = Color(0xFF0F1B2D);
  static const sidebarBorder = Color(0xFF1E2B45);
  static const sidebarText = Color(0xFFF1F5F9);
  static const sidebarMuted = Color(0xFFA7B4CB);
  static const sidebarDanger = Color(0xFFFCA5A5);

  // Ngữ nghĩa (đủ đậm để làm chữ trên nền trắng)
  static const accent = AppColors.primary;
  /// Xanh lá dành riêng cho trạng thái thành công/đã duyệt/đã xác nhận (màu chủ đạo là xanh biển).
  static const success = Color(0xFF15803D);
  static const info = AppColors.primaryDark;
  static const warn = Color(0xFFB45309);
  static const danger = Color(0xFFDC2626);
  static const violet = Color(0xFF7C3AED);

  /// Huy hiệu số việc cần xử lý: chữ tối trên nền vàng.
  static const badge = AppColors.cta;

  /// Màu cố định cho từng môn để biểu đồ luôn đồng nhất.
  static Color sportColor(String sport) {
    switch (sport) {
      case 'Cầu lông':
        return AppColors.primaryDeep;
      case 'Pickleball':
        return const Color(0xFF38BDF8);
      case 'Bóng đá':
        return AppColors.cta;
      case 'Tennis':
        return const Color(0xFF8B5CF6);
      case 'Bóng rổ':
        return const Color(0xFFF97316);
      default:
        return AppColors.faint;
    }
  }

  static BoxDecoration card({Color? color, Color? borderColor}) => BoxDecoration(
        color: color ?? surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor ?? border),
      );

  static const TextStyle title = TextStyle(color: text, fontSize: 15, fontWeight: FontWeight.w700);
  static const TextStyle subtitle = TextStyle(color: muted, fontSize: 12.5);
  static const TextStyle caption = TextStyle(color: faint, fontSize: 11.5);
  static const TextStyle sidebarCaption = TextStyle(color: sidebarMuted, fontSize: 11.5);
}

/// Chip lọc: đang chọn thì tô đậm, chưa chọn thì nền trắng viền mảnh.
class AdminChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  const AdminChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color = AppColors.primaryDeep,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? color : AdminUi.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? color : AdminUi.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AdminUi.muted,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thẻ có tiêu đề (nền phẳng, viền mảnh).
class AdminCard extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AdminCard({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: AdminUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title!, style: AdminUi.title),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(subtitle!, style: AdminUi.subtitle),
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 18),
          ],
          child,
        ],
      ),
    );
  }
}

/// Nhãn trạng thái nhỏ.
class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const StatusPill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}

/// Ô chỉ số (KPI): tên, số lớn, thay đổi so với kỳ trước (chỉ hiện khi có cơ sở so sánh).
class KpiTile extends StatelessWidget {
  final String label;
  final String value;

  /// % thay đổi so với kỳ trước; null = không có dữ liệu kỳ trước.
  final double? change;

  /// true nếu tăng là điều xấu (ví dụ tỉ lệ hủy).
  final bool invertGood;
  final String? footnote;

  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.change,
    this.invertGood = false,
    this.footnote,
  });

  @override
  Widget build(BuildContext context) {
    final c = change;
    final up = c != null && c >= 0;
    final good = c == null ? true : (invertGood ? !up : up);
    final deltaColor = c == null || c.abs() < 0.05 ? AdminUi.faint : (good ? AdminUi.success : AdminUi.danger);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AdminUi.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AdminUi.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AdminUi.text,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (c != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: deltaColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 12, color: deltaColor),
                      const SizedBox(width: 2),
                      Text('${c.abs().toStringAsFixed(1)}%',
                          style: TextStyle(color: deltaColor, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Flexible(
                  child: Text('so với kỳ trước', style: AdminUi.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ] else
                Flexible(
                  child: Text(footnote ?? 'Chưa có kỳ trước để so sánh',
                      style: AdminUi.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Biểu đồ cột đơn giản có tooltip, nhãn thưa để không chồng chữ.
class MiniBarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final List<String> tooltips;
  final Color color;
  final double height;

  const MiniBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.tooltips,
    this.color = AdminUi.accent,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    final maxV = values.isEmpty ? 0.0 : values.reduce((a, b) => a > b ? a : b);
    final n = values.length;
    final step = n <= 12 ? 1 : (n <= 24 ? 2 : 5);
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Tooltip(
                      message: tooltips[i],
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: n > 20 ? 1 : 3),
                        child: FractionallySizedBox(
                          heightFactor: maxV <= 0 ? 0.02 : (values[i] / maxV).clamp(0.02, 1.0),
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            decoration: BoxDecoration(
                              color: values[i] <= 0 ? AdminUi.border : color,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: (i % step == 0 || i == n - 1)
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(labels[i], style: const TextStyle(color: AdminUi.faint, fontSize: 10.5)),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dòng thanh ngang: nhãn, giá trị, tỉ lệ.
class HBarRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final Color color;
  final String? note;

  const HBarRow({
    super.key,
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.color,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(color: AdminUi.text, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              Text(valueText,
                  style: const TextStyle(color: AdminUi.text, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio.isNaN ? 0 : ratio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AdminUi.border,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 3),
            Text(note!, style: AdminUi.caption),
          ],
        ],
      ),
    );
  }
}

/// Trạng thái rỗng: nói rõ vì sao chưa có số liệu.
class EmptyHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyHint({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AdminUi.faint, size: 28),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center, style: AdminUi.subtitle),
          ],
        ),
      ),
    );
  }
}

/// Bộ chọn phân đoạn (thay cho nút gradient phát sáng).
class SegmentedTabs extends StatelessWidget {
  final List<(String key, String label)> items;
  final String selected;
  final ValueChanged<String> onChanged;
  const SegmentedTabs({super.key, required this.items, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AdminUi.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminUi.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final it in items)
            InkWell(
              onTap: () => onChanged(it.$1),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: selected == it.$1 ? AppColors.primaryDeep : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  it.$2,
                  style: TextStyle(
                    color: selected == it.$1 ? Colors.white : AdminUi.muted,
                    fontSize: 12.5,
                    fontWeight: selected == it.$1 ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
