import 'venue_detail_screen.dart';
import '../widgets/venue_image_view.dart';
import 'package:flutter/material.dart';
import '../models/venue.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_nav.dart';

/// Màn hình YÊU THÍCH — danh sách sân yêu thích của người dùng
class FavoritesScreen extends StatefulWidget {
  final List<Venue> allVenues;
  final Set<int> favoriteIds;
  final Function(int) onToggleFavorite;

  const FavoritesScreen({
    super.key,
    required this.allVenues,
    required this.favoriteIds,
    required this.onToggleFavorite,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  Widget build(BuildContext context) {
    final favorites =
        widget.allVenues.where((v) => widget.favoriteIds.contains(v.id)).toList();
    final wide = AppNav.isWide(context);
    final side = AppNav.sidePadding(MediaQuery.sizeOf(context).width, maxWidth: 900, min: 16);
    final count = favorites.isEmpty ? '' : ' (${favorites.length})';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: wide
          // đang ở đúng trang yêu thích nên nút trái tim không mở thêm trang nữa
          ? AppTopNav(venues: AppNav.fallback(widget.allVenues), onFavorites: () {})
          : AppBar(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
              shape: const Border(bottom: BorderSide(color: AppColors.line)),
              title: Text(
                'Sân yêu thích$count',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.ink),
              ),
            ),
      body: favorites.isEmpty
          ? _buildEmptyState()
          : ListView(
              padding: EdgeInsets.fromLTRB(side, wide ? 28 : 16, side, 24),
              children: [
                if (wide) ...[
                  Text(
                    'Sân yêu thích$count',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(height: 16),
                ],
                for (final v in favorites) _buildFavoriteCard(v),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: AppColors.dangerSoft, shape: BoxShape.circle),
            child: const Icon(Icons.favorite_border, size: 56, color: AppColors.danger),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chưa có sân yêu thích',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nhấn vào biểu tượng trái tim trên thẻ sân để\nlưu vào danh sách yêu thích',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(Venue venue) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VenueDetailScreen(
            venue: venue,
            isFavorite: true,
            onToggleFavorite: widget.onToggleFavorite,
          ),
        ),
      ),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(AppRadius.lg - 1)),
            child: SizedBox(
              width: 100,
              height: 100,
              child: VenueImageView(
                imageUrl: venue.displayImage,
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    venue.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF0F172A)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          venue.district,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star, size: 12, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 3),
                      Text(
                        venue.ratingLabel,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        venue.price,
                        style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0284C7),
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Remove favorite button
          IconButton(
            onPressed: () {
              widget.onToggleFavorite(venue.id);
              setState(() {});
            },
            tooltip: 'Bỏ yêu thích',
            icon: const Icon(Icons.favorite, color: AppColors.danger, size: 22),
          ),
        ],
      ),
    ),
  );
}
}
