import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_colors.dart';

/// 지도 정보 카드 오른쪽 위의 닫기 버튼. 터치 영역은 최소 48이다.
class CardCloseButton extends StatelessWidget {
  const CardCloseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: '닫기',
      constraints: BoxConstraints.tightFor(width: 48.w, height: 48.h),
      padding: EdgeInsets.zero,
      icon: Icon(Icons.close_rounded, size: 22.w, color: AppColors.muted),
    );
  }
}
