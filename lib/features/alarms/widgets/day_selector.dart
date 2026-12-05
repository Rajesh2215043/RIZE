import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';

class DaySelector extends StatelessWidget {
  final List<int> selectedDays;
  final ValueChanged<List<int>> onChanged;
  final bool showQuickChips;

  const DaySelector({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.showQuickChips = false,
  });

  // Sunday-first ordering matching the clean circular row in reference screenshot
  static const _days = [
    (7, 'S'),
    (1, 'M'),
    (2, 'T'),
    (3, 'W'),
    (4, 'T'),
    (5, 'F'),
    (6, 'S'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _days.map((entry) {
            final dayNum = entry.$1;
            final label = entry.$2;
            final isSelected = selectedDays.contains(dayNum);

            return GestureDetector(
              onTap: () {
                final next = [...selectedDays];
                if (isSelected) {
                  next.remove(dayNum);
                } else {
                  next.add(dayNum);
                }
                next.sort();
                onChanged(next);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? scheme.primary.withValues(alpha: 0.14)
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? scheme.primary : scheme.outline,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? scheme.primary
                        : RizeColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (showQuickChips) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                label: const Text('Once'),
                onPressed: () => onChanged(const []),
              ),
              ActionChip(
                label: const Text('Weekdays'),
                onPressed: () => onChanged(const [1, 2, 3, 4, 5]),
              ),
              ActionChip(
                label: const Text('Weekends'),
                onPressed: () => onChanged(const [6, 7]),
              ),
              ActionChip(
                label: const Text('Every Day'),
                onPressed: () => onChanged(const [1, 2, 3, 4, 5, 6, 7]),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
