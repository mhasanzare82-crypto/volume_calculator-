import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'calculation_model.dart';

class LiquidationCalculatorPage extends StatefulWidget {
  const LiquidationCalculatorPage({super.key});

  @override
  State<LiquidationCalculatorPage> createState() => _LiquidationCalculatorPageState();
}

class _LiquidationCalculatorPageState extends State<LiquidationCalculatorPage> {
  final _leverage = TextEditingController(text: '20');
  final _margin = TextEditingController(text: '100');
  final _entryPrice = TextEditingController(text: '3580');
  final _entryFee = TextEditingController(text: '0.06');
  final _exitFee = TextEditingController(text: '0.06');
  final _roundTripFee = TextEditingController(text: '0.12');
  final _feeImpact = TextEditingController(text: '2.4');
  final _mmr = TextEditingController(text: '0.2');
  final _liquidationFee = TextEditingController(text: '0.06');

  bool _isLong = true;
  String? _result;
  String? _error;
  double? _effectiveMargin;
  double? _positionValue;
  double? _entryCost;
  double? _exitCost;

  final _controllers = <TextEditingController>[];

  @override
  void initState() {
    super.initState();
    _controllers.addAll([
      _leverage, _margin, _entryPrice, _entryFee, _exitFee,
      _roundTripFee, _feeImpact, _mmr, _liquidationFee,
    ]);
    for (final controller in _controllers) {
      controller.addListener(_calculate);
    }
    _calculate();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.removeListener(_calculate);
      controller.dispose();
    }
    super.dispose();
  }

  double? _value(TextEditingController c) =>
      double.tryParse(normalizeCalculationDigits(c.text));

  void _calculate() {
    if (!mounted) return;
    final leverage = _value(_leverage);
    final margin = _value(_margin);
    final entry = _value(_entryPrice);
    final entryRate = _value(_entryFee);
    final exitRate = _value(_exitFee);
    final totalRate = _value(_roundTripFee);
    final impactRate = _value(_feeImpact);
    final mmr = _value(_mmr);
    final liquidationRate = _value(_liquidationFee);

    final values = [
      leverage, margin, entry, entryRate, exitRate,
      totalRate, impactRate, mmr, liquidationRate,
    ];
    if (values.any((v) => v == null || !v.isFinite || v < 0) ||
        leverage == 0 || margin == 0 || entry == 0) {
      setState(() {
        _result = null;
        _error = 'همه مقادیر را با عدد معتبر وارد کنید؛ اهرم، مارجین و قیمت باید بزرگ‌تر از صفر باشند.';
      });
      return;
    }

    // Isolated-margin estimate using LBank's published liquidation equation.
    // Position quantity is derived from initial margin × leverage / entry price.
    final quantity = margin! * leverage! / entry!;
    final notional = margin * leverage;
    final entryCost = notional * entryRate! / 100;
    final exitCost = notional * exitRate! / 100;

    // Total round-trip fee is the authoritative editable fee input.
    // The impact percentage is an alternative editable representation; use
    // the larger deduction to avoid silently understating manually entered costs.
    final totalCostFromRate = notional * totalRate! / 100;
    final totalCostFromImpact = margin * impactRate! / 100;
    final feeDeduction = [
      entryCost + exitCost,
      totalCostFromRate,
      totalCostFromImpact,
    ].reduce((a, b) => a > b ? a : b);
    final marginBalance = margin - feeDeduction;

    final direction = _isLong ? 1.0 : -1.0;
    final denominator = quantity *
        (direction - liquidationRate! / 100 - mmr! / 100);
    if (denominator == 0 || !denominator.isFinite) {
      setState(() {
        _result = null;
        _error = 'با این نرخ‌ها محاسبه قیمت لیکوییدیشن ممکن نیست.';
      });
      return;
    }
    final liquidationPrice =
        (direction * quantity * entry - marginBalance) / denominator;

    if (!liquidationPrice.isFinite || liquidationPrice <= 0 ||
        marginBalance <= 0) {
      setState(() {
        _result = null;
        _error = 'مارجین پس از کسر هزینه‌ها کافی نیست یا قیمت لیکوییدیشن معتبر به دست نیامد.';
      });
      return;
    }

    setState(() {
      _result = formatCalculationResult(liquidationPrice);
      _error = null;
      _effectiveMargin = marginBalance;
      _positionValue = notional;
      _entryCost = entryCost;
      _exitCost = exitCost;
    });
  }

  void _clear() {
    for (final c in _controllers) {
      c.clear();
    }
    setState(() {
      _result = null;
      _error = null;
      _effectiveMargin = null;
      _positionValue = null;
      _entryCost = null;
      _exitCost = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF252525),
          elevation: 0,
          centerTitle: true,
          title: const Text('محاسبه قیمت لیکویید شدن',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          actions: [
            IconButton(
              tooltip: 'پاک کردن مقادیر',
              onPressed: _clear,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _section('مشخصات معامله'),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(_leverage, 'اهرم (مثلاً ۲۰)', suffix: 'x')),
                const SizedBox(width: 10),
                Expanded(child: _field(_margin, 'مارجین اختصاصی', suffix: 'USDT')),
              ]),
              const SizedBox(height: 10),
              _field(_entryPrice, 'قیمت ورود ارز', suffix: 'USDT'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _directionButton('لانگ', true)),
                const SizedBox(width: 10),
                Expanded(child: _directionButton('شورت', false)),
              ]),
              const SizedBox(height: 22),
              _section('کارمزدهای معامله'),
              const SizedBox(height: 5),
              const Text(
                'هر چهار مقدار قابل ویرایش‌اند. برای جلوگیری از دوباره‌شماری، در محاسبه مبلغ کارمزدیِ بزرگ‌تر میان جمع نرخ ورود و خروج، نرخ مجموع رفت‌وبرگشت و درصد اثر بر مارجین کسر می‌شود.',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: Color(0xFF777777), height: 1.6),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(_entryFee, 'نرخ کارمزد ورود', suffix: '%')),
                const SizedBox(width: 10),
                Expanded(child: _field(_exitFee, 'نرخ کارمزد خروج', suffix: '%')),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(_roundTripFee, 'مجموع رفت‌وبرگشت', suffix: '%')),
                const SizedBox(width: 10),
                Expanded(child: _field(_feeImpact, 'تأثیر بر مارجین', suffix: '%')),
              ]),
              const SizedBox(height: 22),
              _section('پارامترهای لیکوییدیشن'),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field(_mmr, 'مارجین نگهداری (MMR)', suffix: '%')),
                const SizedBox(width: 10),
                Expanded(child: _field(_liquidationFee, 'کارمزد لیکویید اجباری', suffix: '%')),
              ]),
              const SizedBox(height: 8),
              const Text(
                'مقادیر پیش‌فرض نمونه بر اساس اطلاعات منتشرشده LBank هستند. MMR واقعی به نماد و سطح حجمی قرارداد وابسته است؛ پیش از معامله آن را با جدول همان قرارداد تطبیق دهید.',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: Color(0xFF777777), height: 1.6),
              ),
              const SizedBox(height: 22),
              if (_error != null)
                Text(_error!, textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13))
              else if (_result != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE7A0A0)),
                  ),
                  child: Column(children: [
                    const Text('قیمت تخمینی لیکویید شدن',
                        style: TextStyle(color: Color(0xFF8A2222), fontSize: 14)),
                    const SizedBox(height: 8),
                    SelectableText(_result!,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        )),
                    Text(_isLong ? 'جهت معامله: لانگ' : 'جهت معامله: شورت',
                        style: const TextStyle(color: Color(0xFF8A2222))),
                  ]),
                ),
                const SizedBox(height: 12),
                _summary('ارزش پوزیشن', _positionValue),
                _summary('هزینه ورود برآوردی', _entryCost),
                _summary('هزینه خروج برآوردی', _exitCost),
                _summary('مارجین پس از کسر مجموع کارمزد', _effectiveMargin),
              ],
              const SizedBox(height: 14),
              const Text(
                'محاسبه برای مارجین Isolated و با فرض نبود فاندینگ، سفارش‌های دیگر و پوزیشن‌های مشترک انجام می‌شود. LBank از Mark Price و سطوح پلکانی MMR استفاده می‌کند؛ نتیجه صرفاً تخمینی است.',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 11, color: Color(0xFF777777), height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Align(
    alignment: Alignment.centerRight,
    child: Text(title, style: const TextStyle(
      fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF292929))),
  );

  Widget _directionButton(String label, bool long) {
    final selected = _isLong == long;
    return OutlinedButton(
      onPressed: () {
        setState(() => _isLong = long);
        _calculate();
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: selected
            ? (long ? const Color(0xFFE8F5EC) : const Color(0xFFFFEEEE))
            : Colors.white,
        foregroundColor: selected
            ? (long ? const Color(0xFF187A3C) : Colors.red)
            : const Color(0xFF555555),
        side: BorderSide(color: selected
            ? (long ? const Color(0xFF55A875) : Colors.red)
            : const Color(0xFFDDDDDD)),
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

  Widget _field(TextEditingController controller, String label, {String? suffix}) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩.,٫]'))],
      style: const TextStyle(fontSize: 16, color: Color(0xFF222222)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11, color: Color(0xFF777777)),
        suffixText: suffix,
        filled: true,
        fillColor: const Color(0xFFF0F2FC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF2196E8), width: 1.3)),
      ),
    );
  }

  Widget _summary(String label, double? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666666)))),
      Text(value == null ? '—' : formatCalculationResult(value) + ' USDT',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ]),
  );
}
