// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:demo/playback_controller.dart';
import 'package:demo/server_config_provider.dart';
import 'package:demo/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:demo/main.dart';
import 'package:demo/pages/settings_page.dart';
import 'package:demo/widgets/app_icon_button.dart';
import 'package:provider/provider.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(430, 932));
  addTearDown(() {
    tester.binding.setSurfaceSize(null);
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => PlaybackController(enableAudio: false)),
        ChangeNotifierProvider(create: (_) => ServerConfigProvider()),
      ],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Renders header with logo and settings', (WidgetTester tester) async {
    await _pumpApp(tester);
    expect(find.text('云听'), findsOneWidget);
    final settingsButton = find.byType(AppIconButton);
    expect(settingsButton, findsOneWidget);
    expect(
      find.descendant(of: settingsButton, matching: find.byIcon(Icons.settings)),
      findsOneWidget,
    );
  });

  testWidgets('Navigates to settings page and back', (WidgetTester tester) async {
    await _pumpApp(tester);
    Navigator.of(tester.element(find.byType(MyHomePage))).push(
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
    await tester.pumpAndSettle();
    
    expect(find.text('设置'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    expect(find.text('服务器'), findsOneWidget);
    expect(find.text('添加服务器'), findsOneWidget);
    expect(find.text('主题'), findsOneWidget);
    expect(find.text('通用'), findsOneWidget);
    expect(find.text('关于'), findsOneWidget);
    expect(find.text('用户协议'), findsOneWidget);
    expect(find.text('关于我们'), findsOneWidget);
    
    Navigator.of(tester.element(find.byType(SettingsPage))).pop();
    await tester.pumpAndSettle();
    
    expect(find.text('云听'), findsOneWidget);
  });

  testWidgets('Navigates to general page and switches theme', (WidgetTester tester) async {
    await _pumpApp(tester);
    Navigator.of(tester.element(find.byType(MyHomePage))).push(
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('通用'));
    await tester.tap(find.text('通用'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('颜色模式'), findsOneWidget);
    expect(find.text('跟随系统'), findsOneWidget);
    expect(find.text('浅色模式'), findsOneWidget);
    expect(find.text('深色模式'), findsOneWidget);

    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('深色模式'), warnIfMissed: false);
    await tester.pumpAndSettle();
    
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('Navigates to server config page', (WidgetTester tester) async {
    await _pumpApp(tester);
    Navigator.of(tester.element(find.byType(MyHomePage))).push(
      MaterialPageRoute(builder: (context) => const SettingsPage()),
    );
    await tester.pumpAndSettle();

    final addServerFinder = find.text('添加服务器');
    if (addServerFinder.evaluate().isEmpty) {
      await tester.element(find.byType(SettingsPage)).read<ServerConfigProvider>().clear();
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('添加服务器'));
    await tester.tap(find.text('添加服务器'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('添加服务器'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    expect(find.text('名称'), findsOneWidget);
    expect(find.text('地址'), findsOneWidget);
    expect(find.text('用户名'), findsOneWidget);
    expect(find.text('密码'), findsOneWidget);
    expect(find.text('连接'), findsOneWidget);
  });
}
