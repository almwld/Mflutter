import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import '../../../services/bookmark_service.dart';
import '../../../services/mushaf_source.dart';
import '../../../services/reading_progress_service.dart';
import '../../../services/daily_streak_service.dart';
import '../../../services/ayah_coordinate_service.dart';
import 'mushaf_variant_screen.dart';
import 'mushaf_color_picker.dart';
import '../../widgets/quran/living_ayah_painter.dart';
import '../../widgets/quran/mushaf_nebula.dart';
import '../../../services/quran_page_theme_service.dart';
import '../../../services/nucleus_service.dart';

/// قارئ المصحف — تخطيط صفحات المصحف المدني 604 صفحة.
/// يعتمد على QCF Hafs لضمان ثبات مواضع الأسطر والآيات وحدود الصفحات،
/// بدلاً من إعادة توزيع النص اعتماداً على عدد الأحرف.
class MushafScreen extends StatefulWidget {
  const MushafScreen({
    super.key,
    this.initialPage = 1,
    this.initialSurah,
    this.initialAyah,
    this.restoreLastPage = true,
  });

  final int initialPage;
  final int? initialSurah;
  final int? initialAyah;
  /// Set false when opening a specific verse/page from search, favorites, or index.
  final bool restoreLastPage;

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> with TickerProviderStateMixin {
  late final PageController _pageController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey _mushafViewportKey = GlobalKey();
  final ValueNotifier<int> _currentPage = ValueNotifier<int>(1);
  List<HighlightVerse> _highlights = const [];
  late final AnimationController _livingPulse;
  late final AnimationController _livingGlow;
  late final TransformationController _mushafZoomController;
  bool _zoomMode = false;
  bool _readerControlsVisible = true;
  Timer? _controlsHideTimer;
  static const Duration _controlsAutoHideDelay = Duration(seconds: 3);
  QuranPageTheme _pageTheme = QuranPageTheme.paper;
  Color? _customTextColor;
  Color? _customPageColor;

  static const _paper = Color(0xFFF8F1E4);
  static const _ink = Color(0xFF241A12);
  // لون نص المصحف: ذهبي فاخر، مع درجة أعمق للنهار لرفع التباين على ورق المصحف.
  static const _quranGoldLight = Color(0xFFD49A16);
  static const _quranGoldDark = Color(0xFFFFD45A);
  static const _frame = Color(0xFF8C6A2D);

  @override
  void initState() {
    super.initState();
    final page = MushafSource.normalizePage(widget.initialPage);
    _currentPage.value = page;
    _pageController = PageController(initialPage: page - 1);
    _livingPulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    _livingGlow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _mushafZoomController = TransformationController();

    // Deep links from bookmarks/search/index may carry a canonical verse
    // reference. Keep the QCF page layout and source text untouched; only
    // select the corresponding verse overlay and share its context.
    final targetSurah = widget.initialSurah;
    final targetAyah = widget.initialAyah;
    if (targetSurah != null &&
        targetAyah != null &&
        targetSurah >= 1 &&
        targetSurah <= 114 &&
        targetAyah >= 1) {
      try {
        final verseText = MushafSource.verse(targetSurah, targetAyah);
        if (verseText.trim().isNotEmpty) {
          _highlights = [
            HighlightVerse(
              surah: targetSurah,
              verseNumber: targetAyah,
              page: page,
              color: QuranPageThemeService.text(_pageTheme),
            ),
          ];
          _startLivingEffects();
          NucleusService().setQuranContext(
            surahNumber: targetSurah,
            ayahNumber: targetAyah,
            verseText: verseText,
          );
        }
      } catch (_) {
        // A stale bookmark must not prevent the Mushaf reader from opening.
      }
    }

    if (widget.restoreLastPage) {
      _restoreLastPage();
    } else {
      unawaited(ReadingProgressService.saveLastPage(page).catchError((error) {
        debugPrint('MushafScreen: could not save initial page: $error');
      }));
      unawaited(DailyStreakService.recordActivity().catchError((_) {}));
    }
    _restorePageTheme();
    _restoreCustomColors();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleControlsAutoHide());
  }

  void _scheduleControlsAutoHide() {
    _controlsHideTimer?.cancel();
    if (!_readerControlsVisible) return;
    _controlsHideTimer = Timer(_controlsAutoHideDelay, () {
      if (mounted) _setReaderControlsVisible(false);
    });
  }

  Future<void> _setReaderControlsVisible(bool visible) async {
    if (!mounted) return;
    _controlsHideTimer?.cancel();
    if (_readerControlsVisible != visible) {
      setState(() => _readerControlsVisible = visible);
    }
    await SystemChrome.setEnabledSystemUIMode(
      visible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
    if (visible) _scheduleControlsAutoHide();
  }

  Future<void> _toggleReaderControls() =>
      _setReaderControlsVisible(!_readerControlsVisible);

  bool _handleReaderScroll(ScrollNotification notification) {
    if (notification is ScrollStartNotification && notification.dragDetails != null) {
      if (_readerControlsVisible) _setReaderControlsVisible(false);
    }
    return false;
  }

  @override
  void dispose() {
    // Never leave system status/navigation bars hidden after exiting the reader.
    _controlsHideTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _livingPulse.dispose();
    _livingGlow.dispose();
    _mushafZoomController.dispose();
    _pageController.dispose();
    _currentPage.dispose();
    super.dispose();
  }

  void _startLivingEffects() {
    if (_livingPulse.isAnimating && _livingGlow.isAnimating) return;
    _livingPulse.repeat();
    _livingGlow.repeat(reverse: true);
  }

  void _stopLivingEffects() {
    _livingPulse.stop();
    _livingGlow.stop();
    _livingPulse.value = 0;
    _livingGlow.value = 0;
  }

  Future<void> _restorePageTheme() async { final value = await QuranPageThemeService.load(); if (mounted) setState(() => _pageTheme = value); }

  Future<void> _restoreCustomColors() async {
    final colors = await QuranPageThemeService.loadCustomColors();
    if (!mounted) return;
    setState(() {
      _customTextColor = colors.$1;
      _customPageColor = colors.$2;
    });
  }

  Future<void> _chooseCustomColor({required bool textColor}) async {
    final current = textColor
        ? (_customTextColor ?? QuranPageThemeService.text(_pageTheme))
        : (_customPageColor ?? QuranPageThemeService.background(_pageTheme));
    final selected = await showDialog<Color>(
      context: context,
      builder: (_) => MushafColorPickerDialog(
        title: textColor ? 'لون نص القرآن' : 'لون ورق الصفحات',
        initialColor: current,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (textColor) {
        _customTextColor = selected;
      } else {
        _customPageColor = selected;
      }
    });
    await QuranPageThemeService.saveCustomColor(textColor: textColor, color: selected);
  }

  Future<void> _showColorCustomizationSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFF8F1E4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تخصيص ألوان المصحف',
                style: TextStyle(fontFamily: 'Amiri', fontSize: 20,
                  fontWeight: FontWeight.w800, color: Color(0xFF241A12))),
              const SizedBox(height: 8),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: _customTextColor ?? QuranPageThemeService.text(_pageTheme),
                  child: const Icon(Icons.format_color_text_rounded, color: Colors.white),
                ),
                title: const Text('لون نصوص القرآن'),
                subtitle: const Text('تغيير لون جميع الآيات والحروف'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _chooseCustomColor(textColor: true);
                },
              ),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: _customPageColor ?? QuranPageThemeService.background(_pageTheme),
                  child: const Icon(Icons.menu_book_rounded, color: Colors.black54),
                ),
                title: const Text('لون ورق الصفحات'),
                subtitle: const Text('تغيير خلفية صفحات المصحف'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _chooseCustomColor(textColor: false);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFF8F1E4),
                  child: Icon(Icons.auto_awesome_rounded, color: Color(0xFF8C6A2D)),
                ),
                title: const Text('المظاهر الجاهزة'),
                subtitle: const Text('ورقي، أسود، كحلي، أخضر، لؤلؤي وعنبر'),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showPageThemePicker();
                },
              ),
              TextButton.icon(
                onPressed: () async {
                  setState(() {
                    _customTextColor = null;
                    _customPageColor = null;
                  });
                  await QuranPageThemeService.clearCustomColors();
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('استعادة ألوان المظهر الافتراضي'),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Future<void> _showPageThemePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFF8F1E4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'مظهر صفحات المصحف',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF241A12),
                ),
              ),
              const SizedBox(height: 10),
              for (final theme in QuranPageTheme.values)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: QuranPageThemeService.background(theme),
                    child: Icon(
                      _pageTheme == theme
                          ? Icons.check_rounded
                          : Icons.menu_book_rounded,
                      color: QuranPageThemeService.text(theme),
                    ),
                  ),
                  title: Text(
                    QuranPageThemeService.label(theme),
                    style: const TextStyle(
                      fontFamily: 'Amiri',
                      color: Color(0xFF241A12),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: _pageTheme == theme
                      ? const Icon(Icons.check_circle, color: Color(0xFF8C6A2D))
                      : null,
                  onTap: () async {
                    setState(() {
                      _pageTheme = theme;
                      _customTextColor = null;
                      _customPageColor = null;
                    });
                    await QuranPageThemeService.save(theme);
                    await QuranPageThemeService.clearCustomColors();
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _restoreLastPage() async {
    final last = await ReadingProgressService.getLastPage(fallback: _currentPage.value);
    if (!mounted || last == _currentPage.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _goToPage(last);
    });
  }

  void _goToPage(int page) {
    final target = MushafSource.normalizePage(page);
    _pageController.animateToPage(
      target - 1,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _showPagePicker() {
    final controller = TextEditingController(text: '${_currentPage.value}');
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(hintText: '1 - 604'),
          onSubmitted: (_) {
            final value = int.tryParse(controller.text);
            if (value != null) {
              Navigator.pop(context);
              _goToPage(value);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              Navigator.pop(context);
              if (value != null) _goToPage(value);
            },
            child: const Text('انتقال'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }


  void _showSurahIndex() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .78,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Color(0xFFB8A98D),
                  borderRadius: BorderRadius.all(Radius.circular(4)),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'فهرس السور',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'اختر سورة للانتقال إلى أول آياتها',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 11,
                  color: Color(0xFF766A57),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  itemCount: MushafSource.totalSurahs,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, index) {
                    final surah = index + 1;
                    final page = MushafSource.pageForVerse(surah, 1);
                    final name = getSurahNameArabic(surah);
                    return Material(
                      color: const Color(0xFFF2E9D8),
                      borderRadius: BorderRadius.circular(15),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        leading: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _frame),
                          ),
                          child: Text(
                            '$surah',
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          name,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        subtitle: Text(
                          'صفحة $page',
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 11,
                            color: Color(0xFF766A57),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_left_rounded,
                          color: _frame,
                        ),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _goToPage(page);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveAyahCoordinate(int surah, int ayah, Offset position) async {
    final renderObject = _mushafViewportKey.currentContext?.findRenderObject();
    final box = renderObject is RenderBox ? renderObject : null;
    if (box == null || box.size.isEmpty) return;

    final viewportPoint = box.globalToLocal(position);
    final scenePoint = _mushafZoomController.toScene(viewportPoint);

    await AyahCoordinateService.save(
      page: _currentPage.value,
      surah: surah,
      ayah: ayah,
      x: scenePoint.dx,
      y: scenePoint.dy,
      width: box.size.width,
      height: box.size.height,
    );
  }

  void _showAyahMenu(int surah, int ayah, Offset position) {
    final page = _currentPage.value;
    setState(() {
      _highlights = [
        HighlightVerse(
          surah: surah,
          verseNumber: ayah,
          page: page,
          color: const Color(0xFFC8A85B),
        ),
      ];
    });
    _startLivingEffects();

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final local = overlay.globalToLocal(position);

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(local.dx, local.dy, 1, 1),
        Offset.zero & overlay.size,
      ),
      items: const [
        PopupMenuItem(value: 'bookmark', child: Text('حفظ الآية')),
        PopupMenuItem(value: 'clear', child: Text('إلغاء التحديد')),
      ],
    ).then((action) async {
      if (!mounted) return;
      if (action == 'bookmark') {
        final text = MushafSource.verse(surah, ayah);
        await BookmarkService.addBookmark(surah, ayah, text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حفظ الآية في العلامات المرجعية')),
          );
        }
      }
      if (mounted) {
        setState(() => _highlights = const []);
        _stopLivingEffects();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    // Preserve the canonical QCF line/page structure while gently adapting
    // glyph size and page gutters to compact phones and wider displays.
    final pageFontSize = (23.55 * (screenWidth / 400).clamp(.92, 1.08))
        .clamp(21.7, 25.4)
        .toDouble();
    final pageGutter = (screenWidth * .017).clamp(5.0, 8.0).toDouble();
    final quranTextColor = _customTextColor ??
        (_pageTheme == QuranPageTheme.paper
            ? (isDark ? _quranGoldDark : QuranPageThemeService.text(_pageTheme))
            : QuranPageThemeService.text(_pageTheme));
    final pageBackground = _customPageColor ?? QuranPageThemeService.background(_pageTheme);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: pageBackground,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(
              child: MushafNebula(),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_livingPulse, _livingGlow]),
                builder: (context, child) {
                  final selected = _highlights.isNotEmpty;
                  final great = selected && _isGreatVerse(_highlights.first);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      child!,
                      IgnorePointer(
                        child: CustomPaint(
                          painter: LivingAyahPainter(
                            pulse: _livingPulse.value,
                            glow: selected ? .72 + _livingGlow.value * .28 : 0,
                            isGreatVerse: great,
                            isActive: selected,
                          ),
                        ),
                      ),
                    ],
                  );
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _toggleReaderControls,
                  child: RepaintBoundary(
                    child: InteractiveViewer(
                  key: _mushafViewportKey,
                  transformationController: _mushafZoomController,
                  panEnabled: _zoomMode,
                  scaleEnabled: _zoomMode,
                  minScale: 1.0,
                  maxScale: 3.0,
                  boundaryMargin: const EdgeInsets.all(120),
                  constrained: true,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _handleReaderScroll,
                    child: QuranPageView(
                  pageController: _pageController,
                  highlights: _highlights,
                  scrollDirection: Axis.horizontal,
                  pageSnapping: true,
                  pagePadding: EdgeInsets.symmetric(
                    horizontal: pageGutter,
                    vertical: 4,
                  ),
                  // Keep the canonical QCF 604-page line layout, but render
                  // the verse body from its standard Uthmani Unicode field.
                  // The smart-glyph (PUA) path depends on HafsSmart_08.ttf's
                  // private glyph mapping; on devices where that mapping is
                  // unavailable it produces tofu squares. The package's
                  // Unicode Hafs font is bundled separately and is intended
                  // for this standard-text rendering path.
                  isTajweed: true,
                  ayahStyle: QuranTextStyles.tajweedHafsStyle(
                    color: quranTextColor,
                    fontSize: pageFontSize,
                  ),
                  // Preserve canonical QCF positions; customize only their decoration.
                  ayahNumberAlignment: PlaceholderAlignment.middle,
                  ayahNumberBuilder: (context, surahNumber, verseNumber, glyph, isDark) {
                    final markerColor = isDark
                        ? const Color(0xFFD8C49A)
                        : const Color(0xFF8A6A3F);
                    return SizedBox(
                      width: 27,
                      height: 27,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: markerColor.withOpacity(.07),
                          border: Border.all(
                            color: markerColor.withOpacity(.72),
                            width: .85,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            getVerseEndSymbol(verseNumber),
                            textAlign: TextAlign.center,
                            style: QuranTextStyles.hafsStyle(
                              color: markerColor,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  surahHeaderBuilder: (context, surahNumber) {
                    final ornamentColor = isDark
                        ? const Color(0xFFD8C49A)
                        : const Color(0xFF8A6A3F);
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 42),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: ornamentColor.withOpacity(.055),
                          border: Border.symmetric(
                            horizontal: BorderSide(
                              color: ornamentColor.withOpacity(.72),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            Icon(Icons.auto_awesome, size: 13, color: ornamentColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'سُورَةُ ${getSurahNameArabic(surahNumber)}',
                                textAlign: TextAlign.center,
                                style: QuranTextStyles.hafsStyle(
                                  color: quranTextColor,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.auto_awesome, size: 13, color: ornamentColor),
                          ],
                        ),
                      ),
                    );
                  },
                  customHighlightDecoration: (highlightColor) {
                    final pulse = 0.5 + 0.5 * _livingGlow.value;
                    final isGreat = _highlights.isNotEmpty &&
                        _isGreatVerse(_highlights.first);
                    final opacity = isGreat
                        ? 0.12 + pulse * 0.22
                        : 0.10 + pulse * 0.12;
                    return BoxDecoration(
                      color: highlightColor.withOpacity(opacity),
                      borderRadius: BorderRadius.circular(isGreat ? 7 : 4),
                      border: Border.all(
                        color: highlightColor.withOpacity(
                          isGreat ? 0.28 + pulse * 0.34 : 0.12 + pulse * 0.18,
                        ),
                        width: isGreat ? 1.2 : 0.8,
                      ),
                      boxShadow: isGreat
                          ? [
                              BoxShadow(
                                color: highlightColor.withOpacity(0.12 + pulse * 0.12),
                                blurRadius: 8 + pulse * 8,
                              ),
                            ]
                          : null,
                    );
                  },
                  pageBackgroundBuilder: (context, pageContent) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: pageBackground,
                        border: Border.all(color: _frame.withOpacity(.82), width: 1.0),
                        borderRadius: BorderRadius.circular(5),
                        // Avoid a blurred shadow on every QCF page; it can trigger expensive GPU layers.
                      ),
                      child: CustomPaint(
                        foregroundPainter: _MushafPageOrnamentPainter(
                          color: _frame.withOpacity(.78),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: pageBackground,
                            border: Border.all(
                              color: _frame.withOpacity(.30),
                              width: .55,
                            ),
                          ),
                          child: pageContent,
                        ),
                      ),
                    );
                  },
                  onPageChanged: (pageNumber) {
                    final page = MushafSource.normalizePage(pageNumber);
                    _currentPage.value = page;
                    if (_zoomMode) {
                      _mushafZoomController.value = Matrix4.identity();
                    }
                    ReadingProgressService.saveLastPage(page);
                    unawaited(DailyStreakService.recordActivity().catchError((_) {}));
                    if (_highlights.isNotEmpty) {
                      setState(() => _highlights = const []);
                      _stopLivingEffects();
                    }
                  },
                  onDoubleTap: (surah, ayah) {
                    final page = _currentPage.value;
                    setState(() {
                      _highlights = [
                        HighlightVerse(
                          surah: surah,
                          verseNumber: ayah,
                          page: page,
                          color: quranTextColor,
                        ),
                      ];
                    });
                    _startLivingEffects();
                  },
                  onLongPressStart: (surah, ayah, details) {
                    _saveAyahCoordinate(surah, ayah, details.globalPosition);
                    _showAyahMenu(surah, ayah, details.globalPosition);
                  },
                    ),
                  ),
                  ),
                ),
                ),
              ),
            ),
            _topOverlay(),
            Positioned(
              top: 48,
              right: 18,
              child: AnimatedOpacity(
                opacity: _readerControlsVisible ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                child: IgnorePointer(
                  ignoring: !_readerControlsVisible,
                  child: _roundButton(
                    icon: Icons.palette_outlined,
                    onPressed: _showColorCustomizationSheet,
                  ),
                ),
              ),
            ),
            _pageProgress(),
            _bottomOverlay(),
          ],
        ),
      ),
    );
  }

  bool _isGreatVerse(HighlightVerse verse) {
    const great = {
      '1:1', '2:255', '3:190', '24:35',
      '36:1', '55:13', '67:1', '112:1',
    };
    return great.contains('${verse.surah}:${verse.verseNumber}');
  }

  Widget _topOverlay() {
    return Positioned(
      top: 8,
      left: 18,
      right: 18,
      child: AnimatedOpacity(
        opacity: _readerControlsVisible ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: IgnorePointer(
          ignoring: !_readerControlsVisible,
          child: ValueListenableBuilder<int>(
            valueListenable: _currentPage,
            builder: (_, page, __) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _badge('الجزء ${MushafSource.juzForPage(page)}'),
                      const SizedBox(width: 6),
                      _badge(MushafSource.hizbTextForPage(page)),
                    ],
                  ),
                  _badge('المصحف المدني'),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// شريط تنقّل سريع بين جميع صفحات المصحف.
  /// التنقير على الخط أو سحب النقطة يقفز مباشرة إلى الصفحة المقابلة.
  Widget _pageProgress() {
    return Positioned(
      left: 22,
      right: 22,
      bottom: 56,
      child: AnimatedOpacity(
        opacity: _readerControlsVisible ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: IgnorePointer(
          ignoring: !_readerControlsVisible,
          child: ValueListenableBuilder<int>(
            valueListenable: _currentPage,
            builder: (_, page, __) {
              final maxPage = MushafSource.totalPages;
              return Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _paper.withOpacity(0.94),
                    border: Border.all(color: _frame.withOpacity(0.72), width: 0.8),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '$maxPage',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            activeTrackColor: _quranGoldDark,
                            inactiveTrackColor: _frame.withOpacity(0.28),
                            thumbColor: _quranGoldDark,
                            overlayColor: _quranGoldDark.withOpacity(0.16),
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
                            tickMarkShape: SliderTickMarkShape.noTickMark,
                          ),
                          child: Slider(
                            min: 1,
                            max: maxPage.toDouble(),
                            divisions: maxPage - 1,
                            value: page.clamp(1, maxPage).toDouble(),
                            semanticFormatterCallback: (value) =>
                                'صفحة ${value.round()} من $maxPage',
                            onChanged: (value) {
                              _currentPage.value = value.round();
                            },
                            onChangeEnd: (value) {
                              _goToPage(value.round());
                            },
                          ),
                        ),
                      ),
                      Text(
                        '$page',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _bottomOverlay() {
    return Positioned(
      bottom: 8,
      left: 18,
      right: 18,
      child: AnimatedOpacity(
        opacity: _readerControlsVisible ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: IgnorePointer(
          ignoring: !_readerControlsVisible,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _roundButton(
                icon: Icons.chevron_right_rounded,
                onPressed: () => _goToPage(_currentPage.value - 1),
              ),
              _roundButton(
                icon: _zoomMode ? Icons.zoom_out_map_rounded : Icons.zoom_in_rounded,
                onPressed: () {
                  setState(() => _zoomMode = !_zoomMode);
                },
              ),
              _roundButton(
                icon: Icons.center_focus_strong_rounded,
                onPressed: () {
                  _mushafZoomController.value = Matrix4.identity();
                },
              ),
              _roundButton(
                icon: Icons.menu_book_rounded,
                onPressed: _showSurahIndex,
              ),
              _roundButton(
                icon: Icons.tune_rounded,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MushafVariantScreen(
                        initialPage: _currentPage.value,
                      ),
                    ),
                  );
                },
              ),
              GestureDetector(
                onTap: _showPagePicker,
                child: ValueListenableBuilder<int>(
                  valueListenable: _currentPage,
                  builder: (_, page, __) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _paper.withOpacity(0.96),
                      border: Border.all(color: _frame, width: 1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'صفحة $page / ${MushafSource.totalPages}',
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              _roundButton(
                icon: Icons.chevron_left_rounded,
                onPressed: () => _goToPage(_currentPage.value + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: _paper.withOpacity(0.94),
        border: Border.all(color: _frame, width: 0.8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: _paper.withOpacity(0.96),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icon, color: _ink, size: 24),
        ),
      ),
    );
  }
}


/// Fine page-corner ornaments kept outside the QCF text layout.
class _MushafPageOrnamentPainter extends CustomPainter {
  const _MushafPageOrnamentPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 32 || size.height < 32) return;
    final paint = Paint()
      ..color = color.withOpacity(.58)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65;

    const inset = 5.5;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    canvas.drawRect(rect, paint);

    const corner = 13.0;
    final corners = <Offset>[
      Offset(rect.left, rect.top),
      Offset(rect.right, rect.top),
      Offset(rect.left, rect.bottom),
      Offset(rect.right, rect.bottom),
    ];
    for (var i = 0; i < corners.length; i++) {
      final point = corners[i];
      final sx = i.isEven ? 1.0 : -1.0;
      final sy = i < 2 ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(point.dx + sx * corner, point.dy)
        ..quadraticBezierTo(
          point.dx + sx * 2.5,
          point.dy + sy * 2.5,
          point.dx,
          point.dy + sy * corner,
        )
        ..moveTo(point.dx + sx * 4, point.dy + sy * 4)
        ..lineTo(point.dx + sx * 7, point.dy + sy * 7);
      canvas.drawPath(path, paint);
      canvas.drawCircle(
        Offset(point.dx + sx * 2.2, point.dy + sy * 2.2),
        1.15,
        Paint()..color = color.withOpacity(.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MushafPageOrnamentPainter oldDelegate) =>
      oldDelegate.color != color;
}
