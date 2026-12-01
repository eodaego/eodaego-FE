import 'package:eodaego/features/weather/domain/entities/weather_condition.dart';
import 'package:eodaego/features/weather/domain/entities/weather_entity.dart';
import 'package:eodaego/features/weather/presentation/weather_advice.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 1, 14);

HourlyForecastEntity _f(int hour, int chance, {int day = 1}) =>
    HourlyForecastEntity(
      dateTime: DateTime(2026, 12, day, hour),
      temperature: 10,
      precipitationProbability: chance,
      skyLabel: '맑음',
      precipitationLabel: '없음',
    );

WeatherEntity _w(
  List<HourlyForecastEntity> forecast, {
  WeatherPrecipitation precipitation = WeatherPrecipitation.none,
}) => WeatherEntity(
  temperature: 10,
  humidity: 40,
  windSpeed: 1,
  skyLabel: '맑음',
  precipitationLabel: precipitation.label,
  hourlyForecast: forecast,
  precipitation: precipitation,
);

void main() {
  group('weatherAdvice', () {
    test('names_the_first_hour_at_or_above_threshold', () {
      final advice = weatherAdvice(
        _w([_f(15, 20), _f(17, 60), _f(18, 90)]),
        _now,
      );
      expect(advice, '17시쯤 비나 눈이 올 확률이 60%예요. 우산을 챙기면 좋아요');
    });

    test('ignores_chance_just_below_threshold_and_reports_no_rain', () {
      expect(
        weatherAdvice(_w([_f(15, 59), _f(16, 10)]), _now),
        '앞으로 12시간은 비 소식이 없어요',
      );
    });

    test('ignores_past_hours_and_hours_beyond_twelve', () {
      // 13시는 이미 지났고, 다음 날 6시는 12시간을 넘는다.
      expect(weatherAdvice(_w([_f(13, 90), _f(6, 90, day: 2)]), _now), isNull);
    });

    test('says_it_is_raining_now_before_looking_at_forecast', () {
      expect(
        weatherAdvice(
          _w([_f(15, 0)], precipitation: WeatherPrecipitation.rain),
          _now,
        ),
        '지금 비나 눈이 내려요. 우산을 챙기면 좋아요',
      );
      expect(
        weatherAdvice(
          _w([_f(15, 0)], precipitation: WeatherPrecipitation.snow),
          _now,
        ),
        '지금 눈이 내려요. 따뜻하게 입고 나가요',
      );
    });

    test('returns_null_without_forecast', () {
      expect(weatherAdvice(_w(const []), _now), isNull);
    });
  });
}
