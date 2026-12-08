import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/money/money.dart';

/// Compact directional pill displaying percentage or monetary change.
class ChangePill extends StatelessWidget {
  const ChangePill({
    super.key,
    required this.basisPoints,
    this.moneyDelta,
    this.compact = false,
  });

  final int basisPoints;
  final Money? moneyDelta;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.directionalColor(
      moneyDelta != null ? moneyDelta!.paise : basisPoints,
    );
    final pctText = Money.formatBasisPoints(basisPoints);
    final label = moneyDelta == null
        ? pctText
        : '${moneyDelta!.format(showPlus: true)} ($pctText)';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 0.8),
      ),
      child: Text(
        label,
        style: AppTheme.tabular(
          TextStyle(
            fontSize: compact ? 11.5 : 12.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
