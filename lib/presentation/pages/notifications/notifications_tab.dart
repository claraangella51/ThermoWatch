import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/notification_entity.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/notifications/notifications_cubit.dart';
import '../../widgets/common/tw_card.dart';

class NotificationsTab extends StatelessWidget {
  const NotificationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('notifications_title')),
        actions: [
          BlocBuilder<NotificationsCubit, NotificationsState>(
            builder: (context, state) {
              if (state is! NotificationsLoaded ||
                  state.notifications.isEmpty) {
                return const SizedBox.shrink();
              }
              return TextButton(
                onPressed: () => _clearAll(context),
                child: Text(l.t('clear_all')),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          if (state is NotificationsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is NotificationsLoaded) {
            if (state.notifications.isEmpty) return _empty(context);
            return _list(context, state);
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final l = context.loc;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_outlined,
              size: 72,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.18)),
          const SizedBox(height: 16),
          Text(l.t('no_notifications'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.38),
                  )),
          const SizedBox(height: 6),
          Text(l.t('notifications_hint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.28),
                  )),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, NotificationsLoaded state) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.notifications.length,
      itemBuilder: (ctx, i) {
        final n = state.notifications[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Dismissible(
            key: Key(n.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                  color: AppColors.alertRed.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(16)),
              child:
                  const Icon(Icons.delete_outline_rounded, color: Colors.white),
            ),
            onDismissed: (_) {
              final auth = context.read<AuthCubit>().state;
              if (auth is AuthAuthenticated) {
                context
                    .read<NotificationsCubit>()
                    .deleteNotification(auth.user.uid, n.id);
              }
            },
            child: _tile(context, n),
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, NotificationEntity n) {
    final cfg = _config(n.type);
    return TwCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (!n.isRead) {
            final auth = context.read<AuthCubit>().state;
            if (auth is AuthAuthenticated) {
              context
                  .read<NotificationsCubit>()
                  .markAsRead(auth.user.uid, n.id);
            }
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cfg.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(cfg.icon, color: cfg.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(n.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      if (!n.isRead)
                        Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: AppColors.medicalBlue,
                                shape: BoxShape.circle)),
                    ]),
                    const SizedBox(height: 4),
                    Text(n.body,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.58))),
                    const SizedBox(height: 6),
                    Text(AppDateUtils.formatRelative(n.timestamp),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.38))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _NConfig _config(NotificationType type) {
    switch (type) {
      case NotificationType.feverAlert:
        return _NConfig(
            AppColors.feverColor, Icons.local_fire_department_rounded);
      case NotificationType.hypothermiaAlert:
        return _NConfig(AppColors.hypothermiaColor, Icons.ac_unit_rounded);
      case NotificationType.deviceDisconnected:
        return _NConfig(AppColors.alertRed, Icons.bluetooth_disabled_rounded);
      case NotificationType.reconnectionAlert:
        return _NConfig(
            AppColors.medicalBlue, Icons.bluetooth_connected_rounded);
      case NotificationType.criticalTemperature:
        return _NConfig(AppColors.alertRed, Icons.warning_amber_rounded);
    }
  }

  void _clearAll(BuildContext context) {
    final l = context.loc;
    final auth = context.read<AuthCubit>().state;
    if (auth is! AuthAuthenticated) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('clear_all')),
        content: Text(l.t('clear_all_confirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<NotificationsCubit>().clearAll(auth.user.uid);
            },
            child: Text(l.t('delete'),
                style: const TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );
  }
}

class _NConfig {
  final Color color;
  final IconData icon;
  _NConfig(this.color, this.icon);
}
