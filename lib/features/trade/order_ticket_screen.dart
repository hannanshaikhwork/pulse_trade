import 'package:flutter/material.dart';
import '../../app/app_scope.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/money/money.dart';
import '../../data/models/order_record.dart';
import '../../data/models/stock_quote.dart';
import '../shared/widgets/pnl_badge.dart';
import '../shared/widgets/price_flash_text.dart';
import 'order_confirmation_screen.dart';

/// Simulated market Buy / Sell order ticket with real-time LTP & validation.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.initialSymbol,
    this.initialSide = OrderSide.buy,
    this.onNavigateToHoldings,
  });

  final String initialSymbol;
  final OrderSide initialSide;
  final VoidCallback? onNavigateToHoldings;

  static Future<void> open(
    BuildContext context, {
    required String symbol,
    OrderSide initialSide = OrderSide.buy,
    VoidCallback? onNavigateToHoldings,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderTicketScreen(
          initialSymbol: symbol,
          initialSide: initialSide,
          onNavigateToHoldings: onNavigateToHoldings,
        ),
      ),
    );
  }

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late String _symbol;
  late OrderSide _side;
  late final TextEditingController _qtyController;
  String? _submissionError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _symbol = StockCatalog.containsSymbol(widget.initialSymbol)
        ? widget.initialSymbol
        : StockCatalog.symbols.first;
    _side = widget.initialSide;
    _qtyController = TextEditingController(text: '1');
    _qtyController.addListener(_onQtyChanged);
  }

  void _onQtyChanged() {
    if (_submissionError != null) {
      setState(() {
        _submissionError = null;
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _qtyController.removeListener(_onQtyChanged);
    _qtyController.dispose();
    super.dispose();
  }

  void _setQuantity(int qty) {
    _qtyController.text = qty.toString();
    _qtyController.selection = TextSelection.collapsed(
      offset: _qtyController.text.length,
    );
  }

  Future<void> _submitOrder(int quantity) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _submissionError = null;
    });

    final orderService = AppScope.read(context).orderService;
    final result = await orderService.submitOrder(
      symbol: _symbol,
      side: _side,
      quantity: quantity,
    );

    if (!mounted) return;

    if (!result.isSuccess) {
      setState(() {
        _submitting = false;
        _submissionError = result.errorMessage ?? 'Order rejected.';
      });
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationScreen(
          order: result.order!,
          updatedBalance: result.updatedBalance!,
          onViewHoldings: widget.onNavigateToHoldings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final feed = services.marketFeed;
    final portfolio = services.portfolioStore;
    final orderService = services.orderService;
    final stock = StockCatalog.bySymbol(_symbol);
    final isBuy = _side == OrderSide.buy;
    final sideColor = isBuy ? AppColors.gain : AppColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Ticket'),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<StockQuote>(
          valueListenable: feed.quoteListenable(_symbol),
          builder: (context, quote, _) {
            return ListenableBuilder(
              listenable: portfolio,
              builder: (context, _) {
                final heldQty = portfolio.heldQuantity(_symbol);
                final availableBalance = portfolio.walletBalance;
                final validation = orderService.validateDraft(
                  symbol: _symbol,
                  side: _side,
                  quantityText: _qtyController.text,
                  ltp: quote.ltp,
                );
                final effectiveError =
                    _submissionError ?? validation.errorMessage;
                final maxAffordable = quote.ltp.paise > 0
                    ? (availableBalance.paise ~/ quote.ltp.paise)
                    : 0;

                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Instrument & Live Price Header
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: _symbol,
                                          isDense: true,
                                          dropdownColor: AppColors.surfaceElevated,
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                          items: StockCatalog.symbols
                                              .map(
                                                (sym) => DropdownMenuItem(
                                                  value: sym,
                                                  child: Text(sym),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (next) {
                                            if (next != null && next != _symbol) {
                                              setState(() {
                                                _symbol = next;
                                                _submissionError = null;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                    PriceFlashBadge(
                                      quote: quote,
                                      textStyle: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${stock.companyName} · ${stock.sector}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ChangePill(
                                      basisPoints: quote.changeBasisPoints,
                                      moneyDelta: quote.change,
                                      compact: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Side Toggle (BUY / SELL)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _SideButton(
                                    label: 'BUY',
                                    selected: isBuy,
                                    activeColor: AppColors.gain,
                                    onTap: () {
                                      setState(() {
                                        _side = OrderSide.buy;
                                        _submissionError = null;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _SideButton(
                                    label: 'SELL',
                                    selected: !isBuy,
                                    activeColor: AppColors.loss,
                                    onTap: () {
                                      setState(() {
                                        _side = OrderSide.sell;
                                        _submissionError = null;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Order Parameters Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Quantity (Shares)',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      isBuy
                                          ? 'Max affordable: $maxAffordable'
                                          : 'Held: $heldQty shares',
                                      style: AppTheme.tabular(
                                        const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  key: const ValueKey('order_qty_field'),
                                  controller: _qtyController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    signed: true,
                                    decimal: true,
                                  ),
                                  style: AppTheme.tabular(
                                    const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Enter whole shares',
                                    errorText: effectiveError,
                                    errorMaxLines: 2,
                                    suffixText: 'MARKET',
                                    suffixStyle: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: isBuy
                                      ? [
                                          for (final preset in [1, 5, 10, 25, 50])
                                            _QtyChip(
                                              label: '+$preset',
                                              onTap: () => _setQuantity(preset),
                                            ),
                                          if (maxAffordable > 0)
                                            _QtyChip(
                                              label: 'MAX ($maxAffordable)',
                                              onTap: () =>
                                                  _setQuantity(maxAffordable),
                                            ),
                                        ]
                                      : [
                                          for (final preset in [1, 5, 10])
                                            if (heldQty >= preset)
                                              _QtyChip(
                                                label: '$preset',
                                                onTap: () =>
                                                    _setQuantity(preset),
                                              ),
                                          if (heldQty >= 2)
                                            _QtyChip(
                                              label: '50% (${heldQty ~/ 2})',
                                              onTap: () =>
                                                  _setQuantity(heldQty ~/ 2),
                                            ),
                                          if (heldQty > 0)
                                            _QtyChip(
                                              label: 'ALL ($heldQty)',
                                              onTap: () =>
                                                  _setQuantity(heldQty),
                                            ),
                                        ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Live Projected Summary
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: 'Live Market Price (LTP)',
                                  value: quote.ltp.format(),
                                ),
                                const SizedBox(height: 10),
                                _SummaryRow(
                                  label: isBuy
                                      ? 'Estimated Order Value'
                                      : 'Estimated Proceeds',
                                  value: validation.quantity != null
                                      ? validation.projectedValue.format()
                                      : Money.zero.format(),
                                  bold: true,
                                  valueColor: validation.isValid
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                                const Divider(height: 22),
                                _SummaryRow(
                                  label: 'Available Wallet Balance',
                                  value: availableBalance.format(),
                                ),
                                if (validation.isValid &&
                                    validation.quantity != null) ...[
                                  const SizedBox(height: 8),
                                  _SummaryRow(
                                    label: 'Balance After Order',
                                    value: (isBuy
                                            ? availableBalance -
                                                validation.projectedValue
                                            : availableBalance +
                                                validation.projectedValue)
                                        .format(),
                                    valueColor: AppColors.textSecondary,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Submit Button
                          FilledButton(
                            key: const ValueKey('submit_order_button'),
                            onPressed: (validation.isValid &&
                                    validation.quantity != null &&
                                    !_submitting)
                                ? () => _submitOrder(validation.quantity!)
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: sideColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppColors.surfaceElevated,
                              disabledForegroundColor: AppColors.textMuted,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isBuy
                                        ? 'PLACE BUY ORDER · $_symbol'
                                        : 'PLACE SELL ORDER · $_symbol',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? activeColor : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: selected ? activeColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _QtyChip extends StatelessWidget {
  const _QtyChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(
        label,
        style: AppTheme.tabular(
          const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      backgroundColor: AppColors.surfaceElevated,
      side: const BorderSide(color: AppColors.border),
      onPressed: onTap,
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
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
                fontSize: bold ? 16 : 13.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
