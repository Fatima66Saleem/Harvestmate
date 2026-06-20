import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database.dart';
import '../../db/database_instance.dart';

class ServiceRemindersTab extends StatefulWidget {
  final String userPhone;
  final bool isDark;

  const ServiceRemindersTab({
    super.key,
    required this.userPhone,
    required this.isDark,
  });

  @override
  State<ServiceRemindersTab> createState() => _ServiceRemindersTabState();
}

class _ServiceRemindersTabState extends State<ServiceRemindersTab> {
  final _hoursController = TextEditingController();

  Future<void> _updateEngineHours() async {
    final hoursText = _hoursController.text.trim();
    if (hoursText.isEmpty) return;
    
    final hours = double.tryParse(hoursText);
    if (hours == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid hours')),
      );
      return;
    }

    await appDatabase.updateEngineHours(widget.userPhone, hours);
    _hoursController.clear();
    
    // Check reminders to trigger notifications
    _checkAndTriggerNotifications(hours);
  }

  Future<void> _checkAndTriggerNotifications(double currentHours) async {
    final reminders = await appDatabase.getServiceReminders(widget.userPhone);
    for (var r in reminders) {
      if (!r.isEnabled) continue;
      final diff = currentHours - r.lastServicedHours;
      if (diff >= r.intervalHours) {
        // Here we could trigger flutter_local_notifications
        // For now, let's just show a snackbar or local UI alert if it's open
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Reminder: ${r.serviceName} is due!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _showAddReminderDialog() {
    final nameController = TextEditingController();
    final intervalController = TextEditingController();
    final lastServicedController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Service Reminder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Service Name (e.g. Oil Change)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: intervalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Interval (Hours)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: lastServicedController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Last Serviced (Hours)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final interval = double.tryParse(intervalController.text.trim()) ?? 0;
              final last = double.tryParse(lastServicedController.text.trim()) ?? 0;
              
              if (name.isNotEmpty && interval > 0) {
                await appDatabase.insertServiceReminder(ServiceRemindersCompanion(
                  userPhone: Value(widget.userPhone),
                  serviceName: Value(name),
                  intervalHours: Value(interval),
                  lastServicedHours: Value(last),
                ));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _markAsDone(ServiceReminder reminder, double currentHours) async {
    await appDatabase.updateServiceReminder(ServiceRemindersCompanion(
      id: Value(reminder.id),
      userPhone: Value(reminder.userPhone),
      serviceName: Value(reminder.serviceName),
      intervalHours: Value(reminder.intervalHours),
      lastServicedHours: Value(currentHours), // Update to current hours
      isEnabled: Value(reminder.isEnabled),
    ));
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${reminder.serviceName} marked as done!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EngineHour?>(
      stream: appDatabase.watchEngineHours(widget.userPhone),
      builder: (context, engineHourSnapshot) {
        final currentHours = engineHourSnapshot.data?.currentHours ?? 0.0;

        return Column(
          children: [
            // Engine Hours Header
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: widget.isDark ? Colors.grey[900] : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'Current Engine Hours',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${currentHours.toStringAsFixed(1)} hrs',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[800],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _hoursController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: 'Update Hours',
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _updateEngineHours,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange[800],
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Update'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Reminders List
            Expanded(
              child: StreamBuilder<List<ServiceReminder>>(
                stream: appDatabase.watchServiceReminders(widget.userPhone),
                builder: (context, snapshot) {
                  final reminders = snapshot.data ?? [];
                  
                  if (reminders.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.build_circle_outlined, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No service reminders yet.',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _showAddReminderDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Reminder'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange[800],
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: reminders.length,
                    itemBuilder: (context, index) {
                      final r = reminders[index];
                      final diff = currentHours - r.lastServicedHours;
                      final progress = (diff / r.intervalHours).clamp(0.0, 1.0);
                      final remaining = r.intervalHours - diff;
                      final isDue = remaining <= 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    r.serviceName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  if (isDue)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.red[100],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'DUE NOW',
                                        style: TextStyle(color: Colors.red[800], fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    )
                                  else
                                    Text(
                                      '${remaining.toStringAsFixed(1)} hrs left',
                                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(
                                value: progress,
                                backgroundColor: Colors.grey[300],
                                color: isDue ? Colors.red : Colors.green,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Interval: ${r.intervalHours} hrs',
                                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => _markAsDone(r, currentHours),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green[600],
                                      foregroundColor: Colors.white,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text('Mark Done'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
