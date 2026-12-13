import 'package:flutter/material.dart';
import '../experience/luma_screen_experience.dart';
import '../experience/luma_content_motion.dart';
import 'chat_screen.dart';
import 'quran_screen.dart';
import 'abjad_screen.dart';
import 'training_screen.dart';
import 'miracles_screen.dart';
import 'stats_screen.dart';
import 'compare_screen.dart';
import 'help_screen.dart';
import 'about_screen.dart';
import 'nucleus_screen.dart';
import 'sovereign_hub_screen.dart';
import 'cosmic_services_screen.dart';
import 'ai_advanced_screen.dart';
import 'personalization_screen.dart';
import 'player_profile_screen.dart';
import 'advanced_search_screen.dart';
import 'favorites_screen.dart';
import 'recitation_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _getScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: Theme.of(context).colorScheme.surface,
        indicatorColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat), label: 'محادثة'),
          NavigationDestination(icon: Icon(Icons.book), label: 'قرآن'),
          NavigationDestination(icon: Icon(Icons.calculate), label: 'جمل'),
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'المزيد'),
        ],
      ),
    );
  }

  Widget _getScreen() {
    switch (_index) {
      case 0: return const LumaScreenExperience(preset: LumaMotionPreset.conversation, screenId: 'chat', child: ChatScreen());
      case 1: return const QuranScreen();
      case 2: return const LumaScreenExperience(preset: LumaMotionPreset.tool, screenId: 'abjad', child: AbjadCalculatorScreen());
      case 3: return const LumaScreenExperience(screenId: 'more', child: MoreScreen());
      default: return const ChatScreen();
    }
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(title: const Text('المزيد')),
      body: GridView.count(crossAxisCount: 3, padding: const EdgeInsets.all(12), children: [
        _buildTile(context, '🧠 تدريب', Icons.model_training, const TrainingScreen()),
        _buildTile(context, 'إعجاز', Icons.auto_awesome, const MiraclesScreen()),
        _buildTile(context, 'إحصائيات', Icons.bar_chart, const StatsScreen()),
        _buildTile(context, 'مقارنة', Icons.compare_arrows, const CompareScreen()),
        _buildTile(context, 'نواة', Icons.psychology, const NucleusScreen()),
        _buildTile(context, 'سيادة', Icons.hub, const SovereignHubScreen()),
        _buildTile(context, 'كونية', Icons.rocket_launch, const CosmicServicesScreen()),
        _buildTile(context, 'ذكاء', Icons.memory, const AIAdvancedScreen()),
        _buildTile(context, 'تخصيص', Icons.palette, const PersonalizationScreen()),
        _buildTile(context, 'ملفي', Icons.person, const PlayerProfileScreen()),
        _buildTile(context, 'بحث', Icons.search, const AdvancedSearchScreen()),
        _buildTile(context, 'مفضلة', Icons.favorite, const FavoritesScreen()),
        _buildTile(context, 'تلاوة', Icons.play_circle, const RecitationScreen()),
        _buildTile(context, 'مساعدة', Icons.help, const HelpScreen()),
        _buildTile(context, 'حول', Icons.info, const AboutScreen()),
      ]),
    );
  }

  Widget _buildTile(BuildContext context, String label, IconData icon, Widget screen) {
    return LumaPressMotion(
      child: Card(
        color: Theme.of(context).colorScheme.surface,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LumaScreenExperience(child: screen, screenId: label))),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 32),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
