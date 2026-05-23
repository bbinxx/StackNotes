import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'services/hive_service.dart';
import 'features/groups/groups_screen.dart';
import 'features/import/import_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final hiveService = HiveService();
  await hiveService.init();

  runApp(
    ProviderScope(
      overrides: [
        hiveServiceProvider.overrideWithValue(hiveService),
      ],
      child: const StackNotesApp(),
    ),
  );
}

class StackNotesApp extends ConsumerStatefulWidget {
  const StackNotesApp({Key? key}) : super(key: key);

  @override
  ConsumerState<StackNotesApp> createState() => _StackNotesAppState();
}

class _StackNotesAppState extends ConsumerState<StackNotesApp> {
  
  @override
  void initState() {
    super.initState();
    // Initialize Intent sharing on app startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(importServiceProvider).initSharingIntent(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StackNotes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueGrey,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueGrey,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const GroupsScreen(),
    );
  }
}
