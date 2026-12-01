import 'package:shared_preferences/shared_preferences.dart';

/// 첫 실행 안내(앱 소개, 카메라 권한 안내)를 이미 봤는지 기기에 기억한다.
class OnboardingPrefs {
  OnboardingPrefs._();

  static const _onboardingKey = 'onboarding_seen';
  static const _cameraPrimerKey = 'camera_primer_seen';

  /// 앱 소개를 본 적이 있으면 true. 읽지 못해도 true — 못 읽었다고 매번 띄우지 않는다.
  static Future<bool> loadSeen() => _load(_onboardingKey);

  static Future<void> markSeen() => _mark(_onboardingKey);

  /// 카메라 권한 안내를 본 적이 있으면 true.
  static Future<bool> loadCameraPrimerSeen() => _load(_cameraPrimerKey);

  static Future<void> markCameraPrimerSeen() => _mark(_cameraPrimerKey);

  static Future<bool> _load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> _mark(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, true);
    } catch (_) {
      // 저장하지 못해도 이번 실행은 이미 봤다. 다음 실행에 한 번 더 보일 뿐이다.
    }
  }
}
