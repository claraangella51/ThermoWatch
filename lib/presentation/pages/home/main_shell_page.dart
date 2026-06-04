import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../blocs/ble/ble_cubit.dart';
import '../../blocs/notifications/notifications_cubit.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../home/home_tab.dart';
import '../history/history_tab.dart';
import '../devices/devices_tab.dart';
import '../notifications/notifications_tab.dart';
import '../profile/profile_tab.dart';

// ============================================================
// ThermoWatch - Main Shell with Bottom Navigation (5 tabs)
// ============================================================

class MainShellPage extends StatefulWidget {
  final Widget? child;
  const MainShellPage({super.key, this.child});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _idx = 0;
  String? _syncedUserId;

  static const List<Widget> _pages = [
    HomeTab(),
    HistoryTab(),
    DevicesTab(),
    NotificationsTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthCubit>().state;
    if (auth is AuthAuthenticated) {
      _syncAuthenticatedUser(auth.user.uid);
    }
  }

  void _syncAuthenticatedUser(String userId) {
    if (_syncedUserId == userId) return;
    _syncedUserId = userId;

    // Inject userId into BLE uploads and notification stream.
    context.read<BleCubit>().updateUserId(userId);
    context.read<NotificationsCubit>().watchNotifications(userId);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) => current is AuthAuthenticated,
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          _syncAuthenticatedUser(state.user.uid);
        }
      },
      child: Scaffold(
        body: IndexedStack(index: _idx, children: _pages),
        bottomNavigationBar:
            BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (context, ns) {
            final unread = ns is NotificationsLoaded ? ns.unreadCount : 0;
            return NavigationBar(
              selectedIndex: _idx,
              onDestinationSelected: (i) => setState(() => _idx = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: l.t('home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bar_chart_outlined),
                  selectedIcon: const Icon(Icons.bar_chart_rounded),
                  label: l.t('history'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bluetooth_outlined),
                  selectedIcon: const Icon(Icons.bluetooth_rounded),
                  label: l.t('devices'),
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_rounded),
                  ),
                  label: l.t('notifications'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: l.t('profile'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
