import 'package:intl/intl.dart';
void main() {
  final f = NumberFormat('#,###.##', 'ar_EG');
  for (final n in [7580, 7360, 3924, 5272, 4338, 5679]) {
    final s = f.format(n);
    print('$n -> "$s" units: ${s.codeUnits.map((c) => c.toRadixString(16)).join(' ')}');
  }
}
