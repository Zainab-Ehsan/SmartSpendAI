import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/savings_goal_model.dart';
import '../data/savings_goal_repository.dart';

final savingsGoalRepositoryProvider = Provider<SavingsGoalRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);

  return SavingsGoalRepository(
    firestore: firestore,
    auth: auth,
  );
});

final savingsGoalsProvider = StreamProvider<List<SavingsGoalModel>>((ref) {
  final repository = ref.watch(savingsGoalRepositoryProvider);

  return repository.watchSavingsGoals();
});

final savingsGoalsSummaryProvider = Provider<SavingsGoalsSummary>((ref) {
  final goalsAsync = ref.watch(savingsGoalsProvider);

  return goalsAsync.when(
    data: (goals) {
      final completedGoals = goals.where((goal) => goal.isCompleted).length;
      final activeGoals = goals.length - completedGoals;

      final totalProgress = goals.isEmpty
          ? 0.0
          : goals.fold<double>(
                0,
                (sum, goal) => sum + goal.progressRatio,
              ) /
              goals.length;

      return SavingsGoalsSummary(
        totalGoals: goals.length,
        activeGoals: activeGoals,
        completedGoals: completedGoals,
        averageProgress: totalProgress,
        isLoading: false,
        hasError: false,
      );
    },
    loading: () => const SavingsGoalsSummary(
      totalGoals: 0,
      activeGoals: 0,
      completedGoals: 0,
      averageProgress: 0,
      isLoading: true,
      hasError: false,
    ),
    error: (_, __) => const SavingsGoalsSummary(
      totalGoals: 0,
      activeGoals: 0,
      completedGoals: 0,
      averageProgress: 0,
      isLoading: false,
      hasError: true,
    ),
  );
});

class SavingsGoalsSummary {
  final int totalGoals;
  final int activeGoals;
  final int completedGoals;
  final double averageProgress;
  final bool isLoading;
  final bool hasError;

  const SavingsGoalsSummary({
    required this.totalGoals,
    required this.activeGoals,
    required this.completedGoals,
    required this.averageProgress,
    required this.isLoading,
    required this.hasError,
  });
}
