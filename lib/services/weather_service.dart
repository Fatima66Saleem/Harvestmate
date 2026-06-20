import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class WeatherForecast {
  final DateTime date;
  final int weatherCode;
  final double maxTemp;
  final double minTemp;
  final int rainProbability;

  WeatherForecast({
    required this.date,
    required this.weatherCode,
    required this.maxTemp,
    required this.minTemp,
    required this.rainProbability,
  });

  // WMO Weather interpretation codes
  bool get isRaining => 
      (weatherCode >= 51 && weatherCode <= 67) || 
      (weatherCode >= 80 && weatherCode <= 99);
      
  IconData get iconData {
    if (weatherCode == 0) return Icons.wb_sunny_rounded;
    if (weatherCode >= 1 && weatherCode <= 3) return Icons.cloud_rounded;
    if (isRaining) return Icons.water_drop_rounded;
    if (weatherCode >= 71 && weatherCode <= 77) return Icons.ac_unit_rounded;
    if (weatherCode >= 95) return Icons.thunderstorm_rounded;
    return Icons.cloud_rounded;
  }

  String get conditionText {
    if (weatherCode == 0) return 'Clear';
    if (weatherCode == 1) return 'Mainly Clear';
    if (weatherCode == 2) return 'Partly Cloudy';
    if (weatherCode == 3) return 'Overcast';
    if (isRaining) return 'Rain / Showers';
    if (weatherCode >= 71 && weatherCode <= 77) return 'Snow';
    if (weatherCode >= 95) return 'Thunderstorm';
    return 'Cloudy';
  }
}

class WeatherService {
  static Future<Position?> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
    );
  }

  static Future<List<WeatherForecast>?> fetch7DayForecast() async {
    try {
      final pos = await getCurrentLocation();
      if (pos == null) return null;

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=${pos.latitude}&longitude=${pos.longitude}&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto'
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final daily = data['daily'];

        List<WeatherForecast> forecasts = [];
        for (int i = 0; i < daily['time'].length; i++) {
          forecasts.add(WeatherForecast(
            date: DateTime.parse(daily['time'][i]),
            weatherCode: daily['weather_code'][i],
            maxTemp: daily['temperature_2m_max'][i].toDouble(),
            minTemp: daily['temperature_2m_min'][i].toDouble(),
            rainProbability: daily['precipitation_probability_max'][i],
          ));
        }
        return forecasts;
      }
    } catch (e) {
      debugPrint('Error fetching weather: $e');
    }
    return null;
  }
}
