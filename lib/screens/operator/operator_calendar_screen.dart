import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../db/database.dart';
import '../../db/database_instance.dart';
import '../../utils/language_manager.dart';
import '../../utils/auth_session.dart';
import '../../utils/phone_normalize.dart';

class OperatorCalendarScreen extends StatefulWidget {
  const OperatorCalendarScreen({super.key});

  @override
  State<OperatorCalendarScreen> createState() => _OperatorCalendarScreenState();
}

class _OperatorCalendarScreenState extends State<OperatorCalendarScreen> {
  late final ValueNotifier<List<Job>> _selectedEvents;
  final CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  String _operatorPhone = '';
  Map<int, Farmer> _farmersMap = {};
  Map<DateTime, List<Job>> _jobsByDate = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _selectedEvents = ValueNotifier(_getEventsForDay(_selectedDay!));
    _loadData();
  }

  @override
  void dispose() {
    _selectedEvents.dispose();
    super.dispose();
  }

  String _t(String en, String ur, String roman) {
    final l = languageNotifier.value;
    if (l == 'ur') return ur;
    if (l == 'roman') return roman;
    return en;
  }

  bool get _isUrdu => languageNotifier.value == 'ur';

  Future<void> _loadData() async {
    final rawPhone = await AuthSession.operatorPhoneKey();
    _operatorPhone = normalizePhone(rawPhone);

    final jobs = await appDatabase.getAllJobs(_operatorPhone);
    final farmers = await appDatabase.getAllFarmers(_operatorPhone);

    final Map<int, Farmer> fMap = {for (var f in farmers) f.id: f};
    
    final Map<DateTime, List<Job>> grouped = {};
    for (var job in jobs) {
      // Use jobStartDate if available, otherwise jobDate
      final date = job.jobStartDate ?? job.jobDate;
      // Normalize to midnight to group by day
      final normalizedDate = DateTime(date.year, date.month, date.day);
      if (grouped[normalizedDate] == null) {
        grouped[normalizedDate] = [];
      }
      grouped[normalizedDate]!.add(job);
    }

    if (mounted) {
      setState(() {
        _farmersMap = fMap;
        _jobsByDate = grouped;
        _isLoading = false;
      });
      _selectedEvents.value = _getEventsForDay(_selectedDay!);
    }
  }

  List<Job> _getEventsForDay(DateTime day) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return _jobsByDate[normalizedDay] ?? [];
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
      _selectedEvents.value = _getEventsForDay(selectedDay);
    }
  }

  String _getCropName(String cropType) {
    if (_isUrdu) {
      switch (cropType) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
      }
    } else if (languageNotifier.value == 'roman') {
      switch (cropType) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
      }
    }
    return cropType;
  }

  String _getStatusText(String status) {
    if (status == 'completed') return _t('Completed', 'مکمل', 'Mukammal');
    if (status == 'in_progress') return _t('In Progress', 'جاری', 'Jari');
    return _t('Pending', 'باقی', 'Baqi');
  }

  Color _getStatusColor(String status) {
    if (status == 'completed') return Colors.green;
    if (status == 'in_progress') return Colors.orange;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          title: Text(
            _t('Schedule Calendar', 'شیڈول کیلنڈر', 'Schedule Calendar'),
            style: TextStyle(fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TableCalendar<Job>(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                      calendarFormat: _calendarFormat,
                      eventLoader: _getEventsForDay,
                      startingDayOfWeek: StartingDayOfWeek.monday,
                      calendarStyle: CalendarStyle(
                        outsideDaysVisible: false,
                        markerDecoration: const BoxDecoration(
                          color: Color(0xFF2E7D32),
                          shape: BoxShape.circle,
                        ),
                        selectedDecoration: const BoxDecoration(
                          color: Color(0xFF2E7D32),
                          shape: BoxShape.circle,
                        ),
                        todayDecoration: BoxDecoration(
                          color: const Color(0xFF2E7D32).withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        defaultTextStyle: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        weekendTextStyle: TextStyle(color: isDark ? Colors.red[300] : Colors.red[700]),
                      ),
                      headerStyle: HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                        titleTextStyle: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        leftChevronIcon: Icon(Icons.chevron_left, color: isDark ? Colors.white : Colors.black87),
                        rightChevronIcon: Icon(Icons.chevron_right, color: isDark ? Colors.white : Colors.black87),
                      ),
                      onDaySelected: _onDaySelected,
                      onPageChanged: (focusedDay) {
                        _focusedDay = focusedDay;
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ValueListenableBuilder<List<Job>>(
                      valueListenable: _selectedEvents,
                      builder: (context, value, _) {
                        if (value.isEmpty) {
                          return Center(
                            child: Text(
                              _t('No jobs scheduled on this day.', 'اس دن کوئی کام نہیں ہے۔', 'Is din koi kaam nahi hai.'),
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: value.length,
                          itemBuilder: (context, index) {
                            final job = value[index];
                            final farmer = _farmersMap[job.farmerId];
                            final farmerName = farmer?.name ?? 'Unknown';

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                                  child: const Icon(Icons.work_rounded, color: Color(0xFF2E7D32)),
                                ),
                                title: Text(
                                  farmerName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${_getCropName(job.cropType)} (${job.acres} acres)',
                                            style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700]),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.circle, size: 10, color: _getStatusColor(job.status)),
                                          const SizedBox(width: 6),
                                          Text(
                                            _getStatusText(job.status),
                                            style: TextStyle(
                                              color: _getStatusColor(job.status),
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                                onTap: () {
                                  // Navigate to jobs tab via a simple message or return to dashboard.
                                  // Since this is a specialized view, we don't need full navigation here.
                                },
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
