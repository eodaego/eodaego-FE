import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 첫 실행 소개를 봤는지. 기본값 true라 값을 주입하지 않는 곳(테스트 등)은
/// 소개 없이 지금처럼 동작한다. `main`이 기기에 저장된 값으로 덮어쓴다.
final onboardingSeenProvider = StateProvider<bool>((ref) => true);

/// 카메라 권한 안내를 봤는지. 기본값 true라 값을 주입하지 않는 곳은 안내 없이
/// 바로 카메라를 연다. `main`이 기기에 저장된 값으로 덮어쓴다.
final cameraPrimerSeenProvider = StateProvider<bool>((ref) => true);
