import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'package:tesoro_nft_app/consts/app_colors.dart';
import 'package:tesoro_nft_app/consts/app_text_styles.dart';
import 'package:tesoro_nft_app/custom_widgets/custom_btn.dart';

class MessageDialog extends StatelessWidget {
  const MessageDialog(
      {super.key,
      required this.btnTapped,
      required this.btnTxt,
      required this.imageUrl,
      required this.subtitle,
      required this.title});
  final String imageUrl, title, subtitle, btnTxt;
  final VoidCallback btnTapped;

  Widget _buildIcon() {
    if (imageUrl.endsWith('.json')) {
      return LottieBuilder.asset(imageUrl, height: 140, width: 140);
    }
    if (imageUrl.endsWith('.svg')) {
      return SvgPicture.asset(imageUrl);
    }
    return Image.asset(imageUrl);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.light,
      icon: _buildIcon(),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: AppTextStyles.headingMedium,
      ),
      content: Text(
        subtitle,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyMedium,
      ),
      actions: [
        CustomBtn(text: btnTxt, onBtnTap: btnTapped),
      ],
    );
  }
}
