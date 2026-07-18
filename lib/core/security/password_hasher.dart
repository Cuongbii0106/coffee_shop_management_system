import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Hashes and verifies passwords using SHA-256 with a random per-user salt.
///
/// NEVER log passwords, hashes, or salts.
class PasswordHasher {
  PasswordHasher._();

  static const int _saltLength = 32;

  /// Generate a cryptographically random salt string.
  static String generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Hash [password] with the given [salt].
  ///
  /// Returns a SHA-256 hex string.
  static String hashPassword(String password, String salt) {
    final combined = '$salt:$password';
    final bytes = utf8.encode(combined);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify [password] against [hash] and [salt].
  static bool verifyPassword(String password, String salt, String hash) {
    final computed = hashPassword(password, salt);
    // Constant-time comparison not needed for local app,
    // but we use identical strings anyway.
    return computed == hash;
  }
}
