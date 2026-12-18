import '../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';

/// Local storyboard workbench. Cloud generation is intentionally unavailable
/// until a trusted backend and billing confirmation flow are configured.
class VideoStudioScreen extends StatefulWidget {
  const VideoStudioScreen({super.key});

  @override
  State<VideoStudioScreen> createState() => _VideoStudioScreenState();
}

class _VideoStudioScreenState extends State<VideoStudioScreen> {
  final TextEditingController _promptController = TextEditingController();
  String _aspectRatio = '16:9';
  String _duration = '5s';
  String _resolution = '720p';
  bool _storyboardReady = false;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _buildStoryboard() {
    if (_promptController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب فكرة الفيديو أولاً')),
      );
      return;
    }
    setState(() => _storyboardReady = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return LumaScreenExperience(
      screenId: 'video_studio_screen',
      preset: LumaMotionPreset.tool,
      lumaContentBuilder: (context) => SizedBox.expand(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'مختبر صناعة المشهد',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _promptController,
                minLines: 3,
                maxLines: 6,
                maxLength: 6000,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(
                  hintText: 'صف الموضوع والمكان والحركة والإضاءة...',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_storyboardReady) setState(() => _storyboardReady = false);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _choiceField(
                    label: 'الأبعاد',
                    value: _aspectRatio,
                    values: const ['16:9', '9:16', '1:1', '4:3', '3:4', '21:9'],
                    onChanged: (value) => setState(() => _aspectRatio = value),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _choiceField(
                    label: 'المدة',
                    value: _duration,
                    values: const ['5s', '10s'],
                    onChanged: (value) => setState(() => _duration = value),
                  )),
                ],
              ),
              const SizedBox(height: 10),
              _choiceField(
                label: 'الدقة',
                value: _resolution,
                values: const ['720p', '1080p', '540p', '360p'],
                onChanged: (value) => setState(() => _resolution = value),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _buildStoryboard,
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('بناء تسلسل المشاهد'),
              ),
              if (_storyboardReady) ...[
                const SizedBox(height: 18),
                _shotCard(context, '01', 'التأسيس', 'تقديم الموضوع وبناء التكوين البصري.', Icons.landscape_outlined),
                _shotCard(context, '02', 'الحركة', 'انتقال الكاميرا والعناصر مع استمرارية المشهد.', Icons.motion_photos_on_outlined),
                _shotCard(context, '03', 'الخاتمة', 'تثبيت الفكرة في تكوين ختامي واضح.', Icons.flag_outlined),
                Card(
                  color: colors.surface.withOpacity(.88),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Ray 3.2 • $_duration • $_resolution • $_aspectRatio',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'المخطط محلي للمراجعة؛ لا يوجد توليد سحابي أو رفع للملفات.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
      child: Scaffold(
      appBar: AppBar(title: const Text('استوديو الفيديو الذكي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.movie_creation_outlined, color: colors.onPrimaryContainer, size: 30),
                const SizedBox(height: 10),
                Text(
                  'من الفكرة إلى خطة تصوير',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اكتب وصف المشهد وحدد مواصفات الفيديو، ثم أنشئ مخططاً أولياً للمراجعة قبل أي توليد سحابي.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('وصف الفيديو', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _promptController,
            minLines: 4,
            maxLines: 7,
            maxLength: 6000,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(
              hintText: 'صف الشخصية والمكان والحركة والإضاءة وحركة الكاميرا...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            onChanged: (_) {
              if (_storyboardReady) setState(() => _storyboardReady = false);
            },
          ),
          const SizedBox(height: 10),
          Text('إعدادات المشهد', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _choiceField(
                label: 'الأبعاد',
                value: _aspectRatio,
                values: const ['16:9', '9:16', '1:1', '4:3', '3:4', '21:9'],
                onChanged: (value) => setState(() => _aspectRatio = value),
              )),
              const SizedBox(width: 10),
              Expanded(child: _choiceField(
                label: 'المدة',
                value: _duration,
                values: const ['5s', '10s'],
                onChanged: (value) => setState(() => _duration = value),
              )),
            ],
          ),
          const SizedBox(height: 10),
          _choiceField(
            label: 'الدقة المقترحة',
            value: _resolution,
            values: const ['720p', '1080p', '540p', '360p'],
            onChanged: (value) => setState(() => _resolution = value),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _buildStoryboard,
            icon: const Icon(Icons.account_tree_outlined),
            label: const Text('إنشاء مخطط المشاهد'),
          ),
          if (_storyboardReady) ...[
            const SizedBox(height: 20),
            Text('مخطط أولي للمراجعة', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _shotCard(context, '01', 'التأسيس', 'تقديم المكان والشخصية وتكوين الصورة.', Icons.landscape_outlined),
            _shotCard(context, '02', 'الحركة الرئيسية', 'تحديد الفعل الأساسي وحركة الكاميرا مع الحفاظ على استمرارية المشهد.', Icons.motion_photos_on_outlined),
            _shotCard(context, '03', 'الخاتمة', 'إنهاء الحركة على تكوين واضح يصلح كإطار ختامي.', Icons.flag_outlined),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('إعدادات المشروع'),
                    const SizedBox(height: 6),
                    Text('Ray 3.2 • $_duration • $_resolution • $_aspectRatio'),
                    const SizedBox(height: 8),
                    Text(
                      'هذا مخطط محلي أولي وليس Storyboard مولداً بالذكاء الاصطناعي. لم يتم إرسال الوصف إلى أي مزود خارجي.',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            color: colors.surfaceContainerHighest,
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'التوليد السحابي غير مفعّل بعد. لن يتم احتساب أي تكلفة أو رفع ملفات حتى تجهيز الخادم الآمن وعرض السعر وطلب موافقتك.',
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ));
  }

  Widget _choiceField({
    required String label,
    required String value,
    required List<String> values,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      items: values.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }

  Widget _shotCard(BuildContext context, String number, String title, String description, IconData icon) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Text(number, style: TextStyle(color: colors.onPrimaryContainer)),
        ),
        title: Text(title),
        subtitle: Text(description),
        trailing: Icon(icon, color: colors.primary),
      ),
    );
  }
}
