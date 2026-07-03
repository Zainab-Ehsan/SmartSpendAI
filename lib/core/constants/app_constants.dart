import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/expenses/data/expense_model.dart';

class ExpenseRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ExpenseRepository({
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

  CollectionReference<Map<String, dynamic>> get _expensesRef {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('expenses');
  }

  Future<void> addExpense(ExpenseModel expense) async {
    try {
      await _expensesRef.add(expense.toCreateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Saving record timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to save record. $e');
    }
  }

  Future<void> updateExpense(ExpenseModel expense) async {
    try {
      if (expense.id.trim().isEmpty) {
        throw Exception('Invalid record id.');
      }

      await _expensesRef.doc(expense.id).update(expense.toUpdateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Update request timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to update record. $e');
    }
  }

  Future<void> deleteExpense(String expenseId) async {
    try {
      await _expensesRef.doc(expenseId).delete().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Delete request timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to delete record. $e');
    }
  }

  Stream<List<ExpenseModel>> watchRecentExpenses({
    int limit = 50,
  }) {
    return _expensesRef
        .orderBy('date', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(ExpenseModel.fromDoc).toList();
    });
  }

  Stream<List<ExpenseModel>> watchExpensesForMonth(DateTime month) {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 1);

    return _expensesRef
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(start),
        )
        .where(
          'date',
          isLessThan: Timestamp.fromDate(end),
        )
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map(ExpenseModel.fromDoc).toList();
    });
  }

  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Please try again.';
      case 'not-found':
        return 'Record not found or already deleted.';
      default:
        return e.message ?? 'Firestore error. Please try again.';
    }
  }
}