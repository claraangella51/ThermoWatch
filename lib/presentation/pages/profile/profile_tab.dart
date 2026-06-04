import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/theme/theme_cubit.dart';
import '../../blocs/settings/settings_cubit.dart';
import '../../widgets/common/tw_card.dart';
import '../../widgets/common/tw_logo.dart';
import '../auth/login_page.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('profile_settings'))),
      body: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, auth) {
          if (auth is! AuthAuthenticated) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _profileHeader(context, auth, l),
              const SizedBox(height: 20),
              _section(context, l.t('appearance'), [_themeSetting(context, l)]),
              const SizedBox(height: 14),
              _section(
                  context, l.t('language'), [_languageSetting(context, l)]),
              // const SizedBox(height: 14),
              // _section(
              //     context, l.t('monitoring'), [_backgroundSetting(context, l)]),
              // const SizedBox(height: 14),
              // _section(context, l.t('notifications'),
              //     [_notificationSetting(context, l)]),
              const SizedBox(height: 14),
              _section(context, l.t('account'), [
                _editNameTile(context, auth, l),
                _logoutTile(context, l),
              ]),
              const SizedBox(height: 28),
              Center(
                child: Text(l.t('version'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.28),
                        ),
                    textAlign: TextAlign.center),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _profileHeader(
      BuildContext context, AuthAuthenticated state, AppLocalizations l) {
    return TwCard(
      child: Row(children: [
        Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.medicalBlue, AppColors.deepNavy],
            ),
          ),
          child: Center(
            child: Text(
              state.user.name.isNotEmpty
                  ? state.user.name[0].toUpperCase()
                  : 'U',
              style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter'),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.user.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(state.user.email,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                      )),
            ],
          ),
        ),
        const TwLogo(size: 34),
      ]),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> tiles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.45),
                    letterSpacing: 1.1,
                  )),
        ),
        TwCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: tiles.asMap().entries.map((e) {
              if (e.key == tiles.length - 1) return e.value;
              return Column(children: [e.value, const Divider(height: 1)]);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _themeSetting(BuildContext context, AppLocalizations l) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, mode) => ListTile(
        leading: const Icon(Icons.brightness_6_outlined),
        title: Text(l.t('theme')),
        trailing: DropdownButton<ThemeMode>(
          value: mode,
          underline: const SizedBox(),
          items: [
            DropdownMenuItem(value: ThemeMode.light, child: Text(l.t('light'))),
            DropdownMenuItem(value: ThemeMode.dark, child: Text(l.t('dark'))),
            DropdownMenuItem(
                value: ThemeMode.system, child: Text(l.t('system'))),
          ],
          onChanged: (v) {
            if (v != null) context.read<ThemeCubit>().setTheme(v);
          },
        ),
      ),
    );
  }

  Widget _languageSetting(BuildContext context, AppLocalizations l) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => ListTile(
        leading: const Icon(Icons.language_outlined),
        title: Text(l.t('language')),
        trailing: DropdownButton<String>(
          value: state.language,
          underline: const SizedBox(),
          items: const [
            DropdownMenuItem(value: 'en', child: Text('English')),
            DropdownMenuItem(value: 'id', child: Text('Indonesia')),
          ],
          onChanged: (v) {
            if (v != null) context.read<SettingsCubit>().setLanguage(v);
          },
        ),
      ),
    );
  }

  // Widget _backgroundSetting(BuildContext context, AppLocalizations l) {
  //   return BlocBuilder<SettingsCubit, SettingsState>(
  //     builder: (context, state) => SwitchListTile(
  //       secondary: const Icon(Icons.monitor_heart_outlined),
  //       title: Text(l.t('background_monitoring')),
  //       value: state.backgroundMonitoring,
  //       onChanged: (v) =>
  //           context.read<SettingsCubit>().setBackgroundMonitoring(v),
  //       activeThumbColor: AppColors.medicalBlue,
  //       activeTrackColor: AppColors.medicalBlue.withValues(alpha: 0.4),
  //     ),
  //   );
  // }

  // Widget _notificationSetting(BuildContext context, AppLocalizations l) {
  //   return BlocBuilder<SettingsCubit, SettingsState>(
  //     builder: (context, state) => SwitchListTile(
  //       secondary: const Icon(Icons.notifications_outlined),
  //       title: Text(l.t('push_notifications')),
  //       value: state.notificationsEnabled,
  //       onChanged: (v) =>
  //           context.read<SettingsCubit>().setNotificationsEnabled(v),
  //       activeThumbColor: AppColors.medicalBlue,
  //       activeTrackColor: AppColors.medicalBlue.withValues(alpha: 0.4),
  //     ),
  //   );
  // }

  Widget _editNameTile(
      BuildContext context, AuthAuthenticated auth, AppLocalizations l) {
    return ListTile(
      leading: const Icon(Icons.edit_outlined),
      title: Text(l.t('edit_name')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _showEditName(context, auth.user.name, l),
    );
  }

  Widget _logoutTile(BuildContext context, AppLocalizations l) {
    return ListTile(
      leading: const Icon(Icons.logout_rounded, color: AppColors.alertRed),
      title: Text(l.t('logout'),
          style: const TextStyle(color: AppColors.alertRed)),
      onTap: () => _confirmLogout(context, l),
    );
  }

  void _showEditName(BuildContext context, String current, AppLocalizations l) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('edit_name')),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(labelText: l.t('full_name')),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (ctrl.text.trim().isNotEmpty) {
                context.read<AuthCubit>().updateName(ctrl.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, AppLocalizations l) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('logout')),
        content: Text(l.t('logout_confirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(l.t('cancel'))),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthCubit>().signOut();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (_) => false,
              );
            },
            child: Text(l.t('logout')),
          ),
        ],
      ),
    );
  }
}
