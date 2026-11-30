import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hamrokotha/core/router/app_routes.dart';
import 'package:hamrokotha/features/agent/presentation/widgets/agent_bottom_nav.dart';
import 'package:hamrokotha/features/chat/providers/chat_providers.dart';
import 'package:hamrokotha/features/home/presentation/widgets/home_bottom_nav.dart';

/// Guards the P0-7 bottom-navigation contract: every tab switch must land
/// on its own route via `go` (stack-replacing), and the agent center action
/// must push the upload route without touching tab selection.
Widget _harness(GoRouter router) {
  return ProviderScope(
    overrides: [totalUnreadProvider.overrideWith((ref) => Stream.value(0))],
    child: MaterialApp.router(routerConfig: router),
  );
}

GoRouter _router(Map<String, Widget> pages, {String initial = '/home'}) {
  return GoRouter(
    initialLocation: initial,
    routes: [
      for (final e in pages.entries)
        GoRoute(path: e.key, builder: (_, _) => e.value),
    ],
  );
}

Widget _page(String name, Widget nav) => Scaffold(
  appBar: AppBar(title: Text(name)),
  body: Center(child: Text('$name-body')),
  bottomNavigationBar: nav,
);

void main() {
  testWidgets('home tabs navigate to their own routes', (tester) async {
    final router = _router({
      AppRoutes.home: _page('home', const HomeBottomNav(currentIndex: 0)),
      AppRoutes.favourites: _page('fav', const HomeBottomNav(currentIndex: 1)),
      AppRoutes.myListings: _page(
        'list',
        const HomeBottomNav(currentIndex: 2),
      ),
      AppRoutes.chatList: _page('msg', const HomeBottomNav(currentIndex: 3)),
      AppRoutes.profile: _page('prof', const HomeBottomNav(currentIndex: 4)),
    });
    await tester.pumpWidget(_harness(router));
    await tester.pumpAndSettle();

    expect(find.text('home-body'), findsOneWidget);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.favourites);

    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.chatList);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.profile);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.home);
  });

  testWidgets('agent inbox tab lands on chat list, center action pushes upload',
      (tester) async {
    final router = _router(
      {
        AppRoutes.agentHome: _page(
          'ahome',
          const AgentBottomNav(currentIndex: 0),
        ),
        AppRoutes.chatList: _page(
          'chat',
          const AgentBottomNav(currentIndex: 3),
        ),
        AppRoutes.agentUpload: const Scaffold(body: Text('upload-body')),
      },
      initial: AppRoutes.agentHome,
    );
    await tester.pumpWidget(_harness(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.chatList);

    // Back on agent home: the center + action pushes upload on top,
    // preserving the tab stack beneath.
    router.go(AppRoutes.agentHome);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('upload-body'), findsOneWidget);
    expect(router.state.matchedLocation, AppRoutes.agentUpload);
  });
}
