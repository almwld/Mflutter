import 'package:flutter/material.dart';

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  final _cash = TextEditingController();
  final _trade = TextEditingController();
  final _goldGrams = TextEditingController();
  final _silverGrams = TextEditingController();
  final _goldGramPrice = TextEditingController();
  final _silverGramPrice = TextEditingController();
  final _debts = TextEditingController();
  bool _useSilverNisab = false;
  String _currency = 'ر.ي';

  double _number(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;
  double get _goldValue => _number(_goldGrams) * _number(_goldGramPrice);
  double get _silverValue => _number(_silverGrams) * _number(_silverGramPrice);
  double get _assets => _number(_cash) + _number(_trade) + _goldValue + _silverValue;
  double get _net => (_assets - _number(_debts)).clamp(0, double.infinity).toDouble();
  double get _nisab => (_useSilverNisab ? 595 : 85) *
      (_useSilverNisab ? _number(_silverGramPrice) : _number(_goldGramPrice));
  bool get _eligible => _nisab > 0 && _net >= _nisab;
  double get _zakat => _eligible ? _net * 0.025 : 0;

  @override
  void dispose() {
    for (final c in [_cash, _trade, _goldGrams, _silverGrams, _goldGramPrice, _silverGramPrice, _debts]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String label, TextEditingController controller, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder(), suffixText: _currency),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة الزكاة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('بيانات الحساب', style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _currency,
                  decoration: const InputDecoration(labelText: 'العملة المستخدمة'),
                  items: const [
                    DropdownMenuItem(value: 'ر.ي', child: Text('ريال يمني')),
                    DropdownMenuItem(value: 'ر.س', child: Text('ريال سعودي')),
                    DropdownMenuItem(value: 'د.أ', child: Text('دولار أمريكي')),
                    DropdownMenuItem(value: 'د.إ', child: Text('درهم إماراتي')),
                    DropdownMenuItem(value: 'ج.م', child: Text('جنيه مصري')),
                  ],
                  onChanged: (v) => setState(() => _currency = v ?? _currency),
                ),
                const SizedBox(height: 12),
                _field('النقد والمدخرات', _cash),
                _field('قيمة عروض التجارة', _trade),
                _field('وزن الذهب المملوك (غرام)', _goldGrams, hint: 'أدخل الوزن الخاضع للزكاة'),
                _field('وزن الفضة المملوكة (غرام)', _silverGrams),
                _field('سعر غرام الذهب بهذه العملة', _goldGramPrice),
                _field('سعر غرام الفضة بهذه العملة', _silverGramPrice),
                _field('الديون الحالّة المستحقة عليك', _debts),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              title: const Text('اعتماد نصاب الفضة'),
              subtitle: const Text('595 غرام فضة؛ أوقفه لاعتماد نصاب الذهب 85 غراماً.'),
              value: _useSilverNisab,
              onChanged: (v) => setState(() => _useSilverNisab = v),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text('صافي المال الزكوي', style: theme.textTheme.titleMedium),
                Text(_net.toStringAsFixed(2) + ' ' + _currency, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text('النصاب التقريبي: ' + _nisab.toStringAsFixed(2) + ' ' + _currency),
                const Divider(height: 24),
                Text(_eligible ? 'الزكاة التقديرية الواجبة (2.5%)' : 'لم يبلغ المال النصاب وفق الأسعار المدخلة'),
                Text(_zakat.toStringAsFixed(2) + ' ' + _currency, style: theme.textTheme.headlineMedium),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          const Text('أدخل أسعار الذهب والفضة بنفس العملة يدوياً؛ لا يجلب التطبيق أسعار السوق تلقائياً. هذه حاسبة تقديرية تفترض تحقق حولان الحول، ولا تحسم تفاصيل زكاة الأصول والديون والذهب المستعمل. راجع جهة علمية موثوقة للحالات الخاصة.'),
        ],
      ),
    );
  }
}
