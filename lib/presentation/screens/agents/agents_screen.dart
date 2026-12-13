import '../../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';

import 'agent_console_screen.dart';

/// Entry point retained for existing routes and navigation.
class AgentsScreen extends StatelessWidget {
  const AgentsScreen({super.key});

  @override
  Widget build(BuildContext context) => LumaScreenExperience(screenId: 'agents_screen', preset: LumaMotionPreset.conversation, child: const AgentConsoleScreen());
}
