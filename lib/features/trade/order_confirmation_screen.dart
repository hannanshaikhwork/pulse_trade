import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../data/models/order_record.dart';

/// Receipt screen shown immediately after a simulated market order executes.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
    required this.updatedBalance,
    this.onViewHoldings,
  });

  final OrderRecord order;
  final Money updatedBalance;
  final VoidCallback? onViewHoldings;

  @override
  Widget build(BuildContext context) {
    final stock = StockCatalog.bySymbol(order.symbol);
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppColors.gain : AppColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Executed'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: sideColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sideColor.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 32,
                            color: sideColor,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: sideColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'MARKET ${isBuy ? 'BUY' : 'SELL'} FILLED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: sideColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${order.quantity} × ${order.symbol}',
                          style: AppTheme.tabular(
                            const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stock.companyName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Divider(),
                        const SizedBox(height: 12),
                        _ReceiptRow(
                          label: 'Execution Price (LTP)',
                          value: order.executionPrice.format(),
                        ),
                        const SizedBox(height: 10),
                        _ReceiptRow(
                          label: 'Quantity',
                          value: '${order.quantity} shares',
                        ),
                        const SizedBox(height: 10),
                        _ReceiptRow(
                          label: isBuy ? 'Total Debited' : 'Total Credited',
                          value: order.totalValue.format(),
                          valueColor: sideColor,
                          bold: true,
                        ),
                        const SizedBox(height: 10),
                        _ReceiptRow(
                          label: 'Available Balance',
                          value: updatedBalance.format(),
                        ),
                        const SizedBox(height: 10),
                        _ReceiptRow(
                          label: 'Order ID',
                          value: order.id,
                          subtle: true,
                        ),
                        const SizedBox(height: 10),
                        _ReceiptRow(
                          label: 'Timestamp',
                          value: _formatTime(order.executedAt),
                          subtle: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (onViewHoldings != null) ...[
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onViewHoldings!();
                      },
                      icon: const Icon(Icons.pie_chart_outline),
                      label: const Text('View Holdings'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
    this.subtle = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: subtle ? AppColors.textMuted : AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabular(
              TextStyle(
                fontSize: bold ? 15 : 13.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor ??
                    (subtle ? AppColors.textSecondary : AppColors.textPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
