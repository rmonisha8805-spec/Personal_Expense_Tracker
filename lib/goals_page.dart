import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'goal_form_page.dart';
import 'models/goal.dart';
import 'services/goal_service.dart';
import 'services/notification_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';

/// Displays the user's savings goals with Create, Edit, Delete, progress
/// tracking, remaining amounts, and completion status.
class GoalsPage extends StatefulWidget {
  const GoalsPage({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  final GoalService _goalService = GoalService();
  late final Stream<List<Goal>> _goalsStream;
  late final StreamSubscription<List<Goal>> _goalNotificationSubscription;

  @override
  void initState() {
    super.initState();
    _goalsStream = _goalService.goalsStream(widget.uid);
    _goalNotificationSubscription = _goalsStream.listen(
      (goals) => NotificationService.instance.checkGoalAchievements(widget.uid, goals),
    );
  }

  @override
  void dispose() {
    _goalNotificationSubscription.cancel();
    super.dispose();
  }

  void _openAddGoal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GoalFormPage(uid: widget.uid),
      ),
    );
  }

  void _openEditGoal(Goal goal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GoalFormPage(
          uid: widget.uid,
          existingGoal: goal,
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(Goal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete Goal?',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: const Color(0xFF182B59),
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${goal.title}"?',
          style: GoogleFonts.getFont(
            'Manrope',
            color: const Color(0xFF374151),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _goalService.deleteGoal(uid: widget.uid, goalId: goal.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Savings goal deleted.',
          type: AppFeedbackType.success,
        ),
      );
    } on FirebaseException catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not delete goal.',
          type: AppFeedbackType.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Goal>>(
      stream: _goalsStream,
      builder: (context, snapshot) {
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
        final goals = snapshot.data ?? const <Goal>[];
        final hasError = snapshot.hasError;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${goals.length} Savings Goal${goals.length == 1 ? '' : 's'}',
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF182B59),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Track progress toward your financial targets',
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 12,
                            color: const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _openAddGoal,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      'Add Goal',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF182B59),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(
                    'Could not load savings goals. Please check your connection.',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 12,
                      color: Colors.red.shade900,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF182B59),
                      ),
                    )
                  : goals.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(25),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5E7EB),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.flag_outlined,
                                      size: 34,
                                      color: Color(0xFF182B59),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No savings goals yet',
                                    style: GoogleFonts.getFont(
                                      'Manrope',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF182B59),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap Add Goal above to start planning for your next big milestone.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.getFont(
                                      'Manrope',
                                      fontSize: 13,
                                      color: const Color(0xFF374151),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                          itemCount: goals.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final goal = goals[index];
                            return _GoalTile(
                              goal: goal,
                              onEdit: () => _openEditGoal(goal),
                              onDelete: () => _confirmAndDelete(goal),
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

class _GoalTile extends StatelessWidget {
  const _GoalTile({
    required this.goal,
    required this.onEdit,
    required this.onDelete,
  });

  final Goal goal;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final progress = goal.progressRatio;
    final percentText = '${goal.percentageProgress.toStringAsFixed(0)}%';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: goal.isCompleted
                      ? Colors.green.shade50
                      : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  goal.isCompleted ? Icons.check_circle_outline : Icons.flag,
                  color: goal.isCompleted
                      ? Colors.green.shade700
                      : const Color(0xFF182B59),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      goal.isCompleted
                          ? 'Goal Completed! 🎉'
                          : 'Remaining: ${UserProfileService.formatInr(goal.remainingAmount)}',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 12,
                        color: goal.isCompleted
                            ? Colors.green.shade700
                            : const Color(0xFF374151),
                        fontWeight: goal.isCompleted
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit goal',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: const Color(0xFF374151),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Delete goal',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 20),
                color: Colors.red.shade700,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Saved: ${UserProfileService.formatInr(goal.currentAmount)}',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF374151),
                ),
              ),
              Text(
                'Target: ${UserProfileService.formatInr(goal.targetAmount)} ($percentText)',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF182B59),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(
                goal.isCompleted ? Colors.green.shade700 : const Color(0xFF182B59),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
