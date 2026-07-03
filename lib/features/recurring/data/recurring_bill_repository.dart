import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../expenses/data/expense_model.dart';
import 'recurring_bill_model.dart';

class RecurringBillRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  RecurringBillRepository({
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

  CollectionReference<Map<String, dynamic>> get _billsRef {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('recurringBills');
  }

  CollectionReference<Map<String, dynamic>> get _expensesRef {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('expenses');
  }

  Stream<List<RecurringBillModel>> watchRecurringBills() {
    return _billsRef.orderBy('dueDay').snapshots().map((snapshot) {
      return snapshot.docs.map(RecurringBillModel.fromDoc).toList();
    });
  }

  Future<void> addBill(RecurringBillModel bill) async {
    _validateBill(bill);

    try {
      await _billsRef.add(bill.toCreateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Saving bill timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to save bill. $e');
    }
  }

  Future<void> updateBill(RecurringBillModel bill) async {
    if (bill.id.trim().isEmpty) {
      throw Exception('Invalid bill ID.');
    }

    _validateBill(bill);

    try {
      await _billsRef.doc(bill.id).update(bill.toUpdateMap()).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Updating bill timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to update bill. $e');
    }
  }

  Future<void> deleteBill(String billId) async {
    if (billId.trim().isEmpty) {
      throw Exception('Invalid bill ID.');
    }

    try {
      await _billsRef.doc(billId).delete().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Deleting bill timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to delete bill. $e');
    }
  }

  Future<void> toggleBillStatus({
    required String billId,
    required bool isActive,
  }) async {
    if (billId.trim().isEmpty) {
      throw Exception('Invalid bill ID.');
    }

    try {
      await _billsRef.doc(billId).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Updating status timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to update bill status. $e');
    }
  }

  Future<void> markBillPaidForCurrentMonth({
    required String billId,
    required ExpenseModel expense,
  }) async {
    if (billId.trim().isEmpty) {
      throw Exception('Invalid bill ID.');
    }

    final monthKey = RecurringBillModel.currentMonthKey();
    final billRef = _billsRef.doc(billId);
    final expenseRef = _expensesRef.doc();

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(billRef);

        if (!snapshot.exists) {
          throw Exception('Bill not found or already deleted.');
        }

        final data = snapshot.data() ?? {};
        final isActive = data['isActive'] ?? true;
        final lastPaidMonth = data['lastPaidMonth'];

        if (isActive != true) {
          throw Exception('Inactive bills cannot be marked as paid.');
        }

        if (lastPaidMonth == monthKey) {
          throw Exception('This bill is already paid for this month.');
        }

        final expenseMap = expense.toCreateMap();

        expenseMap.addAll({
          'source': 'recurring_bill',
          'recurringBillId': billId,
          'recurringBillMonth': monthKey,
        });

        transaction.update(billRef, {
          'lastPaidMonth': monthKey,
          'lastPaidExpenseId': expenseRef.id,
          'lastPaidAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(expenseRef, expenseMap);
      }).timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          throw TimeoutException(
            'Marking bill as paid timed out. Please try again.',
          );
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');

      if (message.contains('already paid') ||
          message.contains('Inactive bills') ||
          message.contains('Bill not found')) {
        throw Exception(message);
      }

      throw Exception('Failed to mark bill as paid. $message');
    }
  }

  Future<void> undoPaidForCurrentMonth({
    required String billId,
  }) async {
    if (billId.trim().isEmpty) {
      throw Exception('Invalid bill ID.');
    }

    final monthKey = RecurringBillModel.currentMonthKey();
    final billRef = _billsRef.doc(billId);

    try {
      final billSnapshot = await billRef.get().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException('Loading bill timed out. Please try again.');
        },
      );

      if (!billSnapshot.exists) {
        throw Exception('Bill not found or already deleted.');
      }

      final billData = billSnapshot.data() ?? {};
      final title = (billData['title'] ?? '').toString();
      final category = (billData['category'] ?? '').toString();
      final lastPaidExpenseId = billData['lastPaidExpenseId'];

      final expenseRefsToDelete = <DocumentReference<Map<String, dynamic>>>[];

      if (lastPaidExpenseId is String && lastPaidExpenseId.trim().isNotEmpty) {
        expenseRefsToDelete.add(_expensesRef.doc(lastPaidExpenseId));
      } else {
        final monthStart = _monthStartDate(DateTime.now());
        final nextMonthStart = DateTime(monthStart.year, monthStart.month + 1);

        final oldExpenseSnapshot = await _expensesRef
            .where(
              'date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart),
            )
            .where(
              'date',
              isLessThan: Timestamp.fromDate(nextMonthStart),
            )
            .get()
            .timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            throw TimeoutException(
              'Searching linked expense timed out. Please try again.',
            );
          },
        );

        for (final doc in oldExpenseSnapshot.docs) {
          final data = doc.data();

          final expenseTitle = (data['title'] ?? '').toString();
          final expenseCategory = (data['category'] ?? '').toString();
          final expenseType = (data['type'] ?? '').toString();
          final source = (data['source'] ?? '').toString();
          final recurringBillId = (data['recurringBillId'] ?? '').toString();
          final recurringBillMonth =
              (data['recurringBillMonth'] ?? '').toString();
          final note = (data['note'] ?? '').toString();

          final isNewLinkedExpense = source == 'recurring_bill' &&
              recurringBillId == billId &&
              recurringBillMonth == monthKey;

          final isOldLinkedExpense = expenseTitle == title &&
              expenseCategory == category &&
              expenseType == 'expense' &&
              note.contains('Paid from recurring bill');

          if (isNewLinkedExpense || isOldLinkedExpense) {
            expenseRefsToDelete.add(doc.reference);
          }
        }
      }

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(billRef);

        if (!snapshot.exists) {
          throw Exception('Bill not found or already deleted.');
        }

        final data = snapshot.data() ?? {};
        final lastPaidMonth = data['lastPaidMonth'];

        if (lastPaidMonth != monthKey) {
          throw Exception('This bill is not marked as paid for this month.');
        }

        transaction.update(billRef, {
          'lastPaidMonth': FieldValue.delete(),
          'lastPaidExpenseId': FieldValue.delete(),
          'lastPaidAt': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        for (final expenseRef in expenseRefsToDelete) {
          transaction.delete(expenseRef);
        }
      }).timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          throw TimeoutException('Undo payment timed out. Please try again.');
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');

      if (message.contains('not marked as paid') ||
          message.contains('Bill not found')) {
        throw Exception(message);
      }

      throw Exception('Failed to undo payment. $message');
    }
  }

  DateTime _monthStartDate(DateTime date) {
    return DateTime(date.year, date.month);
  }

  void _validateBill(RecurringBillModel bill) {
    if (bill.title.trim().isEmpty) {
      throw Exception('Please enter a bill title.');
    }

    if (bill.amount <= 0) {
      throw Exception('Amount must be greater than zero.');
    }

    if (bill.currency.trim().isEmpty) {
      throw Exception('Please select a currency.');
    }

    if (bill.category.trim().isEmpty) {
      throw Exception('Please select a category.');
    }

    if (bill.dueDay < 1 || bill.dueDay > 28) {
      throw Exception('Due day must be between 1 and 28.');
    }
  }

  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Please try again.';
      case 'not-found':
        return 'Bill not found or already deleted.';
      default:
        return e.message ?? 'Firestore error. Please try again.';
    }
  }
}