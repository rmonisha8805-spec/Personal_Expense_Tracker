import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'services/notification_service.dart';

/// Controls the two supported MoneyNest notification preferences.
class NotificationPreferencesPage extends StatefulWidget {
  const NotificationPreferencesPage({super.key});

  @override
  State<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesPageState();
}

class _NotificationPreferencesPageState
    extends State<NotificationPreferencesPage> {
  final NotificationService _service = NotificationService.instance;
  bool _goalNotifications = true;
  bool _expenseNotifications = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final goal = await _service.getGoalNotificationsEnabled();
    final expense = await _service.getExpenseNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _goalNotifications = goal;
      _expenseNotifications = expense;
      _loading = false;
    });
  }

  Future<void> _setGoal(bool value) async {
    setState(() => _goalNotifications = value);
    await _service.setGoalNotificationsEnabled(value);
  }

  Future<void> _setExpense(bool value) async {
    setState(() => _expenseNotifications = value);
    await _service.setExpenseNotificationsEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text('Notification Preferences', style: GoogleFonts.getFont(
          'Manrope', fontWeight: FontWeight.w700, color: Colors.white,
        )),
        backgroundColor: const Color(0xFF182B59),
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF182B59)))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text('Savings Goal Notifications', style: GoogleFonts.getFont('Manrope', fontWeight: FontWeight.w600, color: const Color(0xFF182B59))),
                        subtitle: Text('Get notified when a savings goal is achieved.', style: GoogleFonts.getFont('Manrope', color: const Color(0xFF374151))),
                        value: _goalNotifications,
                        activeThumbColor: const Color(0xFF182B59),
                        onChanged: _setGoal,
                      ),
                      const Divider(height: 1, color: Color(0xFFE5E7EB)),
                      SwitchListTile(
                        title: Text('Expense Notifications', style: GoogleFonts.getFont('Manrope', fontWeight: FontWeight.w600, color: const Color(0xFF182B59))),
                        subtitle: Text('Get notified after an expense is saved.', style: GoogleFonts.getFont('Manrope', color: const Color(0xFF374151))),
                        value: _expenseNotifications,
                        activeThumbColor: const Color(0xFF182B59),
                        onChanged: _setExpense,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
