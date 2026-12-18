import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/dhikr_notification_service.dart';

class DhikrItem {
  const DhikrItem({required this.id, required this.title, required this.text, required this.category, required this.target});
  final String id;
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
    DhikrItem(id: 'tasbih_after_prayer', title: 'تسبيح', text: 'سُبْحَانَ اللَّهِ', category: 'بعد الصلاة', target: 33),
    DhikrItem(id: 'tahmid_after_prayer', title: 'تحميد', text: 'الْحَمْدُ لِلَّهِ', category: 'بعد الصلاة', target: 33),
    DhikrItem(id: 'takbir_after_prayer', title: 'تكبير', text: 'اللَّهُ أَكْبَرُ', category: 'بعد الصلاة', target: 34),
    DhikrItem(id: 'tahlil_morning_evening', title: 'ذكر جامع', text: 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', category: 'الصباح والمساء', target: 100),
    DhikrItem(id: 'istighfar_morning_evening', title: 'استغفار', text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ', category: 'الصباح والمساء', target: 100),
    DhikrItem(id: 'travel_dua', title: 'دعاء السفر', text: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ', category: 'السفر', target: 1),
    DhikrItem(id: 'food_start', title: 'دعاء الطعام', text: 'بِسْمِ اللَّهِ', category: 'الطعام', target: 1),
    DhikrItem(id: 'food_end', title: 'بعد الطعام', text: 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ', category: 'الطعام', target: 1),
    DhikrItem(id: 'distress_dua', title: 'دعاء الكرب', text: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ', category: 'أدعية', target: 1),
    DhikrItem(id: 'rabbana_dua', title: 'دعاء جامع', text: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', category: 'أدعية', target: 1),
  ];

  static const _historyKey = 'dhikr.history.v1';
  static const _favoritesKey = 'dhikr.favorites.v2';
  static const _goalsKey = 'dhikr.goals.v1';
  static const _reminderEnabledKey = 'dhikr.reminder.enabled';
  static const _reminderTimeKey = 'dhikr.reminder.time';

  int _selected = 0;
  String _filter = 'الكل';
  Map<String, Map<String, int>> _history = {};
  Map<String, int> _goals = {};
  Set<String> _favorites = {};
  bool _ready = false;
  bool _reminderEnabled = false;
  bool _reminderBusy = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);

  DhikrItem get _current => _items[_selected];
  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
  int _countFor(String id) => _history[id]?[_todayKey] ?? 0;
  int get _count => _countFor(_current.id);
  int get _goal => _goals[_current.id] ?? _current.target;
  int get _todayTotal => _items.fold(0, (sum, item) => sum + _countFor(item.id));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, Map<String, int>> history = {};
    final encodedHistory = prefs.getString(_historyKey);
    if (encodedHistory != null) {
      try {
        final decoded = jsonDecode(encodedHistory) as Map<String, dynamic>;
        history = decoded.map((id, days) {
          final dayMap = Map<String, dynamic>.from(days as Map);
          return MapEntry(id, dayMap.map((day, count) => MapEntry(day, (count as num).toInt())));
        });
      } catch (_) {
        history = {};
      }
    }
    if (history.isEmpty) {
      final oldCount = prefs.getInt('dhikr.count') ?? 0;
      if (oldCount > 0) history[_items.first.id] = {_todayKey: oldCount};
    }

    Map<String, int> goals = {};
    final encodedGoals = prefs.getString(_goalsKey);
    if (encodedGoals != null) {
      try {
        final raw = jsonDecode(encodedGoals) as Map<String, dynamic>;
        goals = raw.map((id, value) => MapEntry(id, (value as num).toInt()));
      } catch (_) {}
    }
    for (final item in _items) {
      goals.putIfAbsent(item.id, () => item.target);
    }
    final oldGoal = prefs.getInt('dhikr.goal');
    if (oldGoal != null && oldGoal > 0 && encodedGoals == null) goals[_items.first.id] = oldGoal;

    final savedFavorites = prefs.getStringList(_favoritesKey);
    final favorites = <String>{};
    if (savedFavorites != null) {
      favorites.addAll(savedFavorites);
    } else {
      final oldTitles = prefs.getStringList('dhikr.favorites') ?? [];
      for (final item in _items) {
        if (oldTitles.contains(item.title)) favorites.add(item.id);
      }
    }

    final timeParts = (prefs.getString(_reminderTimeKey) ?? '08:00').split(':');
    final hour = int.tryParse(timeParts.first) ?? 8;
    final minute = timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0;
    if (!mounted) return;
    setState(() {
      _history = history;
      _goals = goals;
      _favorites = favorites;
      _reminderEnabled = prefs.getBool(_reminderEnabledKey) ?? false;
      _reminderTime = TimeOfDay(hour: hour.clamp(0, 23).toInt(), minute: minute.clamp(0, 59).toInt());
      _selected = (prefs.getInt('dhikr.selected') ?? 0).clamp(0, _items.length - 1).toInt();
      _ready = true;
    });
    final hasLegacyData = prefs.containsKey('dhikr.count') ||
        prefs.containsKey('dhikr.goal') ||
        prefs.containsKey('dhikr.favorites');
    if (hasLegacyData) {
      await _save();
      await prefs.remove('dhikr.count');
      await prefs.remove('dhikr.goal');
      await prefs.remove('dhikr.favorites');
    }
    if (_reminderEnabled) {
      try {
        await DhikrNotificationService.scheduleDaily(hour: _reminderTime.hour, minute: _reminderTime.minute);
      } catch (_) {}
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final cutoff = DateTime.now().subtract(const Duration(days: 180));
    for (final days in _history.values) {
      days.removeWhere((date, _) {
        final parsed = DateTime.tryParse(date);
        return parsed == null || parsed.isBefore(cutoff);
      });
    }
    await prefs.setString(_historyKey, jsonEncode(_history));
    await prefs.setString(_goalsKey, jsonEncode(_goals));
    await prefs.setStringList(_favoritesKey, _favorites.toList());
    await prefs.setInt('dhikr.selected', _selected);
  }

  Future<void> _increment() async {
    setState(() {
      final days = _history.putIfAbsent(_current.id, () => {});
      days[_todayKey] = (days[_todayKey] ?? 0) + 1;
    });
    await _save();
    if (_count == _goal) {
      await HapticFeedback.heavyImpact();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أحسنت، أكملت العدد المحدد لهذا الذكر اليوم.')));
    } else {
      await HapticFeedback.selectionClick();
    }
  }

  Future<void> _select(int index) async {
    setState(() => _selected = index);
    await _save();
  }

  Future<void> _toggleFavorite(String id) async {
    setState(() {
      if (!_favorites.add(id)) _favorites.remove(id);
    });
    await _save();
  }

  Future<void> _editGoal() async {
    final controller = TextEditingController(text: _goal.toString());
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('العدد المستهدف'),
        content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد التكرار')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, int.tryParse(controller.text)), child: const Text('حفظ')),
        ],
      ),
    );
    if (value == null || value < 1 || value > 100000) return;
    setState(() => _goals[_current.id] = value);
    await _save();
  }

  Future<void> _resetToday() async {
    setState(() {
      _history[_current.id]?.remove(_todayKey);
    });
    await _save();
  }

  Future<void> _showHistory(DhikrItem item) async {
    final entries = (_history[item.id] ?? {}).entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('سجل ${item.title}'),
        content: SizedBox(
          width: double.maxFinite,
          child: entries.isEmpty
              ? const Text('لا يوجد سجل مسجل لهذا الذكر بعد.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length > 30 ? 30 : entries.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) => ListTile(
                    dense: true,
                    title: Text(entries[index].key, textDirection: TextDirection.ltr),
                    trailing: Text('${entries[index].value} مرة'),
                  ),
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
      ),
    );
  }

  Future<void> _configureReminder(bool enabled) async {
    if (_reminderBusy) return;
    setState(() => _reminderBusy = true);
    try {
      if (enabled) {
        final granted = await DhikrNotificationService.requestPermission();
        if (!granted) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يُسمح للتطبيق بإرسال الإشعارات.')));
          return;
        }
        final picked = await showTimePicker(context: context, initialTime: _reminderTime, helpText: 'اختر موعد ورد الأذكار اليومي');
        if (picked == null) return;
        await DhikrNotificationService.scheduleDaily(hour: picked.hour, minute: picked.minute);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_reminderEnabledKey, true);
        await prefs.setString(_reminderTimeKey, '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
        if (mounted) setState(() { _reminderEnabled = true; _reminderTime = picked; });
      } else {
        await DhikrNotificationService.cancelDaily();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_reminderEnabledKey, false);
        if (mounted) setState(() => _reminderEnabled = false);
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تحديث التذكير: $error')));
    } finally {
      if (mounted) setState(() => _reminderBusy = false);
    }
  }

  Future<void> _changeReminderTime() async {
    final picked = await showTimePicker(context: context, initialTime: _reminderTime);
    if (picked == null) return;
    try {
      await DhikrNotificationService.scheduleDaily(hour: picked.hour, minute: picked.minute);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_reminderTimeKey, '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
      if (mounted) setState(() => _reminderTime = picked);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تغيير موعد التذكير: $error')));
    }
  }

  List<DhikrItem> get _visibleItems => _items.where((item) {
    if (_filter == 'المفضلة') return _favorites.contains(item.id);
    if (_filter == 'الكل') return true;
    return item.category == _filter;
  }).toList();

  @override
  Widget build(BuildContext context) {
    final categories = _items.map((item) => item.category).toSet().toList();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار والمسبحة')),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Text('ورد اليوم', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text('$_todayTotal', style: theme.textTheme.headlineMedium),
                    const Text('مجموع التكرارات المسجلة اليوم لكل ذكر'),
                  ]),
                )),
                Card(child: Column(children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: const Text('تذكير يومي بالأذكار'),
                    subtitle: Text(_reminderBusy ? 'جارٍ تحديث التذكير…' : _reminderEnabled ? 'مفعّل يومياً — ${_reminderTime.format(context)}' : 'متوقف'),
                    value: _reminderEnabled,
                    onChanged: _reminderBusy ? null : _configureReminder,
                  ),
                  if (_reminderEnabled)
                    ListTile(
                      leading: const Icon(Icons.schedule),
                      title: const Text('تغيير موعد التذكير'),
                      subtitle: Text(_reminderTime.format(context)),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: _changeReminderTime,
                    ),
                ])),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(label: const Text('الكل'), selected: _filter == 'الكل', onSelected: (_) => setState(() => _filter = 'الكل')),
                  ChoiceChip(label: Text('المفضلة (${_favorites.length})'), selected: _filter == 'المفضلة', onSelected: (_) => setState(() => _filter = 'المفضلة')),
                  ...categories.map((category) => ChoiceChip(label: Text(category), selected: _filter == category, onSelected: (_) => setState(() => _filter = category))),
                ]),
                const SizedBox(height: 8),
                if (_visibleItems.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('لا توجد أذكار في هذه القائمة بعد. أضف ذكراً إلى المفضلة لتراه هنا.'))),
                ..._visibleItems.map((item) {
                  final index = _items.indexWhere((candidate) => candidate.id == item.id);
                  return Card(child: ListTile(
                    selected: _selected == index,
                    title: Text(item.title),
                    subtitle: Text(item.text, textDirection: TextDirection.rtl, maxLines: 2, overflow: TextOverflow.ellipsis),
                    leading: IconButton(
                      tooltip: _favorites.contains(item.id) ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                      icon: Icon(_favorites.contains(item.id) ? Icons.favorite : Icons.favorite_border, color: _favorites.contains(item.id) ? theme.colorScheme.primary : null),
                      onPressed: () => _toggleFavorite(item.id),
                    ),
                    trailing: Text('${_countFor(item.id)}'),
                    onTap: () => _select(index),
                  ));
                }),
                const SizedBox(height: 12),
                Card(child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text(_current.title, style: theme.textTheme.titleLarge)),
                      IconButton(tooltip: 'سجل هذا الذكر', onPressed: () => _showHistory(_current), icon: const Icon(Icons.history)),
                      IconButton(tooltip: _favorites.contains(_current.id) ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة', onPressed: () => _toggleFavorite(_current.id), icon: Icon(_favorites.contains(_current.id) ? Icons.favorite : Icons.favorite_border)),
                    ]),
                    const SizedBox(height: 10),
                    Text(_current.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: theme.textTheme.titleLarge?.copyWith(height: 2)),
                    const SizedBox(height: 20),
                    Text('$_count', style: theme.textTheme.displayMedium),
                    Text('الهدف اليومي لهذا الذكر: $_goal'),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: (_count / _goal).clamp(0.0, 1.0)),
                    const SizedBox(height: 16),
                    FilledButton.icon(onPressed: _increment, icon: const Icon(Icons.add), label: const Text('تسبيح')),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                      TextButton(onPressed: _editGoal, child: const Text('تغيير الهدف')),
                      TextButton(onPressed: _resetToday, child: const Text('تصفير ذكر اليوم')),
                    ]),
                  ]),
                )),
                const SizedBox(height: 10),
                Text('يُحفظ سجل كل ذكر ومفضلاته وهدفه بصورة مستقلة على هذا الجهاز. التذكير إشعار محلي يومي بالتوقيت الذي تختاره.', style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
              ],
            ),
    );
  }
}
