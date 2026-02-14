import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:demo/theme_provider.dart';
import 'package:demo/widgets/app_back_header.dart';
import 'package:demo/widgets/settings_section.dart';

class GeneralPage extends StatelessWidget {
  const GeneralPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBackHeader(title: '通用'),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return SettingsSection(
                  title: '颜色模式',
                  items: [
                    _buildThemeItem(
                      context,
                      '跟随系统',
                      ThemeMode.system,
                      themeProvider,
                    ),
                    _buildThemeItem(
                      context,
                      '浅色模式',
                      ThemeMode.light,
                      themeProvider,
                    ),
                    _buildThemeItem(
                      context,
                      '深色模式',
                      ThemeMode.dark,
                      themeProvider,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  SettingsItem _buildThemeItem(
    BuildContext context,
    String title,
    ThemeMode mode,
    ThemeProvider provider,
  ) {
    final isSelected = provider.themeMode == mode;
    return SettingsItem(
      title: title,
      trailing: isSelected
          ? const Icon(
              Icons.check,
              color: Colors.blue,
              size: 20,
            )
          : const SizedBox.shrink(),
      onTap: () {
        provider.setThemeMode(mode);
      },
    );
  }
}
