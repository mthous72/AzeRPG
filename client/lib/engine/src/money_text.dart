/// The money a turn's own words name (#1275), so that the app, not the model,
/// decides which coin a change is in.
///
/// [moneyNamed] finds amounts such as `five silver`, `2 copper pieces` or
/// `12 gp`. [statedPayment] and [statedReceipt] read what the player's action
/// states plainly that they pay or are given: the app keeps that amount,
/// whatever the model records.
library;

import 'inventory.dart';

/// An amount of one coin that a text names.
typedef Money = ({int amount, Coin coin});

const _ones = {
  'a': 1,
  'an': 1,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
};

const _tens = {
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
};

/// Words that may follow a coin's bare name when it means money. Before any
/// other word it describes something, as in `a silver dagger`.
const _after =
    'a|an|and|apiece|as|at|back|before|but|down|each|for|from|he|her|his|in|'
    'into|is|it|of|off|on|onto|or|out|over|per|she|so|that|the|their|then|'
    'they|to|up|upfront|was|which|while|with';

final _number =
    r'\d{1,6}|(?:'
    '${_tens.keys.join('|')}'
    r')(?:[- ](?:one|two|three|four|five|six|seven|eight|nine))?|'
    'a dozen|a hundred|one hundred|'
    '${(_ones.keys.toList()..sort((a, b) => b.length - a.length)).join('|')}';

// `five silver pieces`, `5 silvers`, `five silver.`, `5 sp`.
final _amount = RegExp(
  r'(?<![\w.,-])('
  '$_number'
  r')\s+(?:(copper|silver|electrum|gold|platinum)'
  r'(?:s(?![\w-])|\s+(?:pieces?|coins?)(?![\w-])|'
  r'(?![\w-])(?=\s*(?:$|[^\w\s-]|(?:'
  '$_after'
  r')(?![\w-]))))|(cp|sp|ep|gp|pp)(?![\w-]))',
  caseSensitive: false,
);

int? _count(String words) {
  final text = words.toLowerCase();
  final digits = int.tryParse(text);
  if (digits != null) return digits;
  if (text == 'a dozen') return 12;
  if (text == 'a hundred' || text == 'one hundred') return 100;
  final parts = text.split(RegExp('[- ]'));
  if (_tens[parts.first] case final ten?) {
    return ten + (parts.length > 1 ? _ones[parts.last] ?? 0 : 0);
  }
  return _ones[text];
}

/// The amounts of money [text] names, in order.
List<Money> moneyNamed(String text) => [
  for (final match in _amount.allMatches(text))
    if ((_count(match.group(1)!), coinNamed(match.group(2) ?? match.group(3)))
        case (final amount?, final coin?) when amount > 0)
      (amount: amount, coin: coin),
];

/// The coin of a change of [amount] that the model gave as [given], or null
/// for none, on a turn whose words named [named]. The words win: a coin they
/// give this amount, or the only coin they name when the model gave none.
Coin coinFor(int amount, Coin? given, List<Money> named) {
  final fallback = given ?? coinNamed(null)!;
  final same = {
    for (final money in named)
      if (money.amount == amount.abs()) money.coin,
  };
  if (same.contains(given)) return fallback;
  if (same.length == 1) return same.single;
  if (given == null) {
    final all = {for (final money in named) money.coin};
    if (all.length == 1) return all.single;
  }
  return fallback;
}

// `I pay`, `I then buy`, or `and pay` in a sentence that begins with `I`.
final _paying = RegExp(
  r'\bI\s+(?:(?:then|also|quickly|quietly|gladly)\s+)?'
  r'(?:pay|buy|purchase|tip|hand|give|toss|drop|slip|spend)\b|'
  r'^\s*I\b.*\b(?:and|then)\s+(?:pay|buy)\b',
  caseSensitive: false,
);

// `I pocket`, `I receive`, or money put `into my hand`.
final _receiving = RegExp(
  r'\bI\s+(?:(?:then|also|quickly|quietly|gladly)\s+)?(?:pocket|receive)\b|'
  r'\binto my (?:hand|palm)\b',
  caseSensitive: false,
);

// Words that make money something other than moved.
final _unsure = RegExp(
  r"\?|n't\b|\b(?:if|not|no|never|refuse|refusing|offer|offering|unless|"
  r'instead|without|pretend|would|could|might)\b',
  caseSensitive: false,
);

/// What the player's [action] states plainly that they pay, in copper pieces,
/// or null when it states no payment or is unclear about it.
int? statedPayment(String action) =>
    _stated(action, (sentence) => _paying.hasMatch(sentence));

/// What the player's [action] states plainly that they are given, in copper
/// pieces, or null.
int? statedReceipt(String action) => _stated(
  action,
  (sentence) => _receiving.hasMatch(sentence) && !_paying.hasMatch(sentence),
);

int? _stated(String action, bool Function(String sentence) says) {
  var copper = 0;
  for (final sentence in action.split(RegExp(r'(?<=[.!?])\s+'))) {
    if (!says(sentence) || _unsure.hasMatch(sentence)) continue;
    final named = moneyNamed(sentence);
    // The same coin twice is two prices, not one sum.
    if ({for (final money in named) money.coin}.length != named.length) {
      continue;
    }
    for (final money in named) {
      copper += money.amount * money.coin.copper;
    }
  }
  return copper > 0 ? copper : null;
}
