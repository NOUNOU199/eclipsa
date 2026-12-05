import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers.dart';
import 'live_api.dart';
import 'live_community.dart';
import 'live_explore.dart';
import 'live_notifications.dart';
import 'live_plans.dart';
import 'live_profile.dart';
import 'staging_dashboard.dart';

final unreadNoticeCountProvider = FutureProvider.autoDispose
    .family<int, String>((ref, observerId) async {
      final inbox = await ref
          .watch(liveApiProvider)
          .inbox(observerId, limit: 1);
      return inbox.unreadCount;
    }, retry: serviceRetry);

class LiveShell extends ConsumerStatefulWidget {
  const LiveShell({super.key, required this.observerId});
  final String observerId;

  @override
  ConsumerState<LiveShell> createState() => _LiveShellState();
}

class _LiveShellState extends ConsumerState<LiveShell> {
  int _index = 0;
  final Map<int, Widget> _built = {};

  static const _tabCount = 5;

  Widget _page(int index) => _built.putIfAbsent(
    index,
    () => switch (index) {
      0 => StagingDashboard(observerId: widget.observerId, embedded: true),
      1 => LiveExplorePage(observerId: widget.observerId),
      2 => LivePlansPage(observerId: widget.observerId),
      3 => LiveCommunityPage(observerId: widget.observerId),
      _ => LiveProfilePage(observerId: widget.observerId),
    },
  );

  void _select(int index) {
    if (index == _index) return;
    setState(() {
      _page(index);
      _index = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _page(0);
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNoticeCountProvider(widget.observerId));
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Image(
              image: AssetImage('assets/brand/astrogaze-mark.png'),
              width: 26,
              height: 26,
              excludeFromSemantics: true,
            ),
            SizedBox(width: 8),
            Text('AstroGaze'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LiveNotificationsPage(observerId: widget.observerId),
                ),
              );
              ref.invalidate(unreadNoticeCountProvider(widget.observerId));
            },
            icon: unread.when(
              data: (count) => count == 0
                  ? const Icon(Icons.notifications_none)
                  : Badge.count(
                      count: count,
                      child: const Icon(Icons.notifications),
                    ),
              loading: () => const Icon(Icons.notifications_none),
              error: (_, _) => const Icon(Icons.notifications_none),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          for (var index = 0; index < _tabCount; index++)
            _built[index] ?? const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.layers_outlined),
            selectedIcon: Icon(Icons.layers),
            label: 'Plans',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
