class ParsedExpense {
  final String? title;
  final double? amount;
  final String? currency;
  final List<String> participantNames;
  final String? payerName;

  const ParsedExpense({
    this.title,
    this.amount,
    this.currency,
    this.participantNames = const [],
    this.payerName,
  });

  bool get isValid => amount != null && amount! > 0;
}

class NlpExpenseParser {
  static final _amountPattern = RegExp(
    r'(\d+(?:\.\d+)?)\s*(?:birr|br|etb)?',
    caseSensitive: false,
  );

  static final _paidPattern = RegExp(
    r'(?:i\s+)?paid|spent|bought',
    caseSensitive: false,
  );

  static final _forPattern = RegExp(
    r'for\s+(?:me\s+and\s+)?(.+?)(?:\.|$)',
    caseSensitive: false,
  );

  static final _titlePatterns = [
    RegExp(r'(?:for|on)\s+(\w+(?:\s+\w+)?)\s+(?:for|with)', caseSensitive: false),
    RegExp(r'(?:paid|spent)\s+\d+\s+(?:birr\s+)?(?:for\s+)?(\w+)', caseSensitive: false),
  ];

  ParsedExpense parse(String input) {
    final normalized = input.trim().toLowerCase();

    // Extract amount
    double? amount;
    final amountMatch = _amountPattern.firstMatch(normalized);
    if (amountMatch != null) {
      amount = double.tryParse(amountMatch.group(1)!);
    }

    // Detect currency
    String currency = 'ETB';
    if (normalized.contains('dollar') || normalized.contains('\$') || normalized.contains('usd')) {
      currency = 'USD';
    }

    // Determine if current user paid
    String? payerName;
    if (_paidPattern.hasMatch(normalized)) {
      payerName = 'me';
    }

    // Extract participant names
    final participantNames = <String>[];
    final forMatch = _forPattern.firstMatch(normalized);
    if (forMatch != null) {
      final names = forMatch.group(1)!;
      final parts = names.split(RegExp(r'\s*(?:,|and)\s*'));
      for (final part in parts) {
        final name = part.trim();
        if (name.isNotEmpty && name != 'me') {
          participantNames.add(_capitalize(name));
        }
      }
    } else {
      // Try to find names after "with"
      final withMatch = RegExp(r'with\s+(.+?)(?:\.|$)', caseSensitive: false)
          .firstMatch(normalized);
      if (withMatch != null) {
        final names = withMatch.group(1)!;
        final parts = names.split(RegExp(r'\s*(?:,|and)\s*'));
        for (final part in parts) {
          final name = part.trim();
          if (name.isNotEmpty && name != 'me') {
            participantNames.add(_capitalize(name));
          }
        }
      }
    }

    // Extract title/description
    String? title;
    for (final pattern in _titlePatterns) {
      final match = pattern.firstMatch(normalized);
      if (match != null) {
        title = _capitalize(match.group(1)!);
        break;
      }
    }
    title ??= _extractTitle(normalized);

    return ParsedExpense(
      title: title,
      amount: amount,
      currency: currency,
      participantNames: participantNames,
      payerName: payerName,
    );
  }

  String? _extractTitle(String input) {
    // Try common expense words
    final expenseWords = [
      'lunch', 'dinner', 'breakfast', 'coffee', 'taxi', 'uber',
      'groceries', 'drinks', 'movie', 'gas', 'fuel', 'rent',
      'pizza', 'food', 'bill', 'ticket', 'shopping',
    ];

    for (final word in expenseWords) {
      if (input.contains(word)) {
        return _capitalize(word);
      }
    }
    return null;
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
