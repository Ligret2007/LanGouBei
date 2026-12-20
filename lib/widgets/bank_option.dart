import 'package:flutter/material.dart';

import '../theme.dart';
import 'hold_light.dart';

class BankOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  final Widget? trailing;

  const BankOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.disabled = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.7);
    final fg = disabled
        ? theme.colorScheme.outline
        : theme.colorScheme.onSurface;

    return iosHold(
      Opacity(
        opacity: disabled ? 0.55 : 1,
        child: Semantics(
          button: true,
          selected: selected,
          label: title,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : onTap,
              borderRadius: BorderRadius.circular(20),
              child: Ink(
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primary.withValues(alpha: 0.07)
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: borderColor,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              softWrap: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (trailing != null)
                        trailing!
                      else if (selected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: theme.colorScheme.primary,
                        )
                      else if (disabled)
                        TagChip('敬请期待')
                      else
                        Icon(
                          Icons.circle_outlined,
                          color: theme.colorScheme.outlineVariant,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      radius: 20,
      card: true,
    );
  }
}
