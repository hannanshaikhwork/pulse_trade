import 'package:flutter/material.dart';
import '../../../data/models/stock_quote.dart';
import '../../../app/theme/app_theme.dart';

/// Displays a live LTP with a brief directional green/red background flash
/// whenever [quote.tickSequence] increments.
class PriceFlashBadge extends StatefulWidget {
  const PriceFlashBadge({
    super.key,
    required this.quote,
    this.textStyle,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.showDirectionArrow = true,
  });

  final StockQuote quote;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry padding;
  final bool showDirectionArrow;

  @override
  State<PriceFlashBadge> createState() => _PriceFlashBadgeState();
}

class _PriceFlashBadgeState extends State<PriceFlashBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  TickDirection _flashDirection = TickDirection.flat;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant PriceFlashBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quote.tickSequence != oldWidget.quote.tickSequence &&
        widget.quote.lastTickDirection != TickDirection.flat) {
      _flashDirection = widget.quote.lastTickDirection;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final dayColor = quote.change.isZero
        ? AppColors.textPrimary
        : (quote.isGainFromClose ? AppColors.gainBright : AppColors.lossBright);

    final baseStyle = AppTheme.tabular(
      widget.textStyle ??
          const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final intensity = _controller.isAnimating
            ? (1.0 - Curves.easeOut.transform(_controller.value))
            : 0.0;
        Color bgColor = Colors.transparent;
        if (intensity > 0.01) {
          final flashBase = _flashDirection == TickDirection.up
              ? AppColors.gain
              : AppColors.loss;
          bgColor = flashBase.withValues(alpha: 0.28 * intensity);
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: widget.padding,
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showDirectionArrow &&
              quote.lastTickDirection != TickDirection.flat) ...[
            Icon(
              quote.lastTickDirection == TickDirection.up
                  ? Icons.arrow_drop_up
                  : Icons.arrow_drop_down,
              size: 16,
              color: quote.lastTickDirection == TickDirection.up
                  ? AppColors.gain
                  : AppColors.loss,
            ),
          ],
          Text(
            quote.ltp.format(),
            style: baseStyle.copyWith(color: dayColor),
          ),
        ],
      ),
    );
  }
}
