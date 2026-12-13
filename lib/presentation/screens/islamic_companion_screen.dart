import '../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';

import 'daily_verse_screen.dart';
import 'recitation_screen.dart';

import '../../services/islamic_companion_service.dart';

class IslamicCompanionScreen extends StatefulWidget {
  const IslamicCompanionScreen({super.key});

  @override
  State<IslamicCompanionScreen> createState() =>
      _IslamicCompanionScreenState();
}

class _IslamicCompanionScreenState extends State<IslamicCompanionScreen> {
  static const _dhikrGoal = 100;
  final IslamicCompanionService _service = const IslamicCompanionService();
  IslamicCompanionState _state = IslamicCompanionState.empty();
  bool _loading = true;
  bool _saving = false;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final state = await _service.loadToday();
      final streak = await _service.getCurrentStreak();
      if (!mounted) return;
      setState(() {
        _state = state;
        _streak = streak;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحميل تقدمك اليوم: $error')),
      );
    }
  }

  Future<void> _save(IslamicCompanionState next) async {
    setState(() {
      _state = next;
      _saving = true;
    });
    try {
      await _service.saveToday(next);
      final streak = await _service.getCurrentStreak();
      if (mounted) setState(() => _streak = streak);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ التغيير: $error')),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _togglePrayer(String name, bool value) {
    final prayers = Map<String, bool>.from(_state.prayers)..[name] = value;
    return _save(_state.copyWith(prayers: prayers));
  }

  Future<void> _changePages(int delta) {
    return _save(_state.copyWith(
      quranPages: (_state.quranPages + delta).clamp(0, 604).toInt(),
    ));
  }

  Future<void> _addDhikr() {
    return _save(_state.copyWith(dhikrCount: _state.dhikrCount + 1));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LumaScreenExperience(screenId: 'islamic_companion_screen', preset: LumaMotionPreset.conversation, child: Scaffold(
      appBar: AppBar(
        title: const Text('رفيقي الإيماني'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _introCard(colors),
                const SizedBox(height: 10),
                _streakCard(context),
                const SizedBox(height: 16),
                _sectionTitle(context, 'صلوات اليوم'),
                Card(
                  child: Column(
                    children: [
                      for (final entry in _state.prayers.entries)
                        CheckboxListTile(
                          value: entry.value,
                          title: Text(entry.key),
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (value) =>
                              _togglePrayer(entry.key, value ?? false),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: LinearProgressIndicator(
                                value: _state.completedPrayers / 5,
                                minHeight: 7,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text('${_state.completedPrayers} / 5'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionTitle(context, 'ورد الذكر'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'سَبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            height: 1.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_state.dhikrCount} / $_dhikrGoal',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                          value: (_state.dhikrCount / _dhikrGoal)
                              .clamp(0.0, 1.0),
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _addDhikr,
                          icon: const Icon(Icons.add),
                          label: const Text('تسبيحة جديدة'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionTitle(context, 'القرآن الكريم'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.menu_book_rounded,
                            color: colors.primary, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('صفحات قرأتها اليوم'),
                              Text(
                                '${_state.quranPages} صفحة',
                                style: theme.textTheme.titleLarge,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'إنقاص صفحة',
                          onPressed: () => _changePages(-1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        IconButton(
                          tooltip: 'إضافة صفحة',
                          onPressed: () => _changePages(1),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionTitle(context, 'مساحتك الإسلامية'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(Icons.auto_awesome_rounded, color: colors.primary),
                        title: const Text('آية اليوم'),
                        subtitle: const Text('من فهرس القرآن المحلي مع موضعها في المصحف'),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DailyVerseScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.headphones_rounded, color: colors.primary),
                        title: const Text('التلاوة الصوتية'),
                        subtitle: const Text('اختر السورة واستمع إلى التلاوة'),
                        trailing: const Icon(Icons.chevron_left_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RecitationScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'بيانات عبادتك محفوظة على هذا الجهاز فقط. لا تتم مزامنتها أو مشاركتها مع أي خدمة خارجية.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colors.onSurface.withOpacity(.65)),
                ),
              ],
            ),
    ));
  }

  Widget _streakCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.local_fire_department_outlined,
                color: colors.primary, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('أيام النشاط المتتالية'),
                  Text(
                    '$_streak يوم',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'الاستمرار بلطف',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _introCard(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.nightlight_round, color: colors.onPrimaryContainer),
          const SizedBox(height: 12),
          Text(
            'خطوة صغيرة كل يوم',
            style: TextStyle(
              color: colors.onPrimaryContainer,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'تابع عباداتك ووردك اليومي بهدوء، واجعل الاستمرار أسهل.',
            style: TextStyle(color: colors.onPrimaryContainer, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8, start: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
