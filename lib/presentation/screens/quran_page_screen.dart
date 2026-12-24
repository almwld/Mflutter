import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/themes/font_manager.dart';
import '../widgets/quran_wave_text.dart';
import '../../services/quran_source_corrections.dart';
import '../../services/daily_streak_service.dart';
import '../../services/nucleus_service.dart';

const _parchmentBackground = Color(0xFFE7D6B5);
const _parchmentSurface = Color(0xFFF1E4C9);
const _parchmentText = Color(0xFF3B2B1C);
const _parchmentAccent = Color(0xFF9B7846);

/// 📄 شاشة تصفح المصحف — عرض الصفحات كاملة
class QuranPageScreen extends StatefulWidget {
  final int surahNumber;
  final String surahName;

  const QuranPageScreen({
    super.key,
    required this.surahNumber,
    required this.surahName,
  });

  @override
  State<QuranPageScreen> createState() => _QuranPageScreenState();
}

class _QuranPageScreenState extends State<QuranPageScreen> {
  List<dynamic> _verses = [];
  bool _loading = true;
  String? _loadError;
  int _fontSize = 22;
  MudabbirFont _selectedFont = MudabbirFont.amiri;
  String get _verseFontFamily => FontManager.getFamily(_selectedFont);
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadSurah();
    _restoreFontPreference();
  }

  Future<void> _restoreFontPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('mudabbir_quran_page_font_family');
      final font = saved == 'MudabbirOld' ? MudabbirFont.kufi : MudabbirFont.amiri;
      if (mounted) setState(() => _selectedFont = font);
    } catch (error) {
      debugPrint('Could not restore Quran font preference: $error');
    }
  }

  Future<void> _selectFont(MudabbirFont font) async {
    setState(() => _selectedFont = font);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('mudabbir_quran_page_font_family', FontManager.getFamily(font));
    } catch (error) {
      debugPrint('Could not save Quran font preference: $error');
    }
  }
  Future<void> _loadSurah() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/unified_quran.json');
      final data = jsonDecode(jsonStr);
      final rawVerses = data[widget.surahNumber.toString()];
      if (!mounted) return;
      setState(() {
        _verses = rawVerses is List
            ? QuranSourceCorrections.correctSurahVerses(widget.surahNumber, rawVerses)
            : <dynamic>[];
        _loading = false;
      });
      // Publish the actual selected Quran context to the shared nucleus.
      if (_verses.isNotEmpty) {
        final firstVerse = _verses.first;
        final firstText = firstVerse is Map ? (firstVerse['text'] ?? '').toString() : '';
        if (firstText.isNotEmpty) {
          NucleusService().setQuranContext(
            surahNumber: widget.surahNumber,
            ayahNumber: 1,
            verseText: firstText,
          );
        }
      }
      // Count activity only when the requested surah contains real verse data.
      if (rawVerses is List && rawVerses.isNotEmpty) {
        try {
          await DailyStreakService.recordActivity();
        } catch (error) {
          debugPrint('Could not persist reading activity: $error');
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verses = [];
        _loadError = 'تعذر تحميل بيانات المصحف المحلية: $e';
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _parchmentBackground,
      appBar: AppBar(
        title: Text(
          widget.surahName,
          style: TextStyle(color: _parchmentAccent, fontFamily: _verseFontFamily),
        ),
        backgroundColor: _parchmentSurface,
        actions: [
          PopupMenuButton<MudabbirFont>(
            tooltip: 'اختيار خط المصحف',
            initialValue: _selectedFont,
            onSelected: _selectFont,
            itemBuilder: (context) => const [
              PopupMenuItem(value: MudabbirFont.amiri, child: Text('خط أميري')),
              PopupMenuItem(
                value: MudabbirFont.kufi,
                child: Text('الكوفي العتيق', style: TextStyle(fontFamily: 'MudabbirOld')),
              ),
            ],
            icon: const Icon(Icons.font_download_outlined, color: _parchmentAccent),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase, color: _parchmentAccent),
            onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(16, 32).toInt()),
          ),
          IconButton(
            icon: const Icon(Icons.text_decrease, color: _parchmentAccent),
            onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(16, 32).toInt()),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _parchmentAccent))
          : _loadError != null
          ? Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_loadError!, textAlign: TextAlign.center, textDirection: TextDirection.rtl,
                  style: const TextStyle(color: _parchmentText, fontFamily: 'Amiri')),
            ))
          : CustomPaint(
              painter: const ParchmentPagePainter(),
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(20),
                itemCount: _verses.length,
                itemBuilder: (context, index) {
                  final verse = _verses[index];
                  final text = verse['text'] ?? '';
                  final ayahNum = index + 1;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _parchmentSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _parchmentAccent.withOpacity(0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => NucleusService().setQuranContext(
                            surahNumber: widget.surahNumber,
                            ayahNumber: ayahNum,
                            verseText: text.toString(),
                          ),
                          child: QuranWaveText(
                          text: text,
                          style: TextStyle(
                            fontSize: _fontSize.toDouble(),
                            fontFamily: _verseFontFamily,
                            fontWeight: _selectedFont == MudabbirFont.kufi ? FontWeight.normal : FontWeight.bold,
                            fontFamilyFallback: _selectedFont == MudabbirFont.kufi ? const ['Amiri'] : null,
                            color: _parchmentText,
                            height: 1.8,
                            letterSpacing: 0,
                          ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_parchmentAccent, Color(0xFF80613B)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '﴿$ayahNum﴾',
                            style: const TextStyle(
                              color: _parchmentSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}

 
/// Subtle procedural parchment texture. It is painted behind the verse widgets,
/// never over Quran glyphs, diacritics, or verse markers.
class ParchmentPagePainter extends CustomPainter {
  const ParchmentPagePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = _parchmentBackground);

    final wash = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x20FFF8E8),
          Color(0x00FFFFFF),
          Color(0x1A80613B),
        ],
        stops: [0, .52, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, wash);

    final edge = Paint()
      ..shader = const RadialGradient(
        center: Alignment.center,
        radius: .88,
        colors: [Color(0x00000000), Color(0x0D684A2B)],
        stops: [.68, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, edge);

    final random = math.Random(1337);
    final specklePaint = Paint()..style = PaintingStyle.fill;
    final speckleCount =
        (size.width * size.height / 1800).clamp(120, 520).toInt();
    for (var i = 0; i < speckleCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .22 + random.nextDouble() * .72;
      final alpha = 4 + random.nextInt(11);
      final tone = random.nextBool()
          ? const Color(0xFF60452E)
          : const Color(0xFF9B7952);
      specklePaint.color = tone.withAlpha(alpha);
      canvas.drawCircle(Offset(x, y), radius, specklePaint);
    }

    final fiberPaint = Paint()
      ..color = const Color(0x126D5030)
      ..strokeWidth = .45
      ..strokeCap = StrokeCap.round;
    final fiberCount =
        (size.width * size.height / 5200).clamp(15, 260).toInt();
    for (var i = 0; i < fiberCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final length = 3.0 + random.nextDouble() * 13.0;
      final drift = (random.nextDouble() - .5) * 1.8;
      fiberPaint.color =
          const Color(0xFF70523A).withAlpha(5 + random.nextInt(9));
      canvas.drawLine(
        Offset(x, y),
        Offset(x + length, y + drift),
        fiberPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ParchmentPagePainter oldDelegate) => false;
}
