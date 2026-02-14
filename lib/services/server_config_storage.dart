import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  final String name;
  final String address;
  final String username;
  final String password;

  const ServerConfig({
    required this.name,
    required this.address,
    required this.username,
    required this.password,
  });
}

class ServerConfigStorage {
  static const _keyName = 'server_name';
  static const _keyAddress = 'server_address';
  static const _keyUsername = 'server_username';
  static const _keyPassword = 'server_password';
  static const _keyUsernameFallback = 'server_username_fallback';
  static const _keyPasswordFallback = 'server_password_fallback';

  final FlutterSecureStorage _secureStorage;

  ServerConfigStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  Future<ServerConfig?> readConfig() async {
    String? name;
    String? address;
    String? username;
    String? password;
    try {
      final prefs = await SharedPreferences.getInstance();
      name = prefs.getString(_keyName);
      address = prefs.getString(_keyAddress);
      username = prefs.getString(_keyUsernameFallback);
      password = prefs.getString(_keyPasswordFallback);
    } on MissingPluginException {
      name = null;
      address = null;
      username = null;
      password = null;
    } catch (_) {
      name = null;
      address = null;
      username = null;
      password = null;
    }

    try {
      final secureUsername = await _secureStorage.read(key: _keyUsername);
      final securePassword = await _secureStorage.read(key: _keyPassword);
      if (secureUsername != null) {
        username = secureUsername;
      }
      if (securePassword != null) {
        password = securePassword;
      }
    } on MissingPluginException {
      username = username;
      password = password;
    } catch (_) {
      username = username;
      password = password;
    }

    if (name == null &&
        address == null &&
        username == null &&
        password == null) {
      return null;
    }

    return ServerConfig(
      name: name ?? '',
      address: address ?? '',
      username: username ?? '',
      password: password ?? '',
    );
  }

  Future<void> saveConfig(ServerConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyName, config.name);
      await prefs.setString(_keyAddress, config.address);
      await prefs.setString(_keyUsernameFallback, config.username);
    } on MissingPluginException {
      // ignore and continue to secure storage
    } catch (_) {
      // ignore and continue to secure storage
    }

    try {
      await _secureStorage.write(key: _keyUsername, value: config.username);
      await _secureStorage.write(key: _keyPassword, value: config.password);
    } on MissingPluginException {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyPasswordFallback, config.password);
      } catch (_) {}
      return;
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyPasswordFallback, config.password);
      } catch (_) {}
      return;
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyName);
      await prefs.remove(_keyAddress);
      await prefs.remove(_keyUsernameFallback);
      await prefs.remove(_keyPasswordFallback);
    } on MissingPluginException {
      return;
    } catch (_) {
      return;
    }

    try {
      await _secureStorage.delete(key: _keyUsername);
      await _secureStorage.delete(key: _keyPassword);
    } on MissingPluginException {
      return;
    } catch (_) {
      return;
    }
  }
}
