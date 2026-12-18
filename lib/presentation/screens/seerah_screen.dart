import 'package:flutter/material.dart';

class SeerahScreen extends StatelessWidget {
  const SeerahScreen({super.key});

  static const _milestones = <({String title, String detail})>[
    (title: 'النسب والمولد', detail: 'وُلد محمد بن عبد الله ﷺ في مكة من بني هاشم، في عام الفيل على المشهور.'),
    (title: 'اليُتم والنشأة', detail: 'توفي والده قبل مولده، ثم توفيت أمه وهو صغير، فكفله جده ثم عمه أبو طالب.'),
    (title: 'الشباب والعمل', detail: 'عُرف بين قومه بالصدق والأمانة، وعمل في التجارة.'),
    (title: 'الزواج من خديجة', detail: 'تزوج خديجة بنت خويلد رضي الله عنها قبل البعثة.'),
    (title: 'نزول الوحي', detail: 'بدأ الوحي في غار حراء، ونزل صدر سورة العلق.'),
    (title: 'الدعوة السرية', detail: 'دعا إلى توحيد الله، فآمن به السابقون الأولون.'),
    (title: 'الجهر بالدعوة', detail: 'جهر بالدعوة، وواجه المسلمون الأذى والاضطهاد في مكة.'),
    (title: 'الهجرة إلى الحبشة', detail: 'هاجر بعض الصحابة طلباً للأمان والقدرة على عبادة الله.'),
    (title: 'عام الحزن', detail: 'توفيت خديجة وأبو طالب، واشتد الأذى على النبي ﷺ.'),
    (title: 'الإسراء والمعراج', detail: 'أُسري بالنبي ﷺ من المسجد الحرام إلى المسجد الأقصى ثم عُرج به.'),
    (title: 'بيعتا العقبة', detail: 'بايع نفر من أهل يثرب النبي ﷺ ونصروه، ومهّد ذلك للهجرة.'),
    (title: 'الهجرة إلى المدينة', detail: 'هاجر النبي ﷺ مع أبي بكر رضي الله عنه، وأسس مجتمع المسلمين في المدينة.'),
    (title: 'بناء المسجد والمؤاخاة', detail: 'بُني المسجد النبوي، وآخى النبي ﷺ بين المهاجرين والأنصار.'),
    (title: 'غزوة بدر', detail: 'وقعت في السنة الثانية للهجرة، وكانت فرقاناً بين الحق والباطل.'),
    (title: 'غزوة أحد', detail: 'وقعت في السنة الثالثة للهجرة، وفيها دروس في الطاعة والصبر والثبات.'),
    (title: 'صلح الحديبية', detail: 'كان في السنة السادسة للهجرة، وفتح باباً واسعاً لانتشار الدعوة.'),
    (title: 'فتح مكة', detail: 'دخل النبي ﷺ مكة في السنة الثامنة للهجرة، وأعلن العفو العام في موقف عظيم من الرحمة.'),
    (title: 'حجة الوداع', detail: 'حج النبي ﷺ في السنة العاشرة للهجرة، وخطب خطبته الجامعة.'),
    (title: 'الوفاة', detail: 'توفي النبي ﷺ في المدينة في السنة الحادية عشرة للهجرة، بعد أن بلّغ الرسالة وأدى الأمانة.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('السيرة النبوية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Icon(Icons.menu_book_rounded, size: 42, color: theme.colorScheme.primary),
                const SizedBox(height: 8),
                Text('محطات من السيرة النبوية', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                const Text('عرض موجز مرتب زمنياً، مع تجنب الجزم بالتواريخ المختلف فيها.', textAlign: TextAlign.center),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          ..._milestones.asMap().entries.map((entry) => Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${entry.key + 1}')),
              title: Text(entry.value.title),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(entry.value.detail, textDirection: TextDirection.rtl),
              ),
              isThreeLine: true,
            ),
          )),
          const SizedBox(height: 12),
          const Text('هذا ملخص تعريفي أولي، وليس بديلاً عن كتب السيرة المحققة وشروح أهل العلم.'),
        ],
      ),
    );
  }
}
