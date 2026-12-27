import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'assistant.dart';

void main() => runApp(const KhabirApp());

class KhabirApp extends StatelessWidget {
  const KhabirApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) =>
        ThemeData(colorSchemeSeed: const Color(0xFF00695C), brightness: b);
    return MaterialApp(
      title: 'خبير الصيانة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _cats = [
    ('الموبايل', Icons.smartphone),
    ('الكمبيوتر', Icons.desktop_windows),
    ('اللابتوب', Icons.laptop),
    ('الراوتر والإنترنت', Icons.router),
    ('كاميرات المراقبة', Icons.videocam),
    ('البرامج', Icons.apps),
  ];

  void _open(BuildContext context, [String start = '']) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AssistantScreen(start: start)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('خبير الصيانة')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('جهازك فيه إيه؟',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: () => _open(context),
              icon: const Icon(Icons.photo_camera),
              label: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('صوّر العطل أو اوصفه'))),
          const SizedBox(height: 16),
          for (final (name, icon) in _cats)
            Card(
              child: ListTile(
                leading: Icon(icon),
                title: Text(name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, 'عندي مشكلة في $name: '),
              ),
            ),
        ]),
      ),
    );
  }
}
