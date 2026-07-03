import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/user_settings_model.dart';
import '../data/user_settings_repository.dart';

final userSettingsRepositoryProvider = Provider<UserSettingsRepository>((ref) {
  final firestore = ref.watch(firebaseFirestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);

  return UserSettingsRepository(
    firestore: firestore,
    auth: auth,
  );
});

final userSettingsProvider = StreamProvider<UserSettingsModel>((ref) {
  final repository = ref.watch(userSettingsRepositoryProvider);

  return repository.watchSettings();
});

final selectedBaseCurrencyProvider = Provider<String>((ref) {
  final settingsAsync = ref.watch(userSettingsProvider);

  return settingsAsync.when(
    data: (settings) => settings.baseCurrency,
    loading: () => 'PKR',
    error: (_, __) => 'PKR',
  );
});