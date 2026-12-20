import 'package:flutter/material.dart';
import 'files_screen.dart';
import 'home_screen.dart';
import 'ocr_screen.dart';
import 'scan_screen.dart';
import 'tools_screen.dart';

void main() => runApp(const DocMasterApp());

class DocMasterApp extends StatelessWidget {
  const DocMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D3FA8), brightness: b),
        );
    return MaterialApp(
      title: 'DocMaster Pro',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeScreen(onOpen: (i) => setState(() => _tab = i)),
      const ScanScreen(),
      const ToolsScreen(),
      const OcrScreen(),
      const FilesScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.document_scanner_outlined), selectedIcon: Icon(Icons.document_scanner), label: 'Scan'),
          NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build), label: 'PDF tools'),
          NavigationDestination(icon: Icon(Icons.text_snippet_outlined), selectedIcon: Icon(Icons.text_snippet), label: 'Text'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Files'),
        ],
      ),
    );
  }
}
