import '../experience/luma_screen_experience.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/local_activity_summary_service.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LumaScreenExperience(
      screenId: 'community_screen',
      lumaContentBuilder: (context) => FutureBuilder<LocalActivitySummary>(
        future: const LocalActivitySummaryService().load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل إحصاءات القراءة المحلية.',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                ),
              ),
            );
          }
          final activity = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'نشاطك المحلي',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: AppColors.primaryGold, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'هذه الأرقام محفوظة على جهازك فقط، وليست إحصاءات جماعية أو بيانات مستخدمين آخرين.',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              _statCard('الصفحات التي زرتها', '${activity.pagesRead} / 604'),
              _statCard('الأيام التي قرأت فيها', '${activity.readingDays}'),
              _statCard('سلسلة القراءة الحالية', '${activity.currentStreak} يوم'),
              _statCard('الآيات المحفوظة', '${activity.bookmarkCount}'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryGold.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('تقدم الختمة المحلي', style: TextStyle(color: AppColors.primaryGold, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: activity.khatmahProgress,
                      backgroundColor: AppColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(activity.khatmahProgress * 100).toStringAsFixed(1)}% وفق الصفحات التي زرتها داخل التطبيق',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'المجتمع المباشر غير مربوط بخادم مشترك؛ لا نعرض أعداداً أو بيانات افتراضية.',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          );
        },
      ),
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المجتمع والتدبر', style: TextStyle(color: AppColors.primaryGold)),
        backgroundColor: AppColors.primaryNavy,
      ),
      body: FutureBuilder<LocalActivitySummary>(
        future: const LocalActivitySummaryService().load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل إحصاءات القراءة المحلية. حاول مجددًا.\n${snapshot.error ?? ''}',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            );
          }
          final activity = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'نشاطك المحلي',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: AppColors.primaryGold, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'هذه الأرقام محفوظة على جهازك فقط، وليست إحصاءات جماعية أو بيانات مستخدمين آخرين.',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              _statCard('الصفحات التي زرتها', '${activity.pagesRead} / 604'),
              _statCard('الأيام التي قرأت فيها', '${activity.readingDays}'),
              _statCard('سلسلة القراءة الحالية', '${activity.currentStreak} يوم'),
              _statCard('الآيات المحفوظة', '${activity.bookmarkCount}'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryGold.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('تقدم الختمة المحلي', style: TextStyle(color: AppColors.primaryGold, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: activity.khatmahProgress,
                      backgroundColor: AppColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(activity.khatmahProgress * 100).toStringAsFixed(1)}% وفق الصفحات التي زرتها داخل التطبيق',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('المجتمع المباشر', style: TextStyle(color: AppColors.primaryGold, fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text(
                      'لم يتم ربط هذه الشاشة بعد بخدمة مجتمع وخادم إحصاءات مشترك؛ لذلك لا نعرض أعداد مستخدمين أو آيات متداولة وهمية.',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ));
  }

  Widget _statCard(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(value, style: const TextStyle(color: AppColors.primaryGold, fontWeight: FontWeight.bold)),
          Flexible(
            child: Text(title, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}
