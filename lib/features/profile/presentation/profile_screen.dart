import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/di/providers.dart';

/// Student Profile screen showing favorites and recent trips.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;
    final favorites = ref.watch(favoriteStopsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.school_rounded)),
            title: Text(user?.displayName ?? l10n.roleStudentTitle),
            subtitle: Text(user?.uniId ?? ''),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.favoriteStops.toUpperCase(),
          style: Theme.of(context).textTheme.displaySmall,
        ),
        const SizedBox(height: 8),
        if (favorites.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.noFavoritesYet),
            ),
          )
        else
          ...favorites.map(
            (stopId) => Card(
              child: ListTile(
                leading: const Icon(Icons.star_rounded),
                title: Text(stopId),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => ref
                      .read(favoriteStopsProvider.notifier)
                      .toggleFavorite(stopId),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
