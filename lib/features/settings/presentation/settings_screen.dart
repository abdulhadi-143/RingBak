import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';

/// Settings screen covering language, theme, notifications, accessibility,
/// privacy notice, and a discreet Driver Sign In section at the bottom.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showDriverLogin = false;
  bool _isSigningIn = false;
  String? _loginError;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitDriverLogin() async {
    if (_isSigningIn) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isSigningIn = true;
      _loginError = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInDriver(
            username: _usernameController.text,
            password: _passwordController.text,
          );
    } on InvalidDriverCredentialsException {
      if (mounted) {
        setState(() => _loginError = l10n.invalidCredentials);
      }
    } finally {
      if (mounted) setState(() => _isSigningIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final a11y = ref.watch(accessibilityProvider);
    final notif = ref.watch(notificationPrefsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.navSettings.toUpperCase(),
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.languageLabel,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'system', label: Text(l10n.languageSystem)),
                    ButtonSegment(value: 'tr', label: Text(l10n.languageTurkish)),
                    ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
                  ],
                  selected: {locale?.languageCode ?? 'system'},
                  onSelectionChanged: (sel) {
                    final v = sel.first;
                    ref.read(localeProvider.notifier).setLocale(
                          v == 'system' ? null : Locale(v),
                        );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.themeLabel,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l10n.themeSystem),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l10n.themeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l10n.themeDark),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (sel) => ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(sel.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: Text(l10n.notifArriving),
                value: notif.arriving2Min,
                onChanged: (v) => ref
                    .read(notificationPrefsProvider.notifier)
                    .setArriving(v),
              ),
              SwitchListTile(
                title: Text(l10n.notifDelay),
                value: notif.delays,
                onChanged: (v) =>
                    ref.read(notificationPrefsProvider.notifier).setDelays(v),
              ),
              SwitchListTile(
                title: Text(l10n.notifEmergency),
                value: notif.emergencies,
                onChanged: (v) => ref
                    .read(notificationPrefsProvider.notifier)
                    .setEmergencies(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: Text(l10n.highContrastLabel),
                value: a11y.highContrast,
                onChanged: (v) =>
                    ref.read(accessibilityProvider.notifier).setHighContrast(v),
              ),
              SwitchListTile(
                title: Text(l10n.reduceMotionLabel),
                value: a11y.reduceMotion,
                onChanged: (v) =>
                    ref.read(accessibilityProvider.notifier).setReduceMotion(v),
              ),
              SwitchListTile(
                title: Text(l10n.voiceArrivalLabel),
                value: a11y.voiceArrival,
                onChanged: (v) =>
                    ref.read(accessibilityProvider.notifier).setVoiceArrival(v),
              ),
              SwitchListTile(
                title: Text(l10n.oneHandModeLabel),
                value: a11y.oneHandMode,
                onChanged: (v) =>
                    ref.read(accessibilityProvider.notifier).setOneHandMode(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.privacyTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(l10n.privacyNotice),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Discreet Driver Sign In at the bottom of Settings
        Card(
          child: Column(
            children: [
              ListTile(
                key: const ValueKey('settings_driver_portal_tile'),
                leading: const Icon(Icons.key_rounded),
                title: Text(l10n.driverLoginTitle),
                trailing: Icon(
                  _showDriverLogin
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                ),
                onTap: () =>
                    setState(() => _showDriverLogin = !_showDriverLogin),
              ),
              if (_showDriverLogin)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const ValueKey('driver_username_field'),
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: l10n.usernameLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const ValueKey('driver_password_field'),
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: l10n.passwordLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      if (_loginError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _loginError!,
                          style: TextStyle(color: AppTheme.foreground(context)),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const ValueKey('driver_login_submit'),
                        onPressed: _isSigningIn ? null : _submitDriverLogin,
                        child: Text(l10n.loginButton),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
