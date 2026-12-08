import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/money/money.dart';
import '../../../data/models/portfolio_summary.dart';

/// Live portfolio aggregate card showing total invested, current value, and P&L.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolioStore;

    return ValueListenableBuilder<PortfolioSummary>(
      valueListenable: portfolio.summaryNotifier,
      builder: (context, summary, _) {
        final pnlColor = AppTheme.directionalColor(summary.totalPnl.paise);
        final pctText = Money.formatBasisPoints(summary.totalPnlBasisPoints);

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF152033),
                Color(0xFF0F172A),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL P&L',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: pnlColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      pctText,
                      style: AppTheme.tabular(
                        TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pnlColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                summary.totalPnl.format(showPlus: true),
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: pnlColor,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricColumn(
                      label: 'Invested',
                      value: summary.totalInvested.format(),
                    ),
                  ),
                  Expanded(
                    child: _MetricColumn(
                      label: 'Current Value',
                      value: summary.totalCurrentValue.format(),
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTheme.tabular(
            const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
