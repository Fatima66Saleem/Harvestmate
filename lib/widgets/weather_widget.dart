import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/weather_service.dart';
import '../utils/ui_constants.dart';
import '../utils/l10n_helper.dart';
import '../utils/language_manager.dart';

class WeatherWidget extends StatefulWidget {
  const WeatherWidget({super.key});

  @override
  State<WeatherWidget> createState() => _WeatherWidgetState();
}

class _WeatherWidgetState extends State<WeatherWidget> {
  List<WeatherForecast>? _forecasts;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final data = await WeatherService.fetch7DayForecast();
    
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (data != null && data.isNotEmpty) {
          _forecasts = data;
        } else {
          _error = 'Unable to fetch weather';
        }
      });
    }
  }

  Color _getWeatherColor(WeatherForecast forecast) {
    if (forecast.weatherCode == 0) return Colors.amber[700]!; // Clear Sun
    if (forecast.weatherCode >= 1 && forecast.weatherCode <= 3) return Colors.blueGrey[600]!; // Clouds
    if (forecast.isRaining) return Colors.blue[600]!; // Rain
    if (forecast.weatherCode >= 71 && forecast.weatherCode <= 77) return Colors.cyan[600]!; // Snow
    if (forecast.weatherCode >= 95) return Colors.deepPurple[400]!; // Thunder
    return Colors.blueGrey;
  }

  String _translateCondition(String conditionText) {
    final lang = languageNotifier.value;
    if (lang == 'ur') {
      switch (conditionText) {
        case 'Clear': return 'صاف موسم';
        case 'Mainly Clear': return 'تقریباً صاف';
        case 'Partly Cloudy': return 'جزوی ابر';
        case 'Overcast': return 'مکمل ابر آلود';
        case 'Rain / Showers': return 'بارش / بوچھاڑ';
        case 'Snow': return 'برف باری';
        case 'Thunderstorm': return 'گرج چمک';
        case 'Cloudy': return 'ابر آلود';
        default: return conditionText;
      }
    }
    if (lang == 'roman') {
      switch (conditionText) {
        case 'Clear': return 'Saaf Mausam';
        case 'Mainly Clear': return 'Taqreeban Saaf';
        case 'Partly Cloudy': return 'Juzwi Abar';
        case 'Overcast': return 'Abar Aalood';
        case 'Rain / Showers': return 'Barish / Bochar';
        case 'Snow': return 'Barf Bari';
        case 'Thunderstorm': return 'Garaj Chamak';
        case 'Cloudy': return 'Abar Aalood';
        default: return conditionText;
      }
    }
    return conditionText; // English
  }

  String _translateDay(DateTime date) {
    final lang = languageNotifier.value;
    final weekday = date.weekday;
    if (lang == 'ur') {
      switch (weekday) {
        case 7: return 'اتوار';
        case 1: return 'پیر';
        case 2: return 'منگل';
        case 3: return 'بدھ';
        case 4: return 'جمعرات';
        case 5: return 'جمعہ';
        case 6: return 'ہفتہ';
      }
    }
    if (lang == 'roman') {
      switch (weekday) {
        case 7: return 'Itwar';
        case 1: return 'Peer';
        case 2: return 'Mangal';
        case 3: return 'Budh';
        case 4: return 'Jumerat';
        case 5: return 'Juma';
        case 6: return 'Hafta';
      }
    }
    return DateFormat('E').format(date); // Sun, Mon, etc.
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.white54 : Colors.black54;

    return ValueListenableBuilder<String>(
      valueListenable: languageNotifier,
      builder: (context, lang, _) {
        final urduFont = lang == 'ur' ? 'NotoNastaliqUrdu' : null;

        if (_isLoading) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            height: 180,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
              boxShadow: UIConstants.softShadow,
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                width: 1,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(UIConstants.green),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    appTr('Loading weather...', 'موسم لوڈ ہو رہا ہے...', 'Weather load ho raha hai...'),
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 13,
                      fontFamily: urduFont,
                      height: lang == 'ur' ? 1.8 : 1.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (_error != null || _forecasts == null) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
              boxShadow: UIConstants.softShadow,
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Icon(Icons.cloud_off_rounded, color: subtitleColor.withValues(alpha: 0.6), size: 44),
                  const SizedBox(height: 10),
                  Text(
                    appTr('Weather Unavailable', 'موسم کا حال دستیاب نہیں', 'Weather available nahi hai'),
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      fontFamily: urduFont,
                      height: lang == 'ur' ? 1.8 : 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    appTr('Check your connection and try again', 'انٹرنیٹ کنکشن چیک کریں اور دوبارہ کوشش کریں', 'Connection check kar ke dobara try karein'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 12,
                      fontFamily: urduFont,
                      height: lang == 'ur' ? 1.8 : 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _fetchWeather,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(appTr('Retry', 'دوبارہ کوشش', 'Retry')),
                    style: TextButton.styleFrom(
                      foregroundColor: UIConstants.green,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      backgroundColor: UIConstants.green.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final today = _forecasts!.first;
        final hasRainUpcoming = _forecasts!.take(3).any((f) => f.isRaining);
        final todayColor = _getWeatherColor(today);

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
            boxShadow: UIConstants.softShadow,
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row (Optimized to prevent truncation)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        appTr('Weather Forecast', 'موسم کا حال', 'Mausam Ka Haal'),
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          fontFamily: urduFont,
                          height: lang == 'ur' ? 1.8 : 1.2,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (hasRainUpcoming)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.red.withValues(alpha: 0.15), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 13),
                            const SizedBox(width: 4),
                            Text(
                              appTr('Rain Expected', 'بارش کا امکان', 'Rain Expected'),
                              style: const TextStyle(
                                color: Colors.redAccent, 
                                fontSize: 10, 
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 14),

                // Current Weather Section (Redesigned)
                Row(
                  children: [
                    // Glassmorphic condition icon wrapper
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: todayColor.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: todayColor.withValues(alpha: 0.15),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        today.iconData, 
                        size: 30, 
                        color: todayColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${today.maxTemp.round()}°C',
                                style: TextStyle(
                                  color: textColor, 
                                  fontSize: 24, 
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _translateCondition(today.conditionText),
                                  style: TextStyle(
                                    color: textColor, 
                                    fontSize: 14, 
                                    fontWeight: FontWeight.w700,
                                    fontFamily: urduFont,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${appTr('Min', 'کم سے کم', 'Min')} ${today.minTemp.round()}°C',
                                style: TextStyle(
                                  color: subtitleColor, 
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: urduFont,
                                ),
                              ),
                              Text(
                                '•',
                                style: TextStyle(
                                  color: subtitleColor, 
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${appTr('Max', 'زیادہ سے زیادہ', 'Max')} ${today.maxTemp.round()}°C',
                                style: TextStyle(
                                  color: subtitleColor, 
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: urduFont,
                                ),
                              ),
                              if (today.rainProbability > 0) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.water_drop_rounded, size: 12, color: Colors.blue[600]),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${today.rainProbability}%',
                                      style: TextStyle(
                                        color: Colors.blue[600], 
                                        fontSize: 12, 
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 14),
                Divider(color: isDark ? Colors.white12 : Colors.black12, height: 1),
                const SizedBox(height: 12),
                
                // 7-Day Forecast capsulated list (Redesigned)
                SizedBox(
                  height: 112,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _forecasts!.isEmpty ? 0 : _forecasts!.length - 1,
                    itemBuilder: (context, index) {
                      final forecast = _forecasts![index + 1];
                      final forecastColor = _getWeatherColor(forecast);
                      
                      return Container(
                        width: 74,
                        margin: const EdgeInsets.only(right: 8.0),
                        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                        decoration: BoxDecoration(
                          color: isDark 
                              ? Colors.white.withValues(alpha: 0.03) 
                              : Colors.grey.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark 
                                ? Colors.white.withValues(alpha: 0.04) 
                                : Colors.black.withValues(alpha: 0.02),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _translateDay(forecast.date),
                              style: TextStyle(
                                color: subtitleColor, 
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                fontFamily: urduFont,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Icon(
                              forecast.iconData, 
                              color: forecastColor, 
                              size: 20,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${forecast.maxTemp.round()}°',
                              style: TextStyle(
                                color: textColor, 
                                fontSize: 13, 
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (forecast.rainProbability > 15) ...[
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.water_drop_rounded, size: 8, color: Colors.blue[400]),
                                  Text(
                                    '${forecast.rainProbability}%',
                                    style: TextStyle(
                                      color: Colors.blue[400], 
                                      fontSize: 8, 
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
