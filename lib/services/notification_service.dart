import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal.dart';
import 'user_profile_service.dart';

/// Owns the two user-controlled local notifications supported by MoneyNest.
class NotificationService {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notificationsPlugin.initialize(settings);
    final android = _notificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    final prefs = await SharedPreferences.getInstance();
    for (final obsoleteKey in [
      'budget_alerts_enabled',
      'daily_reminder_enabled',
      'reminder_hour',
      'reminder_minute',
      'monthly_budget',
      'budget_alert_month_key',
      'notified_goal_ids',
    ]) {
      await prefs.remove(obsoleteKey);
    }
    _isInitialized = true;
  }

  Future<bool> getGoalNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('goal_notifications_enabled') ?? true;
  }

  Future<void> setGoalNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('goal_notifications_enabled', enabled);
  }

  Future<bool> getExpenseNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('expense_notifications_enabled') ?? true;
  }

  Future<void> setExpenseNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('expense_notifications_enabled', enabled);
  }

  Future<void> _show({required int id, required String title, required String body}) async {
    if (!_isInitialized) await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'moneynest_updates',
        'MoneyNest updates',
        channelDescription: 'Savings goal achievements and saved expenses',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _notificationsPlugin.show(id, title, body, details);
  }

  /// Tracks completion transitions so a goal can notify again after becoming
  /// incomplete and later being genuinely achieved again.
  Future<void> checkGoalAchievements(String uid, List<Goal> goals) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'completed_goal_ids_$uid';
    final completedIds = (prefs.getStringList(key) ?? <String>[]).toSet();
    final presentIds = goals.map((goal) => goal.id).toSet();
    completedIds.removeWhere((id) => presentIds.contains(id) && !goals.firstWhere((goal) => goal.id == id).isCompleted);

    final newAchievements = goals
        .where((goal) => goal.isCompleted && !completedIds.contains(goal.id))
        .toList();
    for (final goal in goals) {
      if (!goal.isCompleted) completedIds.remove(goal.id);
    }
    completedIds.addAll(newAchievements.map((goal) => goal.id));
    // Persist before display so process restarts cannot show the same achievement twice.
    await prefs.setStringList(key, completedIds.toList());
    if (await getGoalNotificationsEnabled()) {
      for (final goal in newAchievements) {
        await _show(
          id: goal.id.hashCode & 0x7fffffff,
          title: 'Savings goal achieved',
          body: 'You reached “${goal.title}” (${UserProfileService.formatInr(goal.targetAmount)}).',
        );
      }
    }
  }

  Future<void> notifyExpenseAdded({
    required double amount,
    required String category,
  }) async {
    if (!await getExpenseNotificationsEnabled()) return;
    final id = DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
    await _show(
      id: id,
      title: 'Expense added',
      body: '${UserProfileService.formatInr(amount)} • $category',
    );
  }
}
