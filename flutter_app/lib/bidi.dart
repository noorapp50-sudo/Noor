import 'package:flutter/material.dart';

/// Arabic-Indic digits laid out one glyph per run, left to right.
///
/// Flutter lays a run of Arabic-Indic digits right-to-left inside an RTL
/// paragraph, so '٢٤' came out as '٤٢' and 21/22/24/18 read 12/22/42/81 on the
/// zakat screen. Arabic writes numbers most-significant digit first, on the
/// left, so each digit gets its own Text in an LTR Row.
Widget arDigitsRuns(String digits, {TextStyle? style}) => Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final ch in digits.split('')) Text(ch, style: style),
        ],
      ),
    );
