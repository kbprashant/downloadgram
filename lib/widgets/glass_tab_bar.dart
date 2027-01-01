import 'package:flutter/cupertino.dart';

import '../theme.dart';
import 'glass.dart';

/// A floating capsule of tabs, as in iOS Liquid Glass.
class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<(IconData icon, String label)> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Glass(
    blur: true,
    radius: 32,
    padding: const EdgeInsets.all(4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, (icon, label)) in tabs.indexed)
          _Tab(
            icon: icon,
            label: label,
            isSelected: index == selected,
            onTap: () => onSelect(index),
          ),
      ],
    ),
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = (isSelected ? AppColors.accent : CupertinoColors.label)
        .resolveFrom(context);
    return Semantics(
      selected: isSelected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 112,
          height: 54,
          decoration: BoxDecoration(
            color: isSelected
                ? CupertinoColors.systemFill.resolveFrom(context)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(27),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              Text(label, style: TextStyle(fontSize: 11, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
