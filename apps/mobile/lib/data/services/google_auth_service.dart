import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthException implements Exception {
  final String message;
  const GoogleAuthException(this.message);

  @override
  String toString() => message;
}

class GoogleAuthService {
  GoogleAuthService({
    String? serverClientId,
    String? iosClientId,
  })  : _serverClientId = serverClientId ??
            const String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
        _iosClientId = iosClientId ??
            const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static const MethodChannel _platformChannel =
      MethodChannel('nitikara/platform_config');

  final String _serverClientId;
  final String _iosClientId;
  bool _initialized = false;

  Future<bool> _hasIosConfig() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return true;
    }
    try {
      final configured = await _platformChannel.invokeMethod<bool>(
        'hasIosGoogleSignInConfig',
      );
      return configured ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final clientId = !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            _iosClientId.isNotEmpty
        ? _iosClientId
        : null;
    await GoogleSignIn.instance.initialize(
      clientId: clientId,
      serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
    );
    _initialized = true;
  }

  Future<String> signInAndGetIdToken() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final hasConfig = await _hasIosConfig();
        if (!hasConfig) {
          throw const GoogleAuthException(
            'Google Sign-In di iOS belum aktif karena iOS OAuth Client ID (GIDClientID & URL Scheme di Info.plist) belum diisi. Silakan masuk atau daftar pakai Email terlebih dahulu.',
          );
        }
      }

      await _ensureInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const GoogleAuthException(
          'Google Sign-In tidak didukung di platform ini.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleAuthException(
          'Google ID Token kosong. Pastikan GOOGLE_SERVER_CLIENT_ID (Web Client ID) sudah diset.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleAuthException('Login Google dibatalkan.');
      }
      throw GoogleAuthException(
        'Google Sign-In gagal (${e.code.name}): ${e.description ?? 'periksa konfigurasi OAuth Client ID di Google Cloud Console'}.',
      );
    } catch (e) {
      if (e is GoogleAuthException) rethrow;
      throw GoogleAuthException('Gagal memulai Google Sign-In: $e');
    }
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final hasConfig = await _hasIosConfig();
        if (!hasConfig) return;
      }
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore signOut errors if never initialized or offline.
    }
  }
}
