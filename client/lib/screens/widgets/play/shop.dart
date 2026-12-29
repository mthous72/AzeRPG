import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart' show ShopView, buyPrice, moneyEntries;

String _money(int copper) =>
    copper == 0 ? '0 GP' : moneyEntries(copper).join(', ');

/// The shop (#1344): listed items to buy, and what of the character's own it
/// buys back. [onTrade] returns why a trade was not done, or null.
class ShopDialog extends StatefulWidget {
  const ShopDialog({super.key, required this.shop, required this.onTrade});

  /// The shop as it is now, read again after each trade.
  final ShopView? Function() shop;
  final Future<String?> Function({String? buy, String? sell}) onTrade;

  @override
  State<ShopDialog> createState() => _ShopDialogState();
}

class _ShopDialogState extends State<ShopDialog> {
  var _search = '';
  String? _problem;
  var _busy = false;

  Future<void> _trade({String? buy, String? sell}) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final problem = await widget.onTrade(buy: buy, sell: sell);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shop = widget.shop();
    final wanted = _search.trim().toLowerCase();
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return AlertDialog(
      title: Text(
        shop == null ? 'Shop' : 'Shop, you have ${_money(shop.purse)}',
      ),
      content: SizedBox(
        width: 420,
        child: shop == null
            ? const Text('The shop is closed.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const Key('shop-search'),
                    decoration: const InputDecoration(
                      labelText: 'Search',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _search = value),
                  ),
                  if (_problem case final problem?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        problem,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        if (shop.sales.isNotEmpty) heading('Sell'),
                        for (final sale in shop.sales)
                          if (sale.name.toLowerCase().contains(wanted))
                            ListTile(
                              key: Key('sell-${sale.name}'),
                              dense: true,
                              title: Text(
                                sale.quantity > 1
                                    ? '${sale.name} (x${sale.quantity})'
                                    : sale.name,
                              ),
                              trailing: TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => _trade(sell: sale.name),
                                child: Text('Sell for ${_money(sale.copper)}'),
                              ),
                            ),
                        heading('Buy'),
                        for (final item in shop.stock)
                          if (item.name.toLowerCase().contains(wanted))
                            ListTile(
                              key: Key('buy-${item.key}'),
                              dense: true,
                              title: Text(item.name),
                              trailing: TextButton(
                                onPressed: _busy || buyPrice(item) > shop.purse
                                    ? null
                                    : () => _trade(buy: item.key),
                                child: Text(
                                  'Buy for ${_money(buyPrice(item))}',
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
