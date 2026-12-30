import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/network/api_client.dart';

class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final int dailyStreak;
  final int longestStreak;
  final int xpPoints;

  UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.dailyStreak,
    required this.longestStreak,
    required this.xpPoints,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'].toString(),
        email: json['email'] ?? '',
        fullName: json['fullName'] ?? 'User',
        dailyStreak: (json['dailyStreak'] ?? 0) as int,
        longestStreak: (json['longestStreak'] ?? 0) as int,
        xpPoints: (json['xpPoints'] ?? 0) as int,
      );
}

class AuthState {
  final bool loading;
  final UserProfile? user;
  final String? error;

  const AuthState({this.loading = false, this.user, this.error});

  bool get isAuthenticated => user != null;
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  AuthNotifier(this.ref) : super(const AuthState(loading: true)) {
    restoreSession();
  }

  Future<void> restoreSession() async {
    final storage = ref.read(secureStorageProvider);
    final token = await storage.read(key: 'lifeos_jwt');
    if (token == null || token.isEmpty) {
      state = const AuthState(loading: false);
      return;
    }
    try {
      final res = await ref.read(dioProvider).get('/auth/me');
      ref.read(isDemoModeProvider.notifier).state = false;
      state = AuthState(loading: false, user: UserProfile.fromJson(res.data));
      await ref.read(lifeOsStoreProvider.notifier).refresh();
    } catch (_) {
      await storage.delete(key: 'lifeos_jwt');
      state = const AuthState(loading: false);
    }
  }

  void enterDemoMode() {
    ref.read(lifeOsStoreProvider.notifier).loadDemoData();
    final sampleProfile = LifeOsData.sample().profile;
    state = AuthState(loading: false, user: UserProfile.fromJson(sampleProfile));
  }

  Future<bool> login(String email, String password) async {
    state = const AuthState(loading: true);
    try {
      final res = await ref.read(dioProvider).post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });
      await ref.read(secureStorageProvider).write(key: 'lifeos_jwt', value: res.data['accessToken']);
      ref.read(isDemoModeProvider.notifier).state = false;
      state = AuthState(loading: false, user: UserProfile.fromJson(res.data['user']));
      await ref.read(lifeOsStoreProvider.notifier).refresh();
      return true;
    } on DioException catch (e) {
      state = AuthState(loading: false, error: _extractError(e));
      return false;
    }
  }

  Future<bool> register(String email, String password, String fullName) async {
    state = const AuthState(loading: true);
    try {
      final res = await ref.read(dioProvider).post('/auth/register', data: {
        'email': email.trim(),
        'password': password,
        'fullName': fullName.trim(),
      });
      await ref.read(secureStorageProvider).write(key: 'lifeos_jwt', value: res.data['accessToken']);
      ref.read(isDemoModeProvider.notifier).state = false;
      state = AuthState(loading: false, user: UserProfile.fromJson(res.data['user']));
      await ref.read(lifeOsStoreProvider.notifier).refresh();
      return true;
    } on DioException catch (e) {
      state = AuthState(loading: false, error: _extractError(e));
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    state = const AuthState(loading: true);
    try {
      final account = await GoogleSignIn(scopes: ['email', 'profile']).signIn();
      if (account == null) {
        state = const AuthState(loading: false);
        return false;
      }
      final auth = await account.authentication;
      if (auth.idToken == null) {
        state = const AuthState(loading: false, error: 'Google Sign-In did not return an ID token');
        return false;
      }
      final res = await ref.read(dioProvider).post('/auth/oauth/google', data: {
        'idToken': auth.idToken,
      });
      await ref.read(secureStorageProvider).write(key: 'lifeos_jwt', value: res.data['accessToken']);
      ref.read(isDemoModeProvider.notifier).state = false;
      state = AuthState(loading: false, user: UserProfile.fromJson(res.data['user']));
      await ref.read(lifeOsStoreProvider.notifier).refresh();
      return true;
    } catch (e) {
      state = AuthState(loading: false, error: 'Google Sign-In failed: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await ref.read(secureStorageProvider).delete(key: 'lifeos_jwt');
    ref.read(isDemoModeProvider.notifier).state = false;
    state = const AuthState(loading: false);
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final fieldErrors = data['fieldErrors'];
      if (fieldErrors is Map && fieldErrors.isNotEmpty) {
        return fieldErrors.entries.map((kv) => '${kv.key}: ${kv.value}').join('\n');
      }
      if (data['message'] != null) {
        return data['message'].toString();
      }
    }
    return e.message ?? 'Network error. Check your backend connection.';
  }
}
