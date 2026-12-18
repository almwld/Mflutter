import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Rendering backends used by the LUMA experience layer.
/// Rive/Lottie run in Flutter; lumaGl is hosted in a dedicated WebView surface.
enum LumaRenderer { rive, lottie, lumaGl, flutter }

enum LumaQualityTier { high, balanced, low, powerSave }

/// Per-screen presentation mode. Fixed is the untouched original interface.
enum LumaDisplayMode { fixed, animated }

enum LumaPhysicsProfile { none, particles, orbital, fluid, knowledgeGraph }

enum LumaInteractionProfile {
  tapReveal,
  longPressPin,
  dragExplore,
  orbitSelect,
  letterCalculate,
  knowledgeExpand,
  rippleOnTouch,
  commandActivate,
  conversation,
  adaptiveCards,
}

@immutable
class LumaTemplateDefinition {
  const LumaTemplateDefinition({
    required this.id,
    required this.title,
    required this.section,
    required this.screenPath,
    required this.renderer,
    required this.physics,
    required this.interaction,
    required this.quality,
    this.assetPath,
    this.assetImported = false,
    this.preserveSourceText = false,
  });

  final String id;
  final String title;
  final String section;
  final String screenPath;
  final LumaRenderer renderer;
  final LumaPhysicsProfile physics;
  final LumaInteractionProfile interaction;
  final LumaQualityTier quality;
  final String? assetPath;

  /// The checked-in motion layer is Lottie even when the intended scene
  /// renderer metadata points to Rive or the dedicated GPU surface.
  LumaRenderer get motionRenderer => assetPath == null ? renderer : LumaRenderer.lottie;

  /// True when the corresponding bundled motion file is present and attributed.
  final bool assetImported;

  /// Quran quotations and source text may be presented, never rewritten by motion.
  final bool preserveSourceText;
}

/// 60 LUMA template slots mapped to existing Mudabbir screens.
/// Each entry selects a screen-specific opaque LUMA presentation preset and
/// its bundled motion composition. These are 60 reusable presentation systems,
/// not 60 new navigation routes. The renderer selects the visual scene backend;
/// physics profiles dispatch to native Jolt or XPBD/FEM, with Dart fallback.
abstract final class LumaTemplateCatalog {
  static const List<LumaTemplateDefinition> all = [
    // 1–10: astronomy, zodiac, elements and cosmic exploration.
    LumaTemplateDefinition(id: 'cosmos_starfield', title: 'فضاء النجوم', section: 'الفلك', screenPath: 'lib/presentation/screens/star_sky_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.particles, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/cosmos_starfield.json', assetImported: true),
    LumaTemplateDefinition(id: 'cosmos_constellation', title: 'الكوكبات النجمية', section: 'الفلك', screenPath: 'lib/presentation/screens/star_sky_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/cosmos_constellation.json', assetImported: true),
    LumaTemplateDefinition(id: 'planet_orbits', title: 'مدارات الكواكب', section: 'الفلك', screenPath: 'lib/presentation/screens/planets_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.orbital, interaction: LumaInteractionProfile.orbitSelect, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/planet_orbits.json', assetImported: true),
    LumaTemplateDefinition(id: 'planet_detail_cards', title: 'بطاقات الكواكب', section: 'الفلك', screenPath: 'lib/presentation/screens/planets_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/planet_detail_cards.json', assetImported: true),
    LumaTemplateDefinition(id: 'zodiac_wheel', title: 'دائرة الأبراج', section: 'الأبراج', screenPath: 'lib/presentation/screens/zodiac_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.orbital, interaction: LumaInteractionProfile.orbitSelect, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/zodiac_wheel.json', assetImported: true),
    LumaTemplateDefinition(id: 'zodiac_sign_cards', title: 'بطاقات الأبراج', section: 'الأبراج', screenPath: 'lib/presentation/screens/zodiac_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/zodiac_sign_cards.json', assetImported: true),
    LumaTemplateDefinition(id: 'cosmic_dashboard', title: 'لوحة الخدمات الكونية', section: 'الفلك', screenPath: 'lib/presentation/screens/cosmic_services_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.orbital, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/cosmic_dashboard.json', assetImported: true),
    LumaTemplateDefinition(id: 'cosmic_cycles', title: 'دورات الحركة الكونية', section: 'الفلك', screenPath: 'lib/presentation/screens/cosmic_services_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.orbital, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/cosmic_cycles.json', assetImported: true),
    LumaTemplateDefinition(id: 'four_elements', title: 'العناصر الأربعة', section: 'العناصر', screenPath: 'lib/presentation/screens/elements_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/four_elements.json', assetImported: true),
    LumaTemplateDefinition(id: 'elemental_flow', title: 'تفاعل العناصر', section: 'العناصر', screenPath: 'lib/presentation/screens/elements_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.fluid, interaction: LumaInteractionProfile.rippleOnTouch, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/elemental_flow.json', assetImported: true),

    // 11–20: Abjad, letters, numbers and the existing knowledge explorer.
    LumaTemplateDefinition(id: 'abjad_calculator', title: 'حاسبة الجُمّل', section: 'الجُمّل', screenPath: 'lib/presentation/screens/abjad_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.letterCalculate, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/abjad_calculator.json', assetImported: true),
    LumaTemplateDefinition(id: 'abjad_value_flow', title: 'تدفق قيم الحروف', section: 'الجُمّل', screenPath: 'lib/presentation/screens/abjad_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.letterCalculate, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/abjad_value_flow.json', assetImported: true),
    LumaTemplateDefinition(id: 'abjad_relationships', title: 'روابط الحروف والقيم', section: 'الجُمّل', screenPath: 'lib/presentation/screens/abjad_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.knowledgeExpand, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/abjad_relationships.json', assetImported: true),
    LumaTemplateDefinition(id: 'letter_atlas', title: 'أطلس الحروف', section: 'الحروف', screenPath: 'lib/presentation/screens/letters_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/letter_atlas.json', assetImported: true),
    LumaTemplateDefinition(id: 'letter_morph', title: 'تحولات الحروف', section: 'الحروف', screenPath: 'lib/presentation/screens/letters_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/letter_morph.json', assetImported: true),
    LumaTemplateDefinition(id: 'number_patterns', title: 'أنماط الأعداد', section: 'الأعداد', screenPath: 'lib/presentation/screens/numbers_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.particles, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/number_patterns.json', assetImported: true),
    LumaTemplateDefinition(id: 'number_relations', title: 'علاقات الأعداد', section: 'الأعداد', screenPath: 'lib/presentation/screens/numbers_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.knowledgeExpand, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/number_relations.json', assetImported: true),
    LumaTemplateDefinition(id: 'knowledge_explorer', title: 'مستكشف المعرفة', section: 'المعرفة', screenPath: 'lib/presentation/screens/occult_explorer_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/knowledge_explorer.json', assetImported: true),
    LumaTemplateDefinition(id: 'knowledge_constellation', title: 'كوكبة المعارف', section: 'المعرفة', screenPath: 'lib/presentation/screens/occult_explorer_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.particles, interaction: LumaInteractionProfile.knowledgeExpand, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/knowledge_constellation.json', assetImported: true),
    LumaTemplateDefinition(id: 'comparison_links', title: 'مقارنة الروابط', section: 'المعرفة', screenPath: 'lib/presentation/screens/compare_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/comparison_links.json', assetImported: true),

    // 21–30: Islamic knowledge cards. Quran source text is immutable.
    LumaTemplateDefinition(id: 'divine_names_gallery', title: 'معرض الأسماء الحسنى', section: 'الأسماء الحسنى', screenPath: 'lib/presentation/screens/divine_names_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/divine_names_gallery.json', assetImported: true),
    LumaTemplateDefinition(id: 'divine_name_focus', title: 'بطاقة الاسم المختار', section: 'الأسماء الحسنى', screenPath: 'lib/presentation/screens/divine_names_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.longPressPin, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/divine_name_focus.json', assetImported: true),
    LumaTemplateDefinition(id: 'insight_cards', title: 'بطاقات البصيرة', section: 'البصيرة', screenPath: 'lib/presentation/screens/insight_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/insight_cards.json', assetImported: true),
    LumaTemplateDefinition(id: 'insight_network', title: 'شبكة البصائر', section: 'البصيرة', screenPath: 'lib/presentation/screens/insight_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.knowledgeExpand, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/insight_network.json', assetImported: true),
    LumaTemplateDefinition(id: 'miracle_explorer', title: 'مستكشف الإعجاز', section: 'العلوم', screenPath: 'lib/presentation/screens/miracles_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/miracle_explorer.json', assetImported: true),
    LumaTemplateDefinition(id: 'science_cards', title: 'بطاقات العلوم', section: 'العلوم', screenPath: 'lib/presentation/screens/miracles_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/science_cards.json', assetImported: true),
    LumaTemplateDefinition(id: 'companion_dashboard', title: 'لوحة الرفيق', section: 'الرفيق الإسلامي', screenPath: 'lib/presentation/screens/daily_verse_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/companion_dashboard.json', assetImported: true),
    LumaTemplateDefinition(id: 'companion_progress', title: 'تقدم الرفيق', section: 'الرفيق الإسلامي', screenPath: 'lib/presentation/screens/daily_verse_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/companion_progress.json', assetImported: true),
    LumaTemplateDefinition(id: 'daily_verse_card', title: 'بطاقة آية اليوم', section: 'القرآن والتدبر', screenPath: 'lib/presentation/screens/daily_verse_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, preserveSourceText: true, assetPath: 'assets/luma/templates/daily_verse_card.json', assetImported: true),
    LumaTemplateDefinition(id: 'great_verses_gallery', title: 'معرض الآيات العظيمة', section: 'القرآن والتدبر', screenPath: 'lib/presentation/screens/great_verses_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, preserveSourceText: true, assetPath: 'assets/luma/templates/great_verses_gallery.json', assetImported: true),

    // 31–40: agents, local AI, chat and the central nucleus.
    LumaTemplateDefinition(id: 'chat_conversation', title: 'تجربة المحادثة', section: 'المحادثة', screenPath: 'lib/presentation/screens/chat/chat_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.conversation, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/chat_conversation.json', assetImported: true),
    LumaTemplateDefinition(id: 'chat_message_flow', title: 'تدفق الرسائل', section: 'المحادثة', screenPath: 'lib/presentation/screens/chat_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.conversation, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/chat_message_flow.json', assetImported: true),
    LumaTemplateDefinition(id: 'agents_gallery', title: 'معرض الوكلاء', section: 'الوكلاء', screenPath: 'lib/presentation/screens/agents/agent_console_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/agents_gallery.json', assetImported: true),
    LumaTemplateDefinition(id: 'agents_network', title: 'شبكة الوكلاء', section: 'الوكلاء', screenPath: 'lib/presentation/screens/agents/agent_console_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/agents_network.json', assetImported: true),
    LumaTemplateDefinition(id: 'agent_console', title: 'مركز تحكم الوكيل', section: 'الوكلاء', screenPath: 'lib/presentation/screens/agents/agent_console_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.commandActivate, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/agent_console.json', assetImported: true),
    LumaTemplateDefinition(id: 'agent_task_flow', title: 'مسار تنفيذ المهام', section: 'الوكلاء', screenPath: 'lib/presentation/screens/agents/agent_console_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.commandActivate, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/agent_task_flow.json', assetImported: true),
    LumaTemplateDefinition(id: 'ai_model_space', title: 'مساحة النماذج المحلية', section: 'الذكاء الاصطناعي', screenPath: 'lib/presentation/screens/ai_advanced_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/ai_model_space.json', assetImported: true),
    LumaTemplateDefinition(id: 'nucleus_core', title: 'نواة مُدبّر', section: 'النواة', screenPath: 'lib/presentation/screens/nucleus_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.particles, interaction: LumaInteractionProfile.knowledgeExpand, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/nucleus_core.json', assetImported: true),
    LumaTemplateDefinition(id: 'sovereign_hub', title: 'مركز السيادة', section: 'مركز التحكم', screenPath: 'lib/presentation/screens/sovereign_hub_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.commandActivate, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/sovereign_hub.json', assetImported: true),
    LumaTemplateDefinition(id: 'training_lab', title: 'مختبر التدريب', section: 'التدريب', screenPath: 'lib/presentation/screens/training_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/training_lab.json', assetImported: true),

    // 41–50: community, profile, progress and personalization.
    LumaTemplateDefinition(id: 'community_stream', title: 'تدفق المجتمع', section: 'المجتمع', screenPath: 'lib/presentation/screens/community_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/community_stream.json', assetImported: true),
    LumaTemplateDefinition(id: 'community_connections', title: 'روابط المجتمع', section: 'المجتمع', screenPath: 'lib/presentation/screens/community_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/community_connections.json', assetImported: true),
    LumaTemplateDefinition(id: 'challenge_progress', title: 'تقدم التحديات', section: 'التحديات', screenPath: 'lib/presentation/screens/challenges_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/challenge_progress.json', assetImported: true),
    LumaTemplateDefinition(id: 'leaderboard_ranks', title: 'لوحة الترتيب', section: 'الإنجازات', screenPath: 'lib/presentation/screens/leaderboard_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/leaderboard_ranks.json', assetImported: true),
    LumaTemplateDefinition(id: 'favorites_shelf', title: 'رف المفضلة', section: 'المفضلة', screenPath: 'lib/presentation/screens/favorites_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.longPressPin, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/favorites_shelf.json', assetImported: true),
    LumaTemplateDefinition(id: 'profile_identity', title: 'الملف الشخصي', section: 'الملف الشخصي', screenPath: 'lib/presentation/screens/player_profile_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/profile_identity.json', assetImported: true),
    LumaTemplateDefinition(id: 'statistics_dashboard', title: 'لوحة الإحصاءات', section: 'الإحصاءات', screenPath: 'lib/presentation/screens/stats_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/statistics_dashboard.json', assetImported: true),
    LumaTemplateDefinition(id: 'customize_palette', title: 'تخصيص المظهر', section: 'التخصيص', screenPath: 'lib/presentation/screens/customize_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/customize_palette.json', assetImported: true),
    LumaTemplateDefinition(id: 'personalization_controls', title: 'إعدادات التجربة', section: 'التخصيص', screenPath: 'lib/presentation/screens/personalization_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.commandActivate, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/personalization_controls.json', assetImported: true),
    LumaTemplateDefinition(id: 'settings_controls', title: 'مركز الإعدادات', section: 'الإعدادات', screenPath: 'lib/presentation/screens/settings/settings_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.commandActivate, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/settings_controls.json', assetImported: true),

    // 51–60: search, device tools, video workflow and app support.
    LumaTemplateDefinition(id: 'advanced_search', title: 'البحث المتقدم', section: 'البحث', screenPath: 'lib/presentation/screens/advanced_search_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/advanced_search.json', assetImported: true),
    LumaTemplateDefinition(id: 'technology_explorer', title: 'مستكشف التقنيات', section: 'الأدوات', screenPath: 'lib/presentation/screens/advanced_tech_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/technology_explorer.json', assetImported: true),
    LumaTemplateDefinition(id: 'ar_lens_space', title: 'عدسة الواقع المعزز', section: 'أدوات الجهاز', screenPath: 'lib/presentation/screens/device/ar_lens_screen.dart', renderer: LumaRenderer.lumaGl, physics: LumaPhysicsProfile.particles, interaction: LumaInteractionProfile.dragExplore, quality: LumaQualityTier.low, assetPath: 'assets/luma/templates/ar_lens_space.json', assetImported: true),
    LumaTemplateDefinition(id: 'gaze_calibration', title: 'معايرة تتبع النظر', section: 'أدوات الجهاز', screenPath: 'lib/presentation/screens/device/gaze_tracking_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/gaze_calibration.json', assetImported: true),
    LumaTemplateDefinition(id: 'video_studio_timeline', title: 'استوديو الفيديو', section: 'الاستوديو', screenPath: 'lib/presentation/screens/video_studio_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/video_studio_timeline.json', assetImported: true),
    LumaTemplateDefinition(id: 'template_gallery', title: 'معرض قوالب LUMA', section: 'الأدوات', screenPath: 'lib/presentation/screens/luma_template_gallery_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.knowledgeGraph, interaction: LumaInteractionProfile.adaptiveCards, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/template_gallery.json', assetImported: true),
    LumaTemplateDefinition(id: 'more_tools_grid', title: 'شبكة الأدوات', section: 'الأدوات', screenPath: 'lib/presentation/screens/home_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/more_tools_grid.json', assetImported: true),
    LumaTemplateDefinition(id: 'splash_transition', title: 'انتقال بدء التطبيق', section: 'النظام', screenPath: 'lib/presentation/screens/splash_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/splash_transition.json', assetImported: true),
    LumaTemplateDefinition(id: 'help_guide', title: 'دليل المساعدة', section: 'الدعم', screenPath: 'lib/presentation/screens/help_screen.dart', renderer: LumaRenderer.rive, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.high, assetPath: 'assets/luma/templates/help_guide.json', assetImported: true),
    LumaTemplateDefinition(id: 'about_identity', title: 'هوية التطبيق', section: 'حول التطبيق', screenPath: 'lib/presentation/screens/about_screen.dart', renderer: LumaRenderer.lottie, physics: LumaPhysicsProfile.none, interaction: LumaInteractionProfile.tapReveal, quality: LumaQualityTier.balanced, assetPath: 'assets/luma/templates/about_identity.json', assetImported: true),
  ];

  static final Map<String, LumaTemplateDefinition> byId = {
    for (final template in all) template.id: template,
  };

  static List<LumaTemplateDefinition> forScreen(String screenPath) =>
      all.where((template) => template.screenPath == screenPath).toList(growable: false);

  static const Map<String, String> defaultTemplateIdsByScreenId = {
    'star_sky_screen': 'cosmos_starfield',
    'planets_screen': 'planet_orbits',
    'zodiac_screen': 'zodiac_wheel',
    'cosmic_services_screen': 'cosmic_dashboard',
    'elements_screen': 'elemental_flow',
    'abjad_screen': 'abjad_calculator',
    'letters_screen': 'letter_atlas',
    'numbers_screen': 'number_patterns',
    'occult_explorer_screen': 'knowledge_explorer',
    'compare_screen': 'comparison_links',
    'divine_names_screen': 'divine_names_gallery',
    'insight_screen': 'insight_cards',
    'miracles_screen': 'miracle_explorer',
    'daily_verse_screen': 'daily_verse_card',
    'great_verses_screen': 'great_verses_gallery',
    'chat_chat_screen': 'chat_conversation',
    'chat_screen': 'chat_message_flow',
    'agent_console_screen': 'agents_gallery',
    'ai_advanced_screen': 'ai_model_space',
    'nucleus_screen': 'nucleus_core',
    'sovereign_hub_screen': 'sovereign_hub',
    'training_screen': 'training_lab',
    'community_screen': 'community_stream',
    'challenges_screen': 'challenge_progress',
    'leaderboard_screen': 'leaderboard_ranks',
    'favorites_screen': 'favorites_shelf',
    'player_profile_screen': 'profile_identity',
    'stats_screen': 'statistics_dashboard',
    'customize_screen': 'customize_palette',
    'personalization_screen': 'personalization_controls',
    'settings_screen': 'settings_controls',
    'advanced_search_screen': 'advanced_search',
    'advanced_tech_screen': 'technology_explorer',
    'ar_lens_screen': 'ar_lens_space',
    'gaze_tracking_screen': 'gaze_calibration',
    'video_studio_screen': 'video_studio_timeline',
    'home_screen': 'more_tools_grid',
    'luma_template_gallery_screen': 'template_gallery',
    'splash_screen': 'splash_transition',
    'help_screen': 'help_guide',
    'about_screen': 'about_identity',
  };

  static String screenIdForPath(String screenPath) {
    final relativePath = screenPath.replaceFirst(
      'lib/presentation/screens/',
      '',
    );
    return switch (relativePath) {
      'chat/chat_screen.dart' => 'chat_chat_screen',
      'agents/agents_screen.dart' => 'agents_screen',
      'agents/agent_console_screen.dart' => 'agent_console_screen',
      'settings/settings_screen.dart' => 'settings_screen',
      'device/ar_lens_screen.dart' => 'ar_lens_screen',
      'device/gaze_tracking_screen.dart' => 'gaze_tracking_screen',
      _ => relativePath.replaceFirst('.dart', '').replaceAll('/', '_'),
    };
  }

  static String? defaultTemplateIdForScreen(String? screenId) =>
      screenId == null ? null : defaultTemplateIdsByScreenId[screenId];

  static bool get hasUniqueIds => byId.length == all.length;
}

/// One visible template can be active per navigation surface. Each screen
/// owns a registration so nested routes and IndexedStack tabs restore the
/// previous screen when the foreground route is removed.
@immutable
class _LumaActivation {
  const _LumaActivation({
    required this.templateId,
    required this.visible,
    required this.order,
  });

  final String templateId;
  final bool visible;
  final int order;
}

class LumaController extends ChangeNotifier {
  LumaController() {
    _restoreTemplateSelections();
  }

  static const _selectionPreferenceKey = 'luma.template_selections.v1';
  static const _qualityPreferenceKey = 'luma.quality.v1';
  static const _displayPreferenceKey = 'luma.display_modes.v1';
  LumaQualityTier _quality = LumaQualityTier.balanced;
  final Map<Object, _LumaActivation> _activations = <Object, _LumaActivation>{};
  int _activationOrder = 0;
  final Map<String, String> _selectedTemplatesByScreen = <String, String>{};
  final Set<String> _lumaEnabledScreens = <String>{};
  final Set<String> _userTouchedDisplayScreens = <String>{};
  bool _pendingDisplayWrite = false;
  final Set<String> _userTouchedScreens = <String>{};
  bool _userTouchedQuality = false;
  bool _disposed = false;
  bool _preferencesRestored = false;
  bool _pendingTemplateWrite = false;
  bool _pendingQualityWrite = false;
  Future<void> _preferenceWrites = Future<void>.value();

  Future<void> _restoreTemplateSelections() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (_disposed) return;
      final saved = preferences.getStringList(_selectionPreferenceKey) ?? const [];
      final savedQuality = preferences.getString(_qualityPreferenceKey);
      final savedDisplayScreens =
          preferences.getStringList(_displayPreferenceKey) ?? const <String>[];
      for (final screenId in savedDisplayScreens) {
        if (!_userTouchedDisplayScreens.contains(screenId)) {
          _lumaEnabledScreens.add(screenId);
        }
      }
      for (final tier in LumaQualityTier.values) {
        if (!_userTouchedQuality && tier.name == savedQuality) {
          _quality = tier;
          break;
        }
      }
      for (final entry in saved) {
        final separator = entry.indexOf('=');
        if (separator <= 0 || separator == entry.length - 1) continue;
        final screenId = entry.substring(0, separator);
        final templateId = entry.substring(separator + 1);
        final template = LumaTemplateCatalog.byId[templateId];
        if (template != null &&
            LumaTemplateCatalog.screenIdForPath(template.screenPath) == screenId) {
          if (!_userTouchedScreens.contains(screenId)) {
            _selectedTemplatesByScreen.putIfAbsent(screenId, () => templateId);
          }
        }
      }
      if (!_disposed) notifyListeners();
    } catch (_) {
      // The in-memory defaults remain available if local preferences fail.
    } finally {
      // Do not persist a partial selection map while the saved preferences
      // are still being restored. Flush any user changes after restoration.
      _preferencesRestored = true;
      if (_pendingTemplateWrite) {
        _pendingTemplateWrite = false;
        _persistTemplateSelections();
      }
      if (_pendingQualityWrite) {
        _pendingQualityWrite = false;
        _persistQuality();
      }
      if (_pendingDisplayWrite) {
        _pendingDisplayWrite = false;
        _persistDisplayModes();
      }
    }
  }

  Future<void> _queuePreferenceWrite(
    Future<void> Function() write,
  ) {
    final next = _preferenceWrites.then((_) async {
      if (_disposed) return;
      try {
        await write();
      } catch (_) {
        // Preference persistence is best-effort and never blocks the UI.
      }
    });
    _preferenceWrites = next;
    return next;
  }

  Future<void> _persistTemplateSelections() {
    if (!_preferencesRestored) {
      _pendingTemplateWrite = true;
      return Future<void>.value();
    }
    return _queuePreferenceWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      final entries = _selectedTemplatesByScreen.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .toList(growable: false);
      await preferences.setStringList(_selectionPreferenceKey, entries);
    });
  }

  Future<void> _persistQuality() {
    if (!_preferencesRestored) {
      _pendingQualityWrite = true;
      return Future<void>.value();
    }
    return _queuePreferenceWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_qualityPreferenceKey, _quality.name);
    });
  }

  Future<void> _persistDisplayModes() {
    if (!_preferencesRestored) {
      _pendingDisplayWrite = true;
      return Future<void>.value();
    }
    return _queuePreferenceWrite(() async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(
        _displayPreferenceKey,
        _lumaEnabledScreens.toList(growable: false),
      );
    });
  }

  bool isLumaEnabledForScreen(String? screenId) =>
      screenId != null && _lumaEnabledScreens.contains(screenId);

  LumaDisplayMode displayModeForScreen(String? screenId) =>
      isLumaEnabledForScreen(screenId)
          ? LumaDisplayMode.animated
          : LumaDisplayMode.fixed;

  void setLumaEnabledForScreen({
    required String screenId,
    required bool enabled,
  }) {
    final changed = enabled
        ? _lumaEnabledScreens.add(screenId)
        : _lumaEnabledScreens.remove(screenId);
    if (!changed) return;
    _userTouchedDisplayScreens.add(screenId);
    notifyListeners();
    _persistDisplayModes();
  }

  void toggleDisplayMode(String screenId) {
    setLumaEnabledForScreen(
      screenId: screenId,
      enabled: !isLumaEnabledForScreen(screenId),
    );
  }

  String? templateForScreen(String? screenId) {
    if (screenId == null) return null;
    return _selectedTemplatesByScreen[screenId] ??
        LumaTemplateCatalog.defaultTemplateIdForScreen(screenId);
  }

  void selectTemplateForScreen({
    required String screenId,
    required String templateId,
  }) {
    final template = LumaTemplateCatalog.byId[templateId];
    if (template == null) {
      throw ArgumentError.value(templateId, 'templateId', 'Unknown LUMA template');
    }
    final templateScreenId =
        LumaTemplateCatalog.screenIdForPath(template.screenPath);
    if (templateScreenId != screenId) {
      throw ArgumentError.value(
        screenId,
        'screenId',
        'Template $templateId belongs to $templateScreenId',
      );
    }
    if (_selectedTemplatesByScreen[screenId] == templateId) return;
    _userTouchedScreens.add(screenId);
    _selectedTemplatesByScreen[screenId] = templateId;
    notifyListeners();
    _persistTemplateSelections();
  }

  void resetTemplateForScreen(String screenId) {
    _userTouchedScreens.add(screenId);
    final changed = _selectedTemplatesByScreen.remove(screenId) != null;
    if (changed) notifyListeners();
    // Persist even when restoration has not completed yet: a reset issued
    // during startup must not resurrect an older saved selection.
    _persistTemplateSelections();
  }

  LumaQualityTier get quality => _quality;

  _LumaActivation? get _foregroundActivation {
    _LumaActivation? foreground;
    for (final activation in _activations.values) {
      if (!activation.visible) continue;
      if (foreground == null || activation.order > foreground.order) {
        foreground = activation;
      }
    }
    return foreground;
  }

  String? get activeTemplateId => _foregroundActivation?.templateId;
  bool get sceneVisible => _foregroundActivation != null;
  LumaTemplateDefinition? get activeTemplate {
    final id = activeTemplateId;
    return id == null ? null : LumaTemplateCatalog.byId[id];
  }

  void activate(String templateId, {required Object owner, bool notify = true}) {
    if (!LumaTemplateCatalog.byId.containsKey(templateId)) {
      throw ArgumentError.value(templateId, 'templateId', 'Unknown LUMA template');
    }
    _activations[owner] = _LumaActivation(
      templateId: templateId,
      visible: true,
      order: ++_activationOrder,
    );
    if (notify) notifyListeners();
  }

  void setVisible(bool visible, {required Object owner, bool notify = true}) {
    final current = _activations[owner];
    if (current == null || current.visible == visible) return;
    _activations[owner] = _LumaActivation(
      templateId: current.templateId,
      visible: visible,
      order: visible ? ++_activationOrder : current.order,
    );
    if (notify) notifyListeners();
  }

  void setQuality(LumaQualityTier quality) {
    if (_quality == quality) return;
    _userTouchedQuality = true;
    _quality = quality;
    notifyListeners();
    _persistQuality();
  }

  void deactivate({required Object owner, bool notify = true}) {
    if (_activations.remove(owner) == null) return;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
