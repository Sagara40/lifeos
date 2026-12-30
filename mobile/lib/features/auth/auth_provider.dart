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

final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final notifier = AuthNotifier(ref);
  ref.listen<int>(sessionExpiredSignalProvider, (_, __) {
    notifier.forceLocalLogout();
  });
  return notifier;
});

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  AuthNotifier(this.ref) : super(const AuthState(loading: true)) {
    restoreSession();
  }

  Future<void> restoreSession() async {
    final storage = ref.read(secureStorageProvider);
    final token = await storage.read(key: kAccessTokenKey);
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
      await storage.delete(key: kAccessTokenKey);
      await storage.delete(key: kRefreshTokenKey);
      state = const AuthState(loading: false);
    }
  }

  void enterDemoMode() {
    ref.read(lifeOsStoreProvider.notifier).loadDemoData();
    final sampleProfile = LifeOsData.sample().profile;
    state = AuthState(loading: false, user: UserProfile.fromJson(sampleProfile));
  }

  Future<void> _persistAuth(Map<String, dynamic> data) async {
    final storage = ref.read(secureStorageProvider);
    await storage.write(key: kAccessTokenKey, value: data['accessToken']);
    if (data['refreshToken'] != null) {
      await storage.write(key: kRefreshTokenKey, value: data['refreshToken']);
    }
    ref.read(isDemoModeProvider.notifier).state = false;
    state = AuthState(loading: false, user: UserProfile.fromJson(data['user']));
    await ref.read(lifeOsStoreProvider.notifier).refresh();
  }

  Future<bool> login(String email, String password) async {
    state = const AuthState(loading: true);
    try {
      final res = await ref.read(dioProvider).post('/auth/login', data: {
        'email': email.trim(),
        'password': password,
      });
      await _persistAuth(Map<String, dynamic>.from(res.data));
      return true;
    } on DioException catch (e) {
      state = AuthState(loading: false, error: extractApiError(e));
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
      await _persistAuth(Map<String, dynamic>.from(res.data));
      return true;
    } on DioException catch (e) {
      state = AuthState(loading: false, error: extractApiError(e));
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
      await _persistAuth(Map<String, dynamic>.from(res.data));
      return true;
    } catch (e) {
      state = AuthState(loading: false, error: 'Google Sign-In failed: $e');
      return false;
    }
  }

  Future<void> logout() async {
    final storage = ref.read(secureStorageProvider);
    final isDemo = ref.read(isDemoModeProvider);
    if (!isDemo) {
      try {
        final refreshToken = await storage.read(key: kRefreshTokenKey);
        await ref.read(dioProvider).post('/auth/logout', data: {
          if (refreshToken != null) 'refreshToken': refreshToken,
        });
      } catch (_) {}
    }
    await storage.delete(key: kAccessTokenKey);
    await storage.delete(key: kRefreshTokenKey);
    ref.read(isDemoModeProvider.notifier).state = false;
    state = const AuthState(loading: false);
  }

  void forceLocalLogout() {
    ref.read(isDemoModeProvider.notifier).state = false;
    state = const AuthState(loading: false, error: 'Session expired. Please sign in again.');
  }
}
