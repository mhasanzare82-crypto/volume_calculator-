enum CalculationKind { percentageOfB, percentOfB, increaseByPercent, decreaseByPercent, liquidationDistance, liquidationLeverage }

class CalculationDefinition {
  final CalculationKind kind;
  final String title;
  final String help;
  final String resultLabel;
  const CalculationDefinition(this.kind, this.title, this.help, this.resultLabel);

  static const all = <CalculationDefinition>[
    CalculationDefinition(CalculationKind.percentageOfB, 'آ چند درصد از ب است؟', 'عدد آ را در کادر آ و عدد ب را در کادر ب وارد کنید. نتیجه از تقسیم آ بر ب و ضرب در ۱۰۰ به دست می‌آید.', 'درصد آ از ب'),
    CalculationDefinition(CalculationKind.percentOfB, 'آ درصد از ب چقدر می‌شود؟', 'در کادر آ درصد موردنظر و در کادر ب مقدار پایه را وارد کنید.', 'مقدار محاسبه‌شده'),
    CalculationDefinition(CalculationKind.increaseByPercent, 'آ + ب درصد تغییر چقدر می‌شود؟', 'آ مقدار اولیه و ب درصد افزایش است.', 'مقدار پس از افزایش'),
    CalculationDefinition(CalculationKind.decreaseByPercent, 'آ - ب درصد تغییر چقدر می‌شود؟', 'آ مقدار اولیه و ب درصد کاهش است.', 'مقدار پس از کاهش'),
    CalculationDefinition(CalculationKind.liquidationDistance, 'اهرم آ چقدر تا لیکویید شدن فاصله دارد؟', 'اهرم را در کادر آ وارد کنید. کادر ب فاصله تقریبی تا لیکوییدیشن را بر اساس فرمول ۸۴ تقسیم بر اهرم نمایش می‌دهد. نقاط مرجع: ۲۱۰x برابر ۰٫۴٪، ۱۰۵x برابر ۰٫۸٪ و ۵۲٫۵x برابر ۱٫۶٪. این محاسبه تخمینی است و شرایط واقعی صرافی، کارمزد، فاندینگ و نوع مارجین را لحاظ نمی‌کند.', 'فاصله تقریبی تا لیکویید شدن'),
    CalculationDefinition(CalculationKind.liquidationLeverage, 'آ درصد تغییر با چه اهرمی لیکویید می‌شود؟', 'درصد فاصله قیمت تا لیکوییدیشن را در کادر آ وارد کنید. کادر ب اهرم متناظر را بر اساس فرمول ۸۴ تقسیم بر درصد فاصله نمایش می‌دهد. این محاسبه تخمینی است و شرایط واقعی صرافی، کارمزد، فاندینگ و نوع مارجین را لحاظ نمی‌کند.', 'اهرم تقریبی'),
  ];

  double calculate(double a, double b) {
    switch (kind) {
      case CalculationKind.percentageOfB:
        if (b == 0) throw const CalculationInputException('عدد ب نمی‌تواند صفر باشد.');
        return a / b * 100;
      case CalculationKind.percentOfB:
        return b * a / 100;
      case CalculationKind.increaseByPercent:
        return a * (1 + b / 100);
      case CalculationKind.decreaseByPercent:
        return a * (1 - b / 100);
      case CalculationKind.liquidationDistance:
        if (!a.isFinite || a <= 0) throw const CalculationInputException('اهرم باید بزرگ‌تر از صفر باشد.');
        return 84 / a;
      case CalculationKind.liquidationLeverage:
        if (!a.isFinite || a <= 0) throw const CalculationInputException('درصد فاصله باید بزرگ‌تر از صفر باشد.');
        return 84 / a;
    }
  }
}

class CalculationInputException implements Exception {
  final String message;
  const CalculationInputException(this.message);
}

String normalizeCalculationDigits(String value) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var result = value;
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
  }
  return result.replaceAll('٫', '.').replaceAll(',', '.').trim();
}

String persianCalculationDigits(String value) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return value.replaceAllMapped(RegExp(r'[0-9]'), (m) => digits[int.parse(m[0]!)]); 
}

String formatCalculationResult(double value) {
  if (!value.isFinite) return 'نامعتبر';
  final precision = value.abs() >= 1 ? 4 : 8;
  var text = value.toStringAsFixed(precision);
  text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  final parts = text.split('.');
  final grouped = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return persianCalculationDigits(parts.length > 1 ? '${grouped}.${parts[1]}' : grouped);
}
