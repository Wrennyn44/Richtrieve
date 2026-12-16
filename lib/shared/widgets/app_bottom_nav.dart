import 'package:flutter/material.dart';

class _NavTabData {
  const _NavTabData({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _tabs = [
    _NavTabData(
      icon: Icons.view_agenda_outlined,
      selectedIcon: Icons.view_agenda_rounded,
      label: 'Feed',
    ),
    _NavTabData(
      icon: Icons.map_outlined,
      selectedIcon: Icons.map_rounded,
      label: 'Map',
    ),
    _NavTabData(
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule_rounded,
      label: 'Pending',
    ),
    _NavTabData(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 76,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(top: BorderSide(color: colorScheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: _NavTabItem(
                  tab: _tabs[i],
                  isSelected: i == selectedIndex,
                  onTap: () => onDestinationSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTabItem extends StatefulWidget {
  const _NavTabItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final _NavTabData tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_NavTabItem> createState() => _NavTabItemState();
}

class _NavTabItemState extends State<_NavTabItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final showPill = widget.isSelected || _hovered;
    final tint = showPill ? colorScheme.primary : colorScheme.onSurfaceVariant;
    final iconScale = (!reduceMotion && _pressed)
        ? 0.92
        : (!reduceMotion && _hovered)
        ? 1.1
        : 1.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              width: 56,
              height: 32,
              decoration: BoxDecoration(
                color: showPill
                    ? colorScheme.primaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                transform: Matrix4.translationValues(
                  0,
                  (!reduceMotion && _hovered) ? -2 : 0,
                  0,
                ),
                child: AnimatedScale(
                  scale: iconScale,
                  duration: duration,
                  curve: Curves.easeOut,
                  child: Icon(
                    widget.isSelected
                        ? widget.tab.selectedIcon
                        : widget.tab.icon,
                    size: 22,
                    color: tint,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: showPill ? FontWeight.w700 : FontWeight.w500,
                color: tint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
