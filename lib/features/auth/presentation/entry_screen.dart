import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';

/// Entry screen:
/// - Students tap once to enter openly (no login required).
/// - Drivers sign in with an admin-issued username and password.
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key});

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isBusy = false;
  bool _showDriverLogin = false;
  String? _errorText;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _enterAsStudent() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(authRepositoryProvider).enterAsStudent();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _submitDriverLogin() async {
    if (_isBusy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isBusy = true;
      _errorText = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInDriver(
            username: _usernameController.text,
            password: _passwordController.text,
          );
    } on InvalidDriverCredentialsException {
      if (mounted) {
        setState(() => _errorText = l10n.invalidCredentials);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppTheme.universityNavy,
                                  AppTheme.universityOrange,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.directions_bus_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.appName, style: theme.textTheme.titleLarge),
                              Text(
                                l10n.appTagline,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      _LanguageSelector(
                        currentLocale: currentLocale,
                        onSelected: (locale) {
                          ref.read(localeProvider.notifier).setLocale(locale);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                      border: Border.all(
                        color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.universityOrange.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.demoModeBadge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppTheme.universityOrange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(l10n.entryTitle, style: theme.textTheme.displaySmall),
                        const SizedBox(height: 8),
                        Text(
                          l10n.entrySubtitle,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _RoleCard(
                    key: const ValueKey('role_card_student'),
                    icon: Icons.school_rounded,
                    accentColor: AppTheme.universityNavy,
                    title: l10n.roleStudentTitle,
                    subtitle: l10n.roleStudentSubtitle,
                    enabled: !_isBusy,
                    onTap: _enterAsStudent,
                  ),
                  const SizedBox(height: 16),
                  _RoleCard(
                    key: const ValueKey('role_card_driver'),
                    icon: Icons.drive_eta_rounded,
                    accentColor: AppTheme.universityOrange,
                    title: l10n.roleDriverTitle,
                    subtitle: l10n.roleDriverSubtitle,
                    enabled: !_isBusy,
                    onTap: () => setState(() => _showDriverLogin = !_showDriverLogin),
                  ),
                  if (_showDriverLogin) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.driverLoginTitle,
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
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
                            if (_errorText != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _errorText!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.dangerRed,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            FilledButton(
                              key: const ValueKey('driver_login_submit'),
                              onPressed: _isBusy ? null : _submitDriverLogin,
                              child: Text(l10n.loginButton),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({
    required this.currentLocale,
    required this.onSelected,
  });

  final Locale? currentLocale;
  final ValueChanged<Locale?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeCode = currentLocale?.languageCode ??
        Localizations.localeOf(context).languageCode;

    return Semantics(
      label: l10n.languageLabel,
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment<String>(value: 'tr', label: Text('TR')),
          ButtonSegment<String>(value: 'en', label: Text('EN')),
        ],
        selected: {activeCode == 'en' ? 'en' : 'tr'},
        onSelectionChanged: (selection) {
          onSelected(Locale(selection.first));
        },
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accentColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
