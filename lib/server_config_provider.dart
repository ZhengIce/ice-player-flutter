import 'package:demo/services/server_config_storage.dart';
import 'package:flutter/material.dart';

class ServerConfigProvider with ChangeNotifier {
  final ServerConfigStorage _storage;
  ServerConfig? _config;
  bool _loading = false;

  ServerConfigProvider({ServerConfigStorage? storage})
      : _storage = storage ?? ServerConfigStorage();

  ServerConfig? get config => _config;

  bool get hasServer => _config != null;

  Future<ServerConfig?> load() async {
    if (_loading) {
      return _config;
    }
    _loading = true;
    _config = await _storage.readConfig();
    _loading = false;
    notifyListeners();
    return _config;
  }

  Future<void> save(ServerConfig config) async {
    await _storage.saveConfig(config);
    _config = config;
    notifyListeners();
  }

  Future<void> clear() async {
    await _storage.clear();
    _config = null;
    notifyListeners();
  }
}
