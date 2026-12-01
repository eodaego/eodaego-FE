import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../constants/app_colors.dart';
import '../constants/spacing_and_radius.dart';
import '../constants/text_styles.dart';
import '../../features/course/domain/entities/course_entity.dart';
import 'app_badge.dart';
import 'app_button.dart';
import 'course_route_preview.dart';

/// 코스 카드 — 태그 뱃지 + 번호 장소 리스트 + 하트 토글 + CTA.
/// 코스 결과·즐겨찾기에서 공용.
class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.course,
    required this.saved,
    this.onToggleSaved,
    this.onGo,
  });

  final CourseEntity course;
  final bool saved;
  final VoidCallback? onToggleSaved;
  final VoidCallback? onGo;

  /// 도감에 담을 수 있는 장소(`catalogItemId` 있음)가 얼마나 담겼는지 한 줄.
  ///
  /// 구경만 하는 장소는 세지 않는다. 담을 곳이 없는 코스는 줄 자체를 그리지 않는다.
  List<Widget> _summary() {
    final collectable = course.places.where((p) => p.catalogItemId != null);
    final total = collectable.length;
    if (total == 0) return const [];
    final done = collectable.where((p) => p.collected).length;
    final text = done == total
        ? '이 코스의 친구를 다 모았어요'
        : done == 0
        ? '새 친구 $total곳이 기다려요'
        : '$done곳 담았어요 · ${total - done}곳 남았어요';
    return [
      SizedBox(height: AppSpacing.md.h),
      Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md.w,
          vertical: 10.h,
        ),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(AppRadius.sm.r),
        ),
        child: Text(
          text,
          style: AppTextStyles.label16Semibold.copyWith(
            color: AppColors.primaryDark,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.base.w),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg.r),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Badges wrap to the next line instead of overflowing next to the heart
              // 뱃지가 하트 옆에서 넘치지 않고 다음 줄로 내려간다
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm.w,
                  runSpacing: AppSpacing.xs.h,
                  children: [
                    AppBadge.category(
                      course.dominantCategory,
                      label: course.badgeLabel,
                    ),
                    AppBadge(
                      label: course.durationLabel,
                      background: AppColors.surfaceDim,
                      foreground: AppColors.muted,
                    ),
                    AppBadge(
                      label: course.gateLabel,
                      background: AppColors.surfaceDim,
                      foreground: AppColors.muted,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleSaved,
                tooltip: saved ? '저장 지우기' : '저장',
                icon: Icon(
                  saved ? Icons.favorite : Icons.favorite_border,
                  size: 24.w,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.xs.h),
          Text(
            course.title,
            style: AppTextStyles.display19.copyWith(color: AppColors.ink),
          ),
          SizedBox(height: AppSpacing.md.h),
          CourseRoutePreview(course: course),
          ..._summary(),
          SizedBox(height: AppSpacing.md.h),
          for (var i = 0; i < course.places.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm.h),
              child: Row(
                children: [
                  _NumberDot(
                    number: i + 1,
                    color: course.places[i].category.color,
                    done: course.places[i].collected,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      course.places[i].name,
                      style: AppTextStyles.body15.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (course.places[i].collected)
                    Text(
                      '도감에 있어요',
                      style: AppTextStyles.caption14.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
          SizedBox(height: AppSpacing.sm.h),
          AppButton(
            text: '이 코스로 갈래!',
            width: double.infinity,
            height: 52.h,
            // 카드(radius 24) 내부 버튼은 radius 12 (동심원 규칙)
            borderRadius: BorderRadius.circular(AppRadius.sm.r),
            textStyle: AppTextStyles.display17,
            onPressed: onGo,
          ),
        ],
      ),
    );
  }
}

/// 코스 순서 번호 원 — 카테고리색 solid + 흰 Ssurround 숫자.
class _NumberDot extends StatelessWidget {
  const _NumberDot({
    required this.number,
    required this.color,
    required this.done,
  });

  final int number;
  final Color color;

  /// 도감에 담은 장소는 번호 대신 체크를 그린다.
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24.w,
      height: 24.w,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: Center(
        child: done
            ? Icon(Icons.check_rounded, size: 16.w, color: AppColors.onPrimary)
            : Text(
                '$number',
                // 코스 스텝 번호 숫자는 Ssurround (디자인 시스템)
                style: AppTextStyles.display16.copyWith(
                  color: AppColors.onPrimary,
                ),
              ),
      ),
    );
  }
}
