import 'package:intl/intl.dart';

class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _rupiahFmt = NumberFormat.decimalPattern('id_ID');

  static String rupiah(int amount, {bool showSign = false}) {
    final absFormatted = 'Rp ${_rupiahFmt.format(amount.abs())}';
    if (!showSign) {
      return amount < 0 ? '-$absFormatted' : absFormatted;
    }
    if (amount > 0) return '+$absFormatted';
    if (amount < 0) return '-$absFormatted';
    return absFormatted;
  }

  static String compactRupiah(int amount) {
    final absVal = amount.abs();
    final prefix = amount < 0 ? '-' : '';
    if (absVal >= 1000000000) {
      return '${prefix}Rp ${(absVal / 1000000000).toStringAsFixed(1)}M';
    }
    if (absVal >= 1000000) {
      return '${prefix}Rp ${(absVal / 1000000).toStringAsFixed(1)}jt';
    }
    if (absVal >= 1000) {
      return '${prefix}Rp ${(absVal / 1000).toStringAsFixed(0)}rb';
    }
    return '${prefix}Rp $absVal';
  }
}

class DateFormatter {
  const DateFormatter._();

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String monthYear(DateTime d) => '${_monthsFull[d.month - 1]} ${d.year}';

  static String shortDate(DateTime d) =>
      '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';

  static String dayHeader(DateTime d, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari Ini';
    if (diff == 1) return 'Kemarin';
    return shortDate(d);
  }
}

/// Evaluator kalkulator sederhana untuk Numpad Input Cepat (+, -, *, /).
class CalculatorEvaluator {
  const CalculatorEvaluator._();

  static int evaluate(String expression) {
    final cleaned = expression.replaceAll(RegExp(r'[^0-9+\-*/]'), '');
    if (cleaned.isEmpty) return 0;

    // Trim trailing operator if user hasn't finished typing second operand
    final trimmed = cleaned.replaceFirst(RegExp(r'[+\-*/]+$'), '');
    if (trimmed.isEmpty) return 0;

    // Tokenize numbers and operators
    final tokens = <String>[];
    final buffer = StringBuffer();
    for (int i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if ('+-*/'.contains(ch)) {
        if (buffer.isEmpty && ch == '-' && tokens.isEmpty) {
          buffer.write(ch);
        } else {
          if (buffer.isNotEmpty) {
            tokens.add(buffer.toString());
            buffer.clear();
          }
          tokens.add(ch);
        }
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    if (tokens.isEmpty) return 0;

    // Pass 1: * and /
    final pass1 = <dynamic>[];
    int i = 0;
    while (i < tokens.length) {
      final token = tokens[i];
      if ((token == '*' || token == '/') &&
          pass1.isNotEmpty &&
          i + 1 < tokens.length) {
        final left = (pass1.removeLast() as num).toDouble();
        final right = double.tryParse(tokens[i + 1]) ?? 0;
        final res = token == '*'
            ? left * right
            : (right == 0 ? 0.0 : left / right);
        pass1.add(res);
        i += 2;
      } else {
        final parsed = double.tryParse(token);
        pass1.add(parsed ?? token);
        i++;
      }
    }

    // Pass 2: + and -
    double total = (pass1.first is num) ? (pass1.first as num).toDouble() : 0;
    int j = 1;
    while (j + 1 < pass1.length) {
      final op = pass1[j];
      final rhs = (pass1[j + 1] is num) ? (pass1[j + 1] as num).toDouble() : 0;
      if (op == '+') total += rhs;
      if (op == '-') total -= rhs;
      j += 2;
    }

    final rounded = total.round();
    return rounded < 0 ? 0 : rounded;
  }

  static bool hasOperator(String expr) {
    if (expr.length <= 1) return false;
    return RegExp(r'[+\-*/]').hasMatch(expr.substring(1));
  }
}
