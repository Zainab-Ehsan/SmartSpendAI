import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'budget_model.dart';

class BudgetRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  BudgetRepository({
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

  CollectionReference<Map<String, dynamic>> get _budgetsRef {
    return _firestore.collection('users').doc(_userId).collection('budgets');
  }

  Stream<BudgetModel?> watchBudgetForMonth(DateTime month) {
    final monthKey = BudgetModel.monthKeyFromDate(month);

    return _budgetsRef.doc(monthKey).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;

      return BudgetModel.fromDoc(snapshot);
    });
  }

  Future<void> saveBudget(BudgetModel budget) async {
    try {
      final docRef = _budgetsRef.doc(budget.monthKey);

      final existingDoc = await docRef.get().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Budget check timed out. Please try again.');
        },
      );

      if (existingDoc.exists) {
        await docRef.update(budget.toUpdateMap()).timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            throw TimeoutException('Budget update timed out. Please try again.');
          },
        );
      } else {
        await docRef.set(budget.toCreateMap()).timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            throw TimeoutException('Budget save timed out. Please try again.');
          },
        );
      }
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to save budget. $e');
    }
  }

  Future<void> deleteBudget(String monthKey) async {
    try {
      await _budgetsRef.doc(monthKey).delete().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Budget delete timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to delete budget. $e');
    }
  }

  Future<void> deleteCurrentMonthBudget() async {
    final monthKey = BudgetModel.monthKeyFromDate(DateTime.now());

    await deleteBudget(monthKey);
  }

  Future<int> deleteAllBudgets() async {
    try {
      var deletedCount = 0;

      while (true) {
        final snapshot = await _budgetsRef.limit(450).get().timeout(
          const Duration(seconds: 25),
          onTimeout: () {
            throw TimeoutException(
              'Loading budgets for deletion timed out. Please try again.',
            );
          },
        );

        if (snapshot.docs.isEmpty) {
          break;
        }

        final batch = _firestore.batch();

        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }

        await batch.commit().timeout(
          const Duration(seconds: 25),
          onTimeout: () {
            throw TimeoutException(
              'Deleting budgets timed out. Please try again.',
            );
          },
        );

        deletedCount += snapshot.docs.length;

        if (snapshot.docs.length < 450) {
          break;
        }
      }

      return deletedCount;
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to delete all budgets. $e');
    }
  }

  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Please try again.';
      case 'not-found':
        return 'Budget not found.';
      default:
        return e.message ?? 'Firestore error. Please try again.';
    }
  }
}