import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_settings_model.dart';

class UserSettingsRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  UserSettingsRepository({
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

  DocumentReference<Map<String, dynamic>> get _settingsDoc {
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('settings')
        .doc('app');
  }

  Stream<UserSettingsModel> watchSettings() {
    return _settingsDoc.snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return UserSettingsModel.defaultSettings();
      }

      return UserSettingsModel.fromDoc(snapshot);
    });
  }

  Future<void> updateBaseCurrency(String currency) async {
    final cleanCurrency = currency.trim().toUpperCase();

    if (!UserSettingsModel.supportedBaseCurrencies.contains(cleanCurrency)) {
      throw Exception('Unsupported currency selected.');
    }

    try {
      await _settingsDoc.set(
        {
          'baseCurrency': cleanCurrency,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw TimeoutException(
            'Currency update timed out. Please try again.',
          );
        },
      );
    } on FirebaseException catch (e) {
      throw Exception(_handleFirestoreError(e));
    } on TimeoutException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Failed to update base currency. $e');
    }
  }

  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Please check Firestore rules.';
      case 'unavailable':
        return 'Firestore is unavailable. Please try again.';
      default:
        return e.message ?? 'Firestore error. Please try again.';
    }
  }
}