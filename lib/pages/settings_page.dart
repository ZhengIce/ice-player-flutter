import 'package:demo/pages/folder_page.dart';
import 'package:demo/pages/general_page.dart';
import 'package:demo/pages/server_config_page.dart';
import 'package:demo/services/server_config_storage.dart';
import 'package:demo/server_config_provider.dart';
import 'package:demo/widgets/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:demo/widgets/app_back_header.dart';
import 'package:provider/provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBackHeader(title: '设置'),
      body: Consumer<ServerConfigProvider>(
        builder: (context, provider, child) {
          final config = provider.config;
          return SingleChildScrollView(
            child: Column(
              children: [
                SettingsSection(
                  title: '服务器',
                  items: [
                    if (provider.hasServer) ...[
                      SettingsItem(
                        title: '文件夹',
                        onTap: () {
                          if (config == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('未检测到服务器配置')),
                            );
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const FolderPage(),
                            ),
                          );
                        },
                      ),
                      SettingsItem(
                        title: '退出服务器',
                        onTap: () {
                          context.read<ServerConfigProvider>().clear();
                        },
                        trailing: const SizedBox.shrink(),
                      ),
                    ] else
                      SettingsItem(
                        title: '添加服务器',
                        onTap: () async {
                          final provider = context.read<ServerConfigProvider>();
                          final result = await Navigator.of(context).push<ServerConfig>(
                            MaterialPageRoute(
                              builder: (context) => const ServerConfigPage(),
                            ),
                          );
                          if (result != null) {
                            await provider.save(result);
                          }
                        },
                      ),
                  ],
                ),
                SettingsSection(
                  title: '主题',
                  items: [
                    SettingsItem(
                      title: '通用',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const GeneralPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SettingsSection(
                  title: '关于',
                  items: [
                    SettingsItem(
                      title: '用户协议',
                      onTap: () {},
                    ),
                    SettingsItem(
                      title: '关于我们',
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
