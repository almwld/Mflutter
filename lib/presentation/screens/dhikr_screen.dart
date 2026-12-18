import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DhikrItem {
  const DhikrItem(this.title, this.text, this.category, this.target);
  final String title;
  final String text;
  final String category;
  final int target;
}

class DhikrScreen extends StatefulWidget {
  const DhikrScreen({super.key});

  @override
  State<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends State<DhikrScreen> {
  static const _items = <DhikrItem>[
    DhikrItem('تسبيح', 'سُبْحَانَ اللَّهِ', 'بعد الصلاة', 33),
    DhikrItem('تحميد', 'الْحَمْدُ لِلَّهِ', 'بعد الصلاة', 33),
    DhikrItem('تكبير', 'اللَّهُ أَكْبَرُ', 'بعد الصلاة', 34),
    DhikrItem('ذكر جامع', 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 'الصباح والمساء', 100),
    DhikrItem('استغفار', 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', 'الصباح والمساء', 100),
    DhikrItem('دعاء السفر', 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ', 'السفر', 1),
    DhikrItem('دعاء الطعام', 'بِسْمِ اللَّهِ', 'الطعام', 1),
    DhikrItem('بعد الطعام', 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ', 'الطعام', 1),
    DhikrItem('دعاء الكرب', 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ', 'أدعية', 1),
    DhikrItem('دعاء جامع', 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', 'أدعية', 1),
  ];

  int _selected = 0;
  int _count = 0;
  int _goal = 33;
  int _todayTotal = 0;
  Set<String> _favorites = {};
  bool _ready = false;

  DhikrItem get _current => _items[_selected];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _count = prefs.getInt('dhikr.count') ?? 0;
      _goal = prefs.getInt('dhikr.goal') ?? 33;
      final todayKey = DateTime.now().toIso8601String().substring(0, 10);\n      _todayTotal = prefs.getString('dhikr.today_key') == todayKey\n          ? (prefs.getInt('dhikr.today_total') ?? 0)\n          : 0;
      _favorites = (prefs.getStringList('dhikr.favorites') ?? []).toSet();
      _ready = true;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('dhikr.count', _count);
    await prefs.setInt('dhikr.goal', _goal);
    await prefs.setInt('dhikr.today_total', _todayTotal);\n    await prefs.setString('dhikr.today_key', DateTime.now().toIso8601String().substring(0, 10));
    await prefs.setStringList('dhikr.favorites', _favorites.toList());
  }

  Future<void> _increment() async {
    setState(() { _count++; _todayTotal++; });
    await _save();
    if (_count == _goal) {
      await HapticFeedback.heavyImpact();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أحسنت، أكملت العدد المحدد.')));
    } else {
      await HapticFeedback.selectionClick();
    }
  }

  Future<void> _select(int index) async {
    setState(() { _selected = index; _count = 0; _goal = _items[index].target; });
    await _save();
  }

  Future<void> _toggleFavorite() async {
    setState(() {
      if (_favorites.contains(_current.title)) {
        _favorites.remove(_current.title);
      } else {
        _favorites.add(_current.title);
      }
    });
    await _save();
  }

  Future<void> _editGoal() async {
    final controller = TextEditingController(text: _goal.toString());
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('العدد المستهدف'),
        content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد التكرار')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, int.tryParse(controller.text)), child: const Text('حفظ')),
        ],
      ),
    );
    if (value == null || value < 1 || value > 100000) return;
    setState(() => _goal = value);
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _items.map((e) => e.category).toSet().toList();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار والمسبحة')),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Text('ورد اليوم', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 5),
                      Text('$_todayTotal', style: theme.textTheme.headlineMedium),
                      const Text('إجمالي النقرات المسجلة على هذا الجهاز'),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((category) => ActionChip(
                    label: Text(category),
                    onPressed: () {
                      final index = _items.indexWhere((e) => e.category == category);
                      if (index >= 0) _select(index);
                    },
                  )).toList(),
                ),
                const SizedBox(height: 12),
                ..._items.asMap().entries.map((entry) => Card(
                  child: ListTile(
                    title: Text(entry.value.title),
                    subtitle: Text(entry.value.text, textDirection: TextDirection.rtl, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      tooltip: 'اختيار الذكر',
                      icon: Icon(_selected == entry.key ? Icons.check_circle : Icons.play_circle_outline),
                      onPressed: () => _select(entry.key),
                    ),
                    onTap: () => _select(entry.key),
                  ),
                )),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(_current.title, style: theme.textTheme.titleLarge),
                        IconButton(onPressed: _toggleFavorite, icon: Icon(_favorites.contains(_current.title) ? Icons.favorite : Icons.favorite_border)),
                      ]),
                      const SizedBox(height: 10),
                      Text(_current.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: theme.textTheme.titleLarge?.copyWith(height: 2)),
                      const SizedBox(height: 20),
                      Text('$_count', style: theme.textTheme.displayMedium),
                      Text('الهدف: $_goal'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: (_count / _goal).clamp(0.0, 1.0)),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _increment,
                        icon: const Icon(Icons.add),
                        label: const Text('تسبيح'),
                      ),
                      Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                        TextButton(onPressed: _editGoal, child: const Text('تغيير الهدف')),
                        TextButton(onPressed: () async { setState(() => _count = 0); await _save(); }, child: const Text('تصفير العداد')),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('يُحفظ العداد والمفضلة محلياً على الجهاز. التنبيه اليومي المجدول ومزامنة سجل الأذكار لم يُفعّلا بعد.'),
              ],
            ),
    );
  }
}
