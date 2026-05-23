import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/pdf_provider.dart';
import '../../theme/app_theme.dart';
import '../groups/groups_screen.dart';
import '../inbox/inbox_screen.dart';
import '../recent/recent_screen.dart';
import '../tags/tags_screen.dart';
import '../settings/settings_screen.dart';

final _navIndexProvider = StateProvider<int>((ref) => 0);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navIndex = ref.watch(_navIndexProvider);
    final inboxCount = ref.watch(inboxPdfProvider).length;

    const screens = [
      GroupsScreen(),
      RecentScreen(),
      InboxScreen(),
      TagsScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: navIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.darkBorder, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: navIndex,
          onTap: (i) =>
              ref.read(_navIndexProvider.notifier).state = i,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.folder_rounded),
              activeIcon: Icon(Icons.folder_rounded),
              label: 'Groups',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              activeIcon: Icon(Icons.history_rounded),
              label: 'Recent',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: inboxCount > 0,
                label: Text('$inboxCount'),
                backgroundColor: AppColors.warning,
                textColor: Colors.black,
                textStyle:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                child: const Icon(Icons.inbox_rounded),
              ),
              label: 'Inbox',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.label_rounded),
              activeIcon: Icon(Icons.label_rounded),
              label: 'Tags',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.settings_rounded),
              activeIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
          type: BottomNavigationBarType.fixed,
        ),
      ),
    );
  }
}
