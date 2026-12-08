import 'package:flutter/material.dart';
import '../../../app/app_scope.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/stock_catalog.dart';

/// Debug / simulator panel for adjusting the mock market-data feed tick rate.
class FeedSettingsSheet extends StatelessWidget {
  const FeedSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const FeedSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final feed = services.marketFeed;
    final portfolio = services.portfolioStore;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.speed, color: AppColors.accent, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Market Feed Simulator',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: feed.isPaused,
                  builder: (context, paused, _) {
                    return OutlinedButton.icon(
                      onPressed: feed.togglePaused,
                      icon: Icon(
                        paused ? Icons.play_arrow : Icons.pause,
                        size: 18,
                      ),
                      label: Text(paused ? 'Resume' : 'Pause'),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<double>(
              valueListenable: feed.ticksPerSecondPerStock,
              builder: (context, rate, _) {
                final totalRate = (rate * StockCatalog.all.length).round();
                final isStress = rate >= 5.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${rate.toStringAsFixed(1)} ticks/sec per stock',
                          style: AppTheme.tabular(
                            const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (isStress
                                    ? AppColors.warning
                                    : AppColors.gain)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$totalRate ticks/sec overall${isStress ? ' · STRESS' : ''}',
                            style: AppTheme.tabular(
                              TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isStress
                                    ? AppColors.warning
                                    : AppColors.gain,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: rate,
                      min: 0.5,
                      max: 20.0,
                      divisions: 39,
                      label: '${rate.toStringAsFixed(1)}/s',
                      onChanged: feed.setTicksPerSecondPerStock,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PresetChip(
                          label: 'Slow (0.5x)',
                          rate: 0.5,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(0.5),
                        ),
                        _PresetChip(
                          label: 'Normal (1.5x)',
                          rate: 1.5,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(1.5),
                        ),
                        _PresetChip(
                          label: 'Fast (3x)',
                          rate: 3.0,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(3.0),
                        ),
                        _PresetChip(
                          label: 'Stress (5x · 50/s)',
                          rate: 5.0,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(5.0),
                        ),
                        _PresetChip(
                          label: 'Heavy (10x · 100/s)',
                          rate: 10.0,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(10.0),
                        ),
                        _PresetChip(
                          label: 'Max (20x · 200/s)',
                          rate: 20.0,
                          activeRate: rate,
                          onTap: () => feed.setTicksPerSecondPerStock(20.0),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: feed.totalTicks,
                  builder: (context, count, _) {
                    return Text(
                      'Total ticks emitted: $count',
                      style: AppTheme.tabular(
                        const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
                TextButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset Demo Portfolio?'),
                        content: const Text(
                          'This restores wallet balance to ₹5,00,000.00 and clears holdings and order history.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await portfolio.resetPortfolio();
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Demo portfolio reset to ₹5,00,000.00'),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('Reset Wallet'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.rate,
    required this.activeRate,
    required this.onTap,
  });

  final String label;
  final double rate;
  final double activeRate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = (rate - activeRate).abs() < 0.05;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: selected ? AppColors.accent : AppColors.textSecondary,
      ),
      selectedColor: AppColors.accent.withValues(alpha: 0.16),
      backgroundColor: AppColors.surfaceElevated,
      side: BorderSide(
        color: selected ? AppColors.accent : AppColors.border,
      ),
    );
  }
}
