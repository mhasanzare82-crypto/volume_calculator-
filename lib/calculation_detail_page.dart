import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'calculation_model.dart';

class CalculationDetailPage extends StatefulWidget {
  final CalculationDefinition definition;
  const CalculationDetailPage({super.key, required this.definition});

  @override
  State<CalculationDetailPage> createState() => _CalculationDetailPageState();
}

class _CalculationDetailPageState extends State<CalculationDetailPage> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  String? _result;
  String? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  double? _number(String text) {
    if (text.trim().isEmpty) return null;
    return double.tryParse(normalizeCalculationDigits(text));
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final kind = widget.definition.kind;
    final isLiquidation = kind == CalculationKind.liquidationDistance ||
        kind == CalculationKind.liquidationLeverage;
    final a = _number(_a.text);
    final b = isLiquidation ? 0.0 : _number(_b.text);

    if (a == null || (!isLiquidation && b == null)) {
      setState(() {
        _result = null;
        _error = isLiquidation
            ? 'لطفاً مقدار آ را وارد کنید.'
            : 'لطفاً هر دو مقدار آ و ب را وارد کنید.';
        if (isLiquidation) _b.clear();
      });
      return;
    }

    try {
      final result = widget.definition.calculate(a, b!);
      final formatted = formatCalculationResult(result);
      setState(() {
        _result = formatted;
        _error = null;
        if (isLiquidation) _b.text = formatted;
      });
    } on CalculationInputException catch (e) {
      setState(() {
        _result = null;
        _error = e.message;
        if (isLiquidation) _b.clear();
      });
    }
  }

  void _clear() {
    _a.clear();
    _b.clear();
    setState(() {
      _result = null;
      _error = null;
    });
  }

  void _swap() {
    final a = _a.text;
    final b = _b.text;
    _a.value = TextEditingValue(
      text: b,
      selection: TextSelection.collapsed(offset: b.length),
    );
    _b.value = TextEditingValue(
      text: a,
      selection: TextSelection.collapsed(offset: a.length),
    );
    setState(() {
      _result = null;
      _error = null;
    });
  }

  void _help() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('راهنمای محاسبه', textAlign: TextAlign.center),
        content: Text(widget.definition.help, textAlign: TextAlign.right),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('متوجه شدم'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.definition.kind;
    final isPercent = kind == CalculationKind.percentageOfB ||
        kind == CalculationKind.liquidationDistance;
    final isLeverage = kind == CalculationKind.liquidationLeverage;
    final isLiquidation = isPercent || isLeverage;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF252525),
          elevation: 0,
          centerTitle: true,
          title: Text(
            widget.definition.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(icon: const Icon(Icons.help_outline), onPressed: _help),
          ],
        ),
        body: SafeArea(
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              children: [
                Row(
                  children: [
                    if (isLiquidation)
                      const SizedBox(width: 48)
                    else
                      IconButton(
                        tooltip: 'جابه‌جایی آ و ب',
                        onPressed: _swap,
                        icon: const Icon(
                          Icons.swap_vert,
                          size: 34,
                          color: Color(0xFF666666),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        children: [
                          _field(
                            _a,
                            'آ',
                            (_) {
                              if (isLiquidation) {
                                _calculate();
                              } else {
                                FocusScope.of(context).nextFocus();
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          _field(
                            _b,
                            'ب',
                            (_) => _calculate(),
                            readOnly: isLiquidation,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'پاک کردن',
                      onPressed: _clear,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 30,
                        color: Color(0xFF666666),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Center(
                  child: SizedBox(
                    width: 156,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _calculate,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2196E8),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      child: const Text(
                        'محاسبه',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 22),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 14),
                  ),
                ],
                if (_result != null && !isLiquidation) ...[
                  const SizedBox(height: 28),
                  Text(
                    widget.definition.resultLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF666666),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2FC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      _result!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF242424),
                      ),
                    ),
                  ),
                ],
                if (_result != null && isLiquidation)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      '${widget.definition.resultLabel}: ${isPercent ? '$_result٪' : '$_result x'}\nاین مقدار تخمینی است و جایگزین قیمت لیکوییدیشن اعلام‌شده توسط صرافی نیست.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF777777),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String hint,
    ValueChanged<String> submitted, {
    bool readOnly = false,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: readOnly
          ? const []
          : [
              FilteringTextInputFormatter.allow(
                RegExp(r'[0-9۰-۹٠-٩.,٫-]'),
              ),
            ],
      onSubmitted: submitted,
      style: TextStyle(
        fontSize: 27,
        color: readOnly
            ? const Color(0xFF2196E8)
            : const Color(0xFF222222),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF8C91A3), fontSize: 22),
        filled: true,
        fillColor: const Color(0xFFF0F2FC),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 21,
          horizontal: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(
            color: Color(0xFF2196E8),
            width: 1.4,
          ),
        ),
      ),
    );
  }
}
