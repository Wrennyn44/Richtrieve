import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../data/models/item_model.dart';

class FeedItemCard extends StatelessWidget {
  final ItemModel item;
  final VoidCallback onTap;

  const FeedItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLost = item.type == ItemType.lost;
    final badgeColor = isLost ? AppColors.lost : AppColors.found;
    final badgeBg = isLost ? AppColors.lostBg : AppColors.foundBg;
    final badgeIcon = isLost
        ? Icons.warning_amber_rounded
        : Icons.check_circle_outline_rounded;
    final badgeLabel = isLost ? 'LOST' : 'FOUND';

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.cardRadius),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 16:9 Image with Hero tag for smooth transition
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Hero(
                tag: 'item-img-${item.id}',
                child: Container(
                  color: const Color(0xFFF1F5F9),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          _getCategoryIcon(item.category),
                          size: 54,
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                      // Top Left: dual-coded status badge (color + icon + text)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: badgeColor, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(badgeIcon, size: 14, color: badgeColor),
                              const SizedBox(width: 4),
                              Text(
                                badgeLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: badgeColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Top Right: category pill
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.category,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Card content — dark text on white background
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Metadata row
                  Row(
                    children: [
                      const Icon(Icons.near_me_outlined,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        '${item.distanceMiles} mi away',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('•',
                          style:
                              TextStyle(color: Colors.grey.shade400)),
                      const SizedBox(width: 8),
                      Icon(Icons.schedule,
                          size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 4),
                      Text(
                        DateFormatter.timeAgo(item.reportedAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.shield_outlined,
                          size: 14, color: Color(0xFF10B981)),
                      const SizedBox(width: 3),
                      const Text(
                        'Verified',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'pets':
        return Icons.pets_outlined;
      case 'electronics':
        return Icons.devices_other_outlined;
      case 'keys':
        return Icons.vpn_key_outlined;
      case 'wallets':
        return Icons.wallet_outlined;
      case 'bags':
        return Icons.backpack_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }
}
