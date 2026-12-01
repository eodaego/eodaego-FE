import '../domain/entities/weather_condition.dart';
import '../domain/entities/weather_entity.dart';

/// 비 올 확률이 이 값 이상이면 우산을 권한다.
const _rainChanceThreshold = 60;

/// 앞으로 이만큼 안의 예보만 본다.
const _lookAhead = Duration(hours: 12);

/// 날씨 상세 맨 위에 둘 한 줄 안내 — "그래서 뭘 하면 되는지".
///
/// 지금 내리는 중이면 그걸, 아니면 앞으로 12시간 안에 확률이 높은 첫 시각을,
/// 그것도 없으면 비 소식이 없다는 걸 알린다. 예보가 하나도 없으면 null이다.
///
/// **주의**: [now]는 `nowKst()`로 만든 KST 벽시계여야 한다.
String? weatherAdvice(WeatherEntity weather, DateTime now) {
  final precipitation = weather.precipitation;
  if (precipitation != null && precipitation.isFalling) {
    return precipitation == WeatherPrecipitation.snow
        ? '지금 눈이 내려요. 따뜻하게 입고 나가요'
        : '지금 비나 눈이 내려요. 우산을 챙기면 좋아요';
  }

  final soon = weather
      .upcomingFrom(now)
      .where((f) => f.dateTime.difference(now) <= _lookAhead)
      .toList();
  if (soon.isEmpty) return null;

  for (final f in soon) {
    if (f.precipitationProbability >= _rainChanceThreshold) {
      return '${f.dateTime.hour}시쯤 비나 눈이 올 확률이 '
          '${f.precipitationProbability}%예요. 우산을 챙기면 좋아요';
    }
  }
  return '앞으로 12시간은 비 소식이 없어요';
}
