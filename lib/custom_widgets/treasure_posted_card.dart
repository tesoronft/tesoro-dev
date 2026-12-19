import 'package:flutter/material.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_strings.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/utils/set_image.dart';

class TreasurePostedCard extends StatelessWidget {
  const TreasurePostedCard({
    super.key,
    required this.condition,
    required this.imagePath,
    required this.itemName,
    required this.isCollected,
    this.priceText,
  });
  final String imagePath, itemName, condition;
  final bool isCollected;

  /// Optional value badge on the photo, e.g. "$80".
  final String? priceText;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topLeft,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: AppColors.light,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: AppColors.dark, blurRadius: 2)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SetImage(imagePath: imagePath),
                    if (priceText != null)
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.dark.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            priceText!,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.light,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 5),
                child: Text(
                  itemName,
                  style:
                      AppTextStyles.bodyMedium.copyWith(color: AppColors.dark),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 5, bottom: 5),
                child: RichText(
                    text: TextSpan(children: [
                  TextSpan(
                      text: AppStrings.condition,
                      style: AppTextStyles.labelMedium
                          .copyWith(fontWeight: FontWeight.bold)),
                  TextSpan(
                      text: condition,
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppColors.error)),
                ])),
              )
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(10), bottomRight: Radius.circular(10)),
            color: isCollected ? AppColors.error : AppColors.primary,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              isCollected ? AppStrings.collected : AppStrings.available,
              style: AppTextStyles.labelMedium.copyWith(color: AppColors.light),
            ),
          ),
        )
      ],
    );
  }
}
