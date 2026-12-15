import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../shared/dialogs/claim_verification_dialog.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../data/models/item_model.dart';
import '../../data/repositories/claim_repository.dart';
import '../state/feed_provider.dart';

final itemDetailProvider = StreamProvider.family<ItemModel, String>((ref, id) {
  final repo = ref.watch(itemRepositoryProvider);
  return repo.watchItemById(id);
});

class ItemDetailScreen extends ConsumerWidget {
  final String itemId;

  const ItemDetailScreen({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageCacheWidth =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(1, 2048)
            .toInt();
    final detailAsync = ref.watch(itemDetailProvider(itemId));

    return Scaffold(
      body: detailAsync.when(
        data: (item) {
          final isLost = item.type == ItemType.lost;
          final badgeColor = isLost ? AppColors.lost : AppColors.found;
          final badgeBg = isLost ? AppColors.lostBg : AppColors.foundBg;
          final badgeIcon = isLost
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline_rounded;

          return Stack(
            children: [
              // Scrollable Content
              CustomScrollView(
                slivers: [
                  // Edge-to-edge Hero Image App Bar
                  SliverAppBar(
                    expandedHeight: 280,
                    pinned: true,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Hero(
                        tag: 'item-img-${item.id}',
                        child: Container(
                          color: const Color(0xFFE2E8F0),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (item.imageUrl case final imageUrl?)
                                Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  cacheWidth: imageCacheWidth,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.image_outlined,
                                      size: 72,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                )
                              else
                                const Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    size: 72,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              Positioned(
                                bottom: 16,
                                right: 16,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.photo_camera_outlined,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        '1 of 1',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Detail Body
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Status Badge + Category
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: badgeColor,
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      badgeIcon,
                                      size: 16,
                                      color: badgeColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isLost ? 'LOST ITEM' : 'FOUND ITEM',
                                      style: TextStyle(
                                        color: badgeColor,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${item.distanceMiles} mi from you',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(item.title, style: AppTextStyles.heading1),
                          const SizedBox(height: 6),
                          Text(
                            'Reported by ${item.userName}',
                            style: AppTextStyles.caption,
                          ),
                          const Divider(height: 32),

                          // Description
                          const Text(
                            'Item Description',
                            style: AppTextStyles.heading3,
                          ),
                          const SizedBox(height: 8),
                          Text(item.description, style: AppTextStyles.body),
                          const SizedBox(height: 24),

                          // Privacy-safe Approximate Location (Phase 6)
                          const Text(
                            'Last Known Location',
                            style: AppTextStyles.heading3,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.location_on,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.locationName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Snapped to public landmark for privacy',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Safety Handover Tips (Phase 1 & 6 Persona B)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Safe Exchange Tip: Always meet at well-lit public spots (e.g. coffee shop, police station lobby). Never send money upfront.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF1E3A8A),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Sticky Bottom Action Button (Phase 3 & 6)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: const Border(
                      top: BorderSide(color: AppColors.border),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: PrimaryButton(
                    text: isLost
                        ? 'I Found This Item'
                        : 'Claim Item (Verify Ownership)',
                    icon: isLost
                        ? Icons.check_circle_outline
                        : Icons.lock_outline,
                    onPressed: () {
                      if (isLost) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Messaging is not available yet. Please check back later.',
                            ),
                          ),
                        );
                      } else {
                        showClaimVerificationDialog(
                          context,
                          itemTitle: item.title,
                          onSuccess: (ownershipDetails) async {
                            try {
                              await ref
                                  .read(claimRepositoryProvider)
                                  .submitClaim(
                                    item: item,
                                    ownershipDetails: ownershipDetails,
                                  );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Ownership claim submitted for administrator review.',
                                  ),
                                  backgroundColor: AppColors.found,
                                ),
                              );
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not submit claim: $error',
                                  ),
                                  backgroundColor: AppColors.lost,
                                ),
                              );
                            }
                          },
                        );
                      }
                    },
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(backendReadErrorMessage(err))),
      ),
    );
  }
}
