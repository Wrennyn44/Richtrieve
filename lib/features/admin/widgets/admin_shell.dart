import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../features/auth/presentation/state/auth_provider.dart';

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  static const _entries = [
    _AdminEntry(
      'Dashboard',
      '/admin/dashboard',
      Icons.space_dashboard_outlined,
    ),
    _AdminEntry('Users', '/admin/users', Icons.people_outline_rounded),
    _AdminEntry('Items', '/admin/items', Icons.inventory_2_outlined),
    _AdminEntry(
      'Lost Item Verification',
      '/admin/lost-verification',
      Icons.rule_folder_outlined,
    ),
    _AdminEntry(
      'Ownership verification',
      '/admin/verification',
      Icons.verified_user_outlined,
    ),
    _AdminEntry(
      'Map verification',
      '/admin/map-verification',
      Icons.location_searching_rounded,
    ),
    _AdminEntry('Claims', '/admin/claims', Icons.fact_check_outlined),
    _AdminEntry('Reports', '/admin/reports', Icons.analytics_outlined),
    _AdminEntry(
      'Admin profile',
      '/admin/profile',
      Icons.manage_accounts_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return _buildCompact(context, ref);
        }
        return Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 254,
                child: _AdminNavigation(
                  location: location,
                  onNavigate: (path) => context.go(path),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _AdminTopBar(location: location),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompact(BuildContext context, WidgetRef ref) {
    final title = _entries
        .where((entry) => location.startsWith(entry.path))
        .map((entry) => entry.label)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(title ?? 'Admin panel'),
        actions: [
          IconButton(
            tooltip: 'Admin profile',
            onPressed: () => context.go('/admin/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: _AdminNavigation(
            location: location,
            onNavigate: (path) {
              Navigator.of(context).pop();
              context.go(path);
            },
          ),
        ),
      ),
      body: child,
    );
  }
}

class _AdminEntry {
  const _AdminEntry(this.label, this.path, this.icon);

  final String label;
  final String path;
  final IconData icon;
}

class _AdminNavigation extends StatelessWidget {
  const _AdminNavigation({required this.location, required this.onNavigate});

  final String location;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 18, 30),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTokens.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Richtrieve',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'ADMINISTRATION',
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 16, 10),
            child: Text(
              'WORKSPACE',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final entry in AdminShell._entries)
            _NavigationTile(
              entry: entry,
              selected: location.startsWith(entry.path),
              onTap: () => onNavigate(entry.path),
            ),
          const Spacer(),
          const Divider(height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 14, 16, 18),
            child: Text(
              'Richtrieve Lost & Found',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _AdminEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        selected: selected,
        selectedTileColor: colors.primary.withValues(alpha: 0.09),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        leading: Icon(
          entry.icon,
          size: 20,
          color: selected ? colors.primary : colors.onSurfaceVariant,
        ),
        title: Text(
          entry.label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? colors.primary : colors.onSurface,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _AdminTopBar extends ConsumerWidget {
  const _AdminTopBar({required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final label = AdminShell._entries
        .where((entry) => location.startsWith(entry.path))
        .map((entry) => entry.label)
        .firstOrNull;
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      child: Row(
        children: [
          Text(
            label ?? 'Admin panel',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          Text(
            auth.user?.name ?? auth.user?.email ?? 'Administrator',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 17,
            backgroundColor: AppTokens.primaryContainer,
            child: Icon(
              Icons.person_outline_rounded,
              size: 19,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Admin profile',
            onPressed: () => context.go('/admin/profile'),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
