import '../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';
import '../../services/quran_loader_service.dart';
import '../../services/mushaf_source.dart';
import '../../domain/entities/verse.dart';
import 'quran/mushaf_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key, this.lumaEnabled = true});

  final bool lumaEnabled;

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final _controller = TextEditingController();
  List<Ayah> _results = const [];
  List<Ayah> _ayahs = const [];
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final ayahs = await QuranLoaderService.loadAllAyahs();
      if (mounted) setState(() => _ayahs = ayahs);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر تحميل فهرس القرآن: $e');
    }
  }

  String _normalize(String value) => value
      .replaceAll(RegExp(r'[ًٌٍَُِّْـ]'), '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'[ۖۗۚۛۙۜ۞﴿﴾.,،؛:!?]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<void> _search(String raw) async {
    final query = raw.trim();
    if (query.isEmpty || _ayahs.isEmpty) return;
    setState(() {
      _searching = true;
      _error = null;
    });

    final normalized = _normalize(query);
    final reference = RegExp(r'^(\d{1,3})\s*[:/.-]\s*(\d{1,3})$')
        .firstMatch(query);
    final List<Ayah> hits;
    if (reference != null) {
      final surah = int.parse(reference.group(1)!);
      final ayah = int.parse(reference.group(2)!);
      hits = _ayahs
          .where((v) => v.surahNumber == surah && v.ayahNumber == ayah)
          .toList();
    } else {
      final words = normalized.split(' ').where((word) => word.length >= 2).toList();
      hits = _ayahs.where((verse) {
        final text = _normalize(verse.text);
        return text.contains(normalized) ||
            (words.isNotEmpty && words.every(text.contains));
      }).take(100).toList();
    }

    if (mounted) {
      setState(() {
        _results = hits;
        _searching = false;
      });
    }
  }

  void _open(Ayah ayah) {
    final page = MushafSource.pageForVerse(ayah.surahNumber, ayah.ayahNumber);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MushafScreen(initialPage: page, restoreLastPage: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LumaScreenExperience(
      screenId: 'advanced_search_screen',
      enabled: widget.lumaEnabled,
      lumaContentBuilder: (context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'كلمة، جزء من آية، أو 2:255',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onSubmitted: _search,
            ),
          ),
          if (_searching) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(_error!, textDirection: TextDirection.rtl,
                style: TextStyle(color: colors.error)),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _ayahs.isEmpty ? 'جارِ تحميل فهرس 6236 آية…' : 'اكتب كلمة أو نص آية للبحث',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface.withOpacity(.6)),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final verse = _results[index];
                      return Card(
                        child: InkWell(
                          onTap: () => _open(verse),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'سورة ${verse.surahName} • الآية ${verse.ayahNumber} • صفحة ${verse.pageNumber}',
                                  textDirection: TextDirection.rtl,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  '﴿${verse.text}﴾',
                                  textDirection: TextDirection.rtl,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontFamily: 'Amiri', fontSize: 18, height: 1.9),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      child: Scaffold(
      appBar: AppBar(title: const Text('بحث في القرآن')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              textDirection: TextDirection.rtl,
              style: theme.textTheme.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'كلمة، جزء من آية، أو 2:255',
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: _search,
            ),
          ),
          if (_searching) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                _error!,
                textDirection: TextDirection.rtl,
                style: TextStyle(color: colors.error),
              ),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _ayahs.isEmpty
                            ? 'جارِ تحميل فهرس 6236 آية…'
                            : 'اكتب كلمة أو نص آية للبحث',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface.withOpacity(.6),
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final verse = _results[index];
                      return Card(
                        child: InkWell(
                          onTap: () => _open(verse),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'سورة ${verse.surahName} • الآية ${verse.ayahNumber} • صفحة ${verse.pageNumber}',
                                  textDirection: TextDirection.rtl,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  '﴿${verse.text}﴾',
                                  textDirection: TextDirection.rtl,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontFamily: 'Amiri',
                                    fontSize: 18,
                                    height: 1.9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ));
  }
}
