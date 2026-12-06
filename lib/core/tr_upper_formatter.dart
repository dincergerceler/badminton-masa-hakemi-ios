import 'package:flutter/services.dart';
import 'badminton_core.dart';

/// Tum metin kutularinda yazilanlari Turkce kurallarina gore BUYUK HARFE cevirir (i -> İ, ı -> I).
/// iOS sesli dikte (composing) sirasinda kelime veya ad-soyad bitmeden kesilmesini onlemek
/// icin aktif birlestirme bitene kadar metne mudahale etmez.
class TrUpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final upper = trUpper(newValue.text);
    if (upper == newValue.text) return newValue;
    return newValue.copyWith(
      text: upper,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

/// Yeni olusturulacak sayfa ve formlarda da otomatik BUYUK HARF kuralini standartlastirmak icin yardimci.
List<TextInputFormatter> kTrUpperFormatters = <TextInputFormatter>[
  TrUpperCaseFormatter(),
];
