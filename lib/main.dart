import 'package:demo/pages/settings_page.dart';
import 'package:demo/playback_controller.dart';
import 'package:demo/server_config_provider.dart';
import 'package:demo/theme_provider.dart';
import 'package:demo/widgets/app_icon_button.dart';
import 'package:demo/widgets/home_search_bar.dart';
import 'package:demo/widgets/mini_player.dart';
import 'package:demo/widgets/music_section.dart';
import 'package:demo/widgets/server_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => PlaybackController()),
        ChangeNotifierProvider(
          create: (_) {
            final provider = ServerConfigProvider();
            provider.load();
            return provider;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Flutter Demo',
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            scaffoldBackgroundColor: const Color(0xFFF7F8FA),
            cardColor: Colors.white,
            dividerColor: const Color(0xFFEEEEEE),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF7F8FA),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              iconTheme: IconThemeData(color: Colors.black87),
              titleTextStyle: TextStyle(
                color: Colors.black87,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: const Color(0xFF1F1F1F),
              contentTextStyle: const TextStyle(color: Colors.white),
              actionTextColor: Colors.white,
            ),
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            iconTheme: const IconThemeData(color: Colors.black87),
          ),
          darkTheme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF1C1C1E),
            cardColor: const Color(0xFF2C2C2E),
            dividerColor: const Color(0xFF38383A),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1C1C1E),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
              titleTextStyle: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: const Color(0xFF2C2C2E),
              contentTextStyle: const TextStyle(color: Colors.white),
              actionTextColor: Colors.white,
            ),
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          home: const MyHomePage(),
        );
      },
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: false,
        title: const Text('云听'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppIconButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
              icon: Icons.settings,
            ),
          ),
        ],
      ),
      body: const Column(
        children: [
          HomeSearchBar(),
          ServerCard(),
          MusicSection(),
        ],
      ),
      bottomNavigationBar: const SafeArea(
        child: MiniPlayer(),
      ),
    );
  }
}
