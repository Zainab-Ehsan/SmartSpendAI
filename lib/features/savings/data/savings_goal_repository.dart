import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'savings_goal_model.dart';

class SavingsGoalRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  SavingsGoalRepository({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  })  : _firestore = firestore,
        _auth = auth;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _goalsRef {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('savingsGoals');
  }

  Stream<List<SavingsGoalModel>> watchSavingsGoals() {
    return _goalsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(SavingsGoalModel.fromDoc).toList();
    });
  }

  Future<void> addGoal(SavingsGoalModel goal) async {
    _validateGoal(goal);

    try {
      await _goalsRef.add(goal.toCreateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Saving goal timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to save goal. $e');
    }
  }

  Future<void> updateGoal(SavingsGoalModel goal) async {
    if (goal.id.trim().isEmpty) {
      throw Exception('Invalid goal ID.');
    }

    _validateGoal(goal);

    try {
      await _goalsRef.doc(goal.id).update(goal.toUpdateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Goal update timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to update goal. $e');
    }
  }

  Future<void> deleteGoal(String goalId) async {
    if (goalId.trim().isEmpty) {
      throw Exception('Invalid goal ID.');
    }

    try {
      await _goalsRef.doc(goalId).delete().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Goal delete timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to delete goal. $e');
    }
  }

  Future<void> addContribution({
    required String goalId,
    required double amount,
  }) async {
    if (goalId.trim().isEmpty) {
      throw Exception('Invalid goal ID.');
    }

    if (amount <= 0) {
      throw Exception('Contribution amount must be greater than zero.');
    }

    final docRef = _goalsRef.doc(goalId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);

        if (!snapshot.exists) {
          throw Exception('Goal not found.');
        }

        final data = snapshot.data() ?? {};

        final currentSaved = _toDouble(data['savedAmount']);
        final targetAmount = _toDouble(data['targetAmount']);

        final newSavedAmount = targetAmount <= 0
            ? currentSaved + amount
            : (currentSaved + amount).clamp(0, targetAmount).toDouble();

        transaction.update(docRef, {
          'savedAmount': newSavedAmount,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException(
            'Adding contribution timed out. Please try again.',
          );
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to add contribution. $e');
    }
  }

  void _validateGoal(SavingsGoalModel goal) {
    if (goal.title.trim().isEmpty) {
      throw Exception('Please enter a goal title.');
    }

    if (goal.title.trim().length < 2) {
      throw Exception('Goal title must be at least 2 characters.');
    }

    if (goal.targetAmount <= 0) {
      throw Exception('Target amount must be greater than zero.');
    }

    if (goal.savedAmount < 0) {
      throw Exception('Saved amount cannot be negative.');
    }

    if (goal.savedAmount > goal.targetAmount) {
      throw Exception('Saved amount cannot be greater than target amount.');
    }

    if (goal.currency.trim().isEmpty) {
      throw Exception('Please select a currency.');
    }
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value.toDouble();

    if (value is double) return value;

    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0;
  }

  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Please try again.';
      case 'not-found':
        return 'Goal not found or already deleted.';
      default:
        return e.message ?? 'Firestore error. Please try again.';
    }
  }
}