import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/services/permission_service.dart';
import '../../../domain/entities/ble_device_entity.dart';
import '../../blocs/ble/ble_cubit.dart';
import '../../blocs/ble/ble_state.dart';
import '../../widgets/common/tw_card.dart';
import '../../widgets/common/tw_button.dart';

class DevicesTab extends StatelessWidget {
  const DevicesTab({super.key});

  Future<void> _startScanWithPermission(BuildContext context) async {
    final permService = PermissionService();
    final hasPermission = await permService.checkBlePermissions();
    if (!hasPermission) {
      // Show rationale first
      if (!context.mounted) return;
      final proceed = await permService.showBleRationale(context);
      if (!proceed) return;
      if (!context.mounted) return;
      final result = await permService.requestBlePermissions(context);
      if (!result.granted) {
        if (!context.mounted) return;
        if (result.hasPermanentlyDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr('error_ble')),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: permService.openSettings,
              ),
            ),
          );
        }
        return;
      }
    }
    if (!context.mounted) return;
    context.read<BleCubit>().startScan();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('ble_devices')),
        actions: [
          BlocBuilder<BleCubit, BleState>(
            builder: (ctx, state) {
              if (state is BleScanning) {
                return IconButton(
                  icon: const Icon(Icons.stop_circle_outlined),
                  onPressed: () => ctx.read<BleCubit>().stopScan(),
                  tooltip: l.t('stop_scan'),
                );
              }
              return IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _startScanWithPermission(context),
                tooltip: l.t('start_scanning'),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<BleCubit, BleState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _statusCard(context, state),
              const SizedBox(height: 14),
              if (state is BleConnected) ...[
                _connectedCard(context, state),
                const SizedBox(height: 14),
              ],
              if (state is BleScanning) ...[
                _scanHeader(context, state),
                const SizedBox(height: 8),
                ...state.devices.map((d) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _deviceTile(context, d),
                    )),
                if (state.devices.isEmpty) _emptyScanning(context),
              ],
              if (state is BleInitial || state is BleDisconnected)
                _startScanCard(context),
              if (state is BleError) _errorCard(context, state.message),
            ],
          );
        },
      ),
    );
  }

  // ── Status Card ───────────────────────────────────────────────
  Widget _statusCard(BuildContext context, BleState state) {
    final l = context.loc;
    Color color;
    String label;
    IconData icon;

    if (state is BleConnected) {
      color = AppColors.healthGreen;
      label = '${l.t('connected')}: ${state.device.name}';
      icon = Icons.bluetooth_connected_rounded;
    } else if (state is BleScanning) {
      color = AppColors.medicalBlue;
      label = l.t('scanning');
      icon = Icons.bluetooth_searching_rounded;
    } else if (state is BleConnecting) {
      color = AppColors.medicalBlue;
      label = l.t('scanning');
      icon = Icons.bluetooth_searching_rounded;
    } else if (state is BleReconnecting) {
      color = AppColors.medicalBlue;
      label = '${l.t('scanning')} (${state.attempt})';
      icon = Icons.bluetooth_searching_rounded;
    } else if (state is BleError) {
      color = AppColors.alertRed;
      label = state.message;
      icon = Icons.bluetooth_disabled_rounded;
    } else {
      color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
      label = l.t('not_connected');
      icon = Icons.bluetooth_outlined;
    }

    return TwCard(
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.t('bluetooth_status'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                      )),
              Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: color)),
            ],
          ),
        ),
        if (state is BleScanning || state is BleConnecting)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          ),
      ]),
    );
  }

  // ── Connected Card ────────────────────────────────────────────
  Widget _connectedCard(BuildContext context, BleConnected state) {
    final l = context.loc;
    final device = state.device;
    final quality = device.signalQuality;
    final qualityColor = quality >= 60
        ? AppColors.healthGreen
        : quality >= 40
            ? AppColors.medicalBlue
            : AppColors.alertRed;

    return TwCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.devices_rounded, color: AppColors.medicalBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(device.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.healthGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(l.t('connected'),
                  style: const TextStyle(
                      color: AppColors.healthGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter')),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            _infoChip(context, 'MAC', device.macAddress),
            const SizedBox(width: 8),
            _infoChip(context, 'RSSI', '${device.rssi} dBm'),
            const SizedBox(width: 8),
            _infoChip(context, l.t('signal_quality'), device.signalLabel),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Text(l.t('signal_quality'), style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            Expanded(
              child: LinearProgressIndicator(
                value: quality / 100,
                backgroundColor: AppColors.medicalBlue.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation(qualityColor),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Text('$quality%', style: const TextStyle(fontSize: 12)),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: TwButton(
              label: l.t('disconnect'),
              isOutlined: true,
              color: AppColors.alertRed,
              onPressed: () => context.read<BleCubit>().disconnectDevice(),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TwButton(
              label: '🔔 Test Buzzer',
              isOutlined: true,
              onPressed: () => context.read<BleCubit>().testBuzzer(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(BuildContext context, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(children: [
        Text(label,
            style: const TextStyle(
                fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey)),
        Text(value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  // ── Scan header ───────────────────────────────────────────────
  Widget _scanHeader(BuildContext context, BleScanning state) {
    final count = state.devices.length;
    return Text(
      'Found $count device${count != 1 ? 's' : ''}',
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
    );
  }

  // ── Device Tile ───────────────────────────────────────────────
  Widget _deviceTile(BuildContext context, BleDeviceEntity device) {
    final l = context.loc;
    return TwCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.medicalBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.bluetooth_rounded,
              color: AppColors.medicalBlue, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(device.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              Text(device.macAddress,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                        fontFamily: 'monospace',
                        fontSize: 11,
                      )),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${device.rssi} dBm',
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5))),
            const SizedBox(height: 6),
            ElevatedButton(
              onPressed: () => context.read<BleCubit>().connectDevice(device),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              child: Text(l.t('connect')),
            ),
          ],
        ),
      ]),
    );
  }

  // ── Empty Scanning ────────────────────────────────────────────
  Widget _emptyScanning(BuildContext context) {
    final l = context.loc;
    return TwCard(
      child: SizedBox(
        height: 160,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.medicalBlue),
              ),
              const SizedBox(height: 16),
              Text(l.t('scanning'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                      )),
              const SizedBox(height: 4),
              Text('Pastikan ESP32 sudah dinyalakan',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.3),
                      )),
            ],
          ),
        ),
      ),
    );
  }

  // ── Start Scan Card ───────────────────────────────────────────
  Widget _startScanCard(BuildContext context) {
    final l = context.loc;
    return TwCard(
      child: SizedBox(
        height: 250,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.medicalBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bluetooth_outlined,
                    size: 44, color: AppColors.medicalBlue),
              ),
              const SizedBox(height: 16),
              Text(l.t('no_devices_found'),
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(l.t('scan_hint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.45),
                      ),
                  textAlign: TextAlign.center),
              const SizedBox(height: 22),
              TwButton(
                label: l.t('start_scanning'),
                icon: Icons.search_rounded,
                onPressed: () => _startScanWithPermission(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Error Card ────────────────────────────────────────────────
  Widget _errorCard(BuildContext context, String message) {
    return TwCard(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.alertRed),
          const SizedBox(width: 12),
          Expanded(
              child: Text(message,
                  style: const TextStyle(color: AppColors.alertRed))),
        ]),
      ),
    );
  }
}
