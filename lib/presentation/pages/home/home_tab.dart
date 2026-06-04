import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/temperature_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/home/home_cubit.dart';
import '../../blocs/ble/ble_cubit.dart';
import '../../blocs/ble/ble_state.dart';
import '../../widgets/common/tw_card.dart';
import '../../widgets/common/tw_logo.dart';
import '../../widgets/common/tw_status_badge.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final Stream<DateTime> _clock;

  @override
  void initState() {
    super.initState();
    _clock = Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now())
        .asBroadcastStream();
    final auth = context.read<AuthCubit>().state;
    if (auth is AuthAuthenticated) {
      context.read<HomeCubit>().initialize(auth.user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state is HomeLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is HomeLoaded) return _body(context, state);
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, HomeLoaded state) {
    return RefreshIndicator(
      onRefresh: () async {
        final auth = context.read<AuthCubit>().state;
        if (auth is AuthAuthenticated) {
          context.read<HomeCubit>().initialize(auth.user);
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _header(context, state),
          const SizedBox(height: 22),
          _clockCard(context),
          const SizedBox(height: 14),
          _temperatureCard(context, state),
          const SizedBox(height: 14),
          _connectionCard(context),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, HomeLoaded state) {
    final l = context.loc;
    final hour = DateTime.now().hour;
    final greetingKey = hour < 12
        ? 'good_morning'
        : hour < 18
            ? 'good_afternoon'
            : 'good_evening';
    final name =
        state.user.name.isNotEmpty ? state.user.name.split(' ').first : 'User';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${l.t(greetingKey)},',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                      )),
              Text(name,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const TwLogo(size: 46),
      ],
    );
  }

  Widget _clockCard(BuildContext context) {
    return TwCard(
      child: StreamBuilder<DateTime>(
        stream: _clock,
        initialData: DateTime.now(),
        builder: (context, snap) {
          final now = snap.data ?? DateTime.now();
          return Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.medicalBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.access_time_rounded,
                    color: AppColors.medicalBlue, size: 26),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('HH:mm:ss').format(now),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  Text(
                    DateFormat('EEEE, dd MMMM yyyy').format(now),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.5),
                        ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _temperatureCard(BuildContext context, HomeLoaded state) {
    final l = context.loc;
    final record = state.latestRecord;
    return BlocBuilder<BleCubit, BleState>(
      builder: (context, bleState) {
        final liveTemp =
            bleState is BleConnected ? bleState.latestTemperature : null;
        final displayTemp = liveTemp ?? record?.temperature;
        final status =
            TemperatureUtils.parseStatus(record?.status ?? 'unknown');
        final color = TemperatureUtils.statusColor(status);

        return TwCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.t('current_temperature'),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                          )),
                  if (liveTemp != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.healthGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                  color: AppColors.healthGreen,
                                  shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text(l.t('live'),
                              style: const TextStyle(
                                  color: AppColors.healthGreen,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Inter')),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Center(
                child: displayTemp != null
                    ? Column(
                        children: [
                          Text(
                            TemperatureUtils.formatTemperature(displayTemp),
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 64,
                                fontWeight: FontWeight.w700,
                                color: color,
                                height: 1),
                          ),
                          const SizedBox(height: 12),
                          TwStatusBadge(status: status, large: true),
                        ],
                      )
                    : Column(
                        children: [
                          Icon(Icons.thermostat_outlined,
                              size: 60,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.2)),
                          const SizedBox(height: 8),
                          Text(l.t('no_data_yet'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.35))),
                          const SizedBox(height: 4),
                          Text(l.t('connect_device_hint'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.25))),
                        ],
                      ),
              ),
              if (record != null) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(children: [
                  Icon(Icons.update_rounded,
                      size: 13,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.35)),
                  const SizedBox(width: 4),
                  Text(
                    '${l.t('updated')} ${AppDateUtils.formatRelative(record.timestamp)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.45),
                        ),
                  ),
                ]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _connectionCard(BuildContext context) {
    final l = context.loc;
    return BlocBuilder<BleCubit, BleState>(
      builder: (context, state) {
        Color color;
        String label;
        IconData icon;

        if (state is BleConnected) {
          color = AppColors.healthGreen;
          label = l.t('connected');
          icon = Icons.bluetooth_connected_rounded;
        } else if (state is BleConnecting || state is BleReconnecting) {
          color = AppColors.medicalBlue;
          label = l.t('scanning');
          icon = Icons.bluetooth_searching_rounded;
        } else if (state is BleScanning) {
          color = AppColors.medicalBlue;
          label = l.t('scanning');
          icon = Icons.bluetooth_searching_rounded;
        } else if (state is BleError) {
          color = AppColors.alertRed;
          label = state.message;
          icon = Icons.bluetooth_disabled_rounded;
        } else {
          color =
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
          label = l.t('not_connected');
          icon = Icons.bluetooth_outlined;
        }

        final deviceName = state is BleConnected ? state.device.name : null;

        return TwCard(
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('device_status'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.45),
                          )),
                  Text(label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: color, fontWeight: FontWeight.w600)),
                  if (deviceName != null)
                    Text(deviceName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.45),
                            )),
                ],
              ),
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 6)
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}
