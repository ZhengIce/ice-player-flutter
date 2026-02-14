import 'dart:convert';

import 'package:demo/server_config_provider.dart';
import 'package:demo/services/server_config_storage.dart';
import 'package:demo/widgets/app_back_header.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

class ServerConfigPage extends StatefulWidget {
  const ServerConfigPage({super.key});

  @override
  State<ServerConfigPage> createState() => _ServerConfigPageState();
}

class _ServerConfigPageState extends State<ServerConfigPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isConnecting = false;
  @override
  void initState() {
    super.initState();
    _loadSavedConfig();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleConnect() async {
    if (_formKey.currentState!.validate()) {
      final provider = context.read<ServerConfigProvider>();
      setState(() {
        _isConnecting = true;
      });
      final address = _addressController.text.trim();
      final username = _usernameController.text;
      final password = _passwordController.text;
      final uri = _buildUri(address);
      if (uri == null) {
        if (mounted) {
          _showSnackBar('地址格式不正确');
        }
        setState(() {
          _isConnecting = false;
        });
        return;
      }
      final auth = base64Encode(utf8.encode('$username:$password'));
      final request = http.Request('PROPFIND', uri);
      request.headers.addAll({
        'Authorization': 'Basic $auth',
        'Depth': '0',
      });
      final client = http.Client();
      try {
        final response = await client.send(request).timeout(
              const Duration(seconds: 12),
            );
        final statusCode = response.statusCode;
        if (statusCode == 200 || statusCode == 207) {
          final config = ServerConfig(
            name: _nameController.text.trim(),
            address: address,
            username: username,
            password: password,
          );
          await provider.save(config);
          if (mounted) {
            _showSnackBar('连接成功');
            await Future.delayed(const Duration(milliseconds: 300));
            if (mounted) {
              Navigator.of(context).pop(config);
            }
          }
        } else if (statusCode == 401 || statusCode == 403) {
          if (mounted) {
            _showSnackBar('认证失败，请检查用户名或密码');
          }
        } else {
          if (mounted) {
            _showSnackBar('连接失败，状态码：$statusCode');
          }
        }
      } catch (error) {
        if (mounted) {
          _showSnackBar('连接失败，请检查网络或地址');
        }
      } finally {
        client.close();
        if (mounted) {
          setState(() {
            _isConnecting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBackHeader(title: '添加服务器'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFormCard(),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isConnecting ? null : _handleConnect,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _isConnecting ? '连接中...' : '连接',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildTextField(
            controller: _nameController,
            label: '名称',
            icon: Icons.label_outline,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '请输入名称';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _addressController,
            label: '地址',
            icon: Icons.link,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '请输入地址';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _usernameController,
            label: '用户名',
            icon: Icons.person_outline,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '请输入用户名';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _passwordController,
            label: '密码',
            icon: Icons.lock_outline,
            obscureText: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '请输入密码';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      style: TextStyle(
        color: Theme.of(context).textTheme.bodyLarge?.color,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.7),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).dividerColor,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).dividerColor,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: Theme.of(context).primaryColor,
            width: 2,
          ),
        ),
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
      ),
    );
  }

  Uri? _buildUri(String input) {
    try {
      final trimmed = input.trim();
      if (trimmed.isEmpty) {
        return null;
      }
      final hasScheme = trimmed.startsWith('http://') || trimmed.startsWith('https://');
      final normalized = hasScheme ? trimmed : 'https://$trimmed';
      return Uri.parse(normalized);
    } catch (_) {
      return null;
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _loadSavedConfig() async {
    final provider = context.read<ServerConfigProvider>();
    final config = provider.config ?? await provider.load();
    if (config == null || !mounted) {
      return;
    }
    setState(() {
      _nameController.text = config.name;
      _addressController.text = config.address;
      _usernameController.text = config.username;
      _passwordController.text = config.password;
    });
  }
}
