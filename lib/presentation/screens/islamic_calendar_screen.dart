import 'package:flutter/material.dart';

import '../../services/hijri_service.dart';
import 'prayer_times_screen.dart';

class IslamicCalendarScreen extends StatelessWidget {
  const IslamicCalendarScreen({super.key});

  static const _events = <({int month, int day, String title, String note})>[
    (month: 1, day: 10, title: 'يوم عاشوراء', note: 'اليوم العاشر من محرم'),
    (month: 3, day: 12, title: 'ذكرى المولد النبوي', note: 'يختلف تحديد المناسبة وحكم الاحتفال بها بين البلدان والعلماء'),
    (month: 7, day: 27, title: 'الإسراء والمعراج', note: 'التاريخ مشهور عند كثير من البلدان، وليس تاريخاً قطعياً متفقاً عليه'),
    (month: 8, day: 15, title: 'منتصف شعبان', note: 'توجد اختلافات علمية في تخصيص هذه الليلة'),
    (month: 9, day: 1, title: 'بداية رمضان', note: 'تتحدد البداية برؤية الهلال أو الجهة الرسمية'),
    (month: 9, day: 27, title: 'ليلة القدر المحتملة', note: 'تُطلب في العشر الأواخر، وخاصة الليالي الوترية؛ ولا يجزم بليلة بعينها'),
    (month: 10, day: 1, title: 'عيد الفطر', note: 'أول شوال، ويثبت وفق إعلان الهلال'),
    (month: 12, day: 9, title: 'يوم عرفة', note: 'التاسع من ذي الحجة'),
    (month: 12, day: 10, title: 'عيد الأضحى', note: 'العاشر من ذي الحجة'),
  ];

  @override
  Widget build(BuildContext context) {
    final hijri = HijriService.fromGregorian(DateTime.now());
    final monthName = HijriService.getHijriMonth(hijri.month);
    final monthEvents = _events.where((e) => e.month == hijri.month).toList();
    const months = [
      'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
      'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('التقويم والمناسبات الإسلامية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text('التاريخ الهجري التقريبي', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('${hijri.day} $monthName', style: Theme.of(context).textTheme.headlineMedium),
                Text('عام ${hijri.year} هـ'),
                const SizedBox(height: 6),
                Text('الموافق ${DateTime.now().year}/${DateTime.now().month}/${DateTime.now().day} م'),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.nightlight_round),
              title: const Text('الإمساكية ومواقيت رمضان'),
              subtitle: const Text('افتح المواقيت اليومية لمعرفة الفجر والمغرب وفق موقعك.'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerTimesScreen())),
            ),
          ),
          const SizedBox(height: 12),
          Text('شهور السنة الهجرية', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...List.generate(months.length, (i) {
            final current = i + 1 == hijri.month;
            return Card(
              color: current ? Theme.of(context).colorScheme.primaryContainer : null,
              child: ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(months[i]),
                subtitle: Text('شهر ${i + 1} من السنة الهجرية'),
                trailing: current ? const Icon(Icons.today) : null,
              ),
            );
          }),
          const SizedBox(height: 12),
          Text('مناسبات الشهر الحالي', style: Theme.of(context).textTheme.titleLarge),
          if (monthEvents.isEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد مناسبة مدرجة لهذا الشهر في القائمة المختصرة.')),
          ...monthEvents.map((event) => Card(
            child: ListTile(
              leading: const Icon(Icons.event),
              title: Text(event.title),
              subtitle: Text('اليوم ${event.day}: ${event.note}'),
            ),
          )),
          const SizedBox(height: 12),
          const Text('التاريخ الهجري المعروض حسابي مدني وقد يختلف يوماً عن التقويم الرسمي المعتمد على رؤية الهلال. تواريخ المناسبات تقديرية وليست إعلاناً رسمياً لبداية الشهور أو الأعياد.'),
        ],
      ),
    );
  }
}
