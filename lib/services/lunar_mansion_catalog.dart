/// Traditional Arabic lunar stations (manazil al-qamar).
///
/// The star anchors are deliberately sparse: only stars already present in
/// AstronomyService are referenced. Empty anchors mean that the current
/// curated star catalogue cannot yet support a positional match for that
/// mansion. The catalogue does not pretend that the 28 stations are 28 equal
/// ecliptic sectors; historical Arabic practice is asterism-based.
class LunarMansionSpec {
  final int number;
  final String name;
  final String transliteration;
  final String asterism;
  final List<String> anchorStarIds;
  final String note;

  const LunarMansionSpec({
    required this.number,
    required this.name,
    required this.transliteration,
    required this.asterism,
    required this.anchorStarIds,
    required this.note,
  });
}

const arabicLunarMansions = <LunarMansionSpec>[
  LunarMansionSpec(number: 1, name: 'الشرطان', transliteration: 'Ash-Sharatan', asterism: 'رأسا الحمل', anchorStarIds: ['hamal'], note: 'نجوم عند قرني الحمل؛ يلزم استكمال نجمي الشرطان في الفهرس.'),
  LunarMansionSpec(number: 2, name: 'البطين', transliteration: 'Al-Butayn', asterism: 'بطن الحمل', anchorStarIds: [], note: 'مجموعة نجوم صغيرة في الحمل؛ مرجعها النجمي غير مكتمل في الفهرس الحالي.'),
  LunarMansionSpec(number: 3, name: 'الثريا', transliteration: 'Ath-Thurayya', asterism: 'عنقود الثريا المفتوح', anchorStarIds: ['maia', 'electra'], note: 'عنقود نجمي مفتوح في كوكبة الثور.'),
  LunarMansionSpec(number: 4, name: 'الدبران', transliteration: 'Ad-Dabaran', asterism: 'عين الثور', anchorStarIds: ['aldebaran'], note: 'الدبران يتبع الثريا ظاهرياً في مسار السماء.'),
  LunarMansionSpec(number: 5, name: 'الهقعة', transliteration: 'Al-Haqah', asterism: 'رأس الجبار', anchorStarIds: ['betelgeuse', 'bellatrix'], note: 'ترتبط بنجوم من منطقة رأس الجبار.'),
  LunarMansionSpec(number: 6, name: 'الهنعة', transliteration: 'Al-Hanah', asterism: 'نجوم التوأمين', anchorStarIds: ['castor', 'pollux'], note: 'تُربط تقليدياً بنجوم في التوأمين.'),
  LunarMansionSpec(number: 7, name: 'الذراع', transliteration: 'Adh-Dhira', asterism: 'نجوم التوأمين والسرطان', anchorStarIds: ['castor', 'pollux'], note: 'تختلف تفاصيل النجوم الداخلة في هذا الرسم بين المراجع.'),
  LunarMansionSpec(number: 8, name: 'النثرة', transliteration: 'An-Nathrah', asterism: 'منطقة السرطان', anchorStarIds: [], note: 'موضع نجمي في السرطان؛ يحتاج الفهرس إلى نجوم مرجعية إضافية.'),
  LunarMansionSpec(number: 9, name: 'الطرف', transliteration: 'At-Tarf', asterism: 'عين الأسد', anchorStarIds: ['regulus'], note: 'من نجوم منطقة الأسد؛ تختلف حدود الرسم التقليدي.'),
  LunarMansionSpec(number: 10, name: 'الجبهة', transliteration: 'Al-Jabhah', asterism: 'جبهة الأسد', anchorStarIds: ['regulus'], note: 'ترتبط بنجوم مقدمة كوكبة الأسد.'),
  LunarMansionSpec(number: 11, name: 'الزبرة', transliteration: 'Az-Zubrah', asterism: 'ظهر الأسد', anchorStarIds: ['denebola'], note: 'نجوم من القسم الخلفي للأسد.'),
  LunarMansionSpec(number: 12, name: 'الصرفة', transliteration: 'As-Sarfah', asterism: 'ذنب الأسد', anchorStarIds: ['denebola'], note: 'تُعرف بارتباطها بمنطقة ذنب الأسد.'),
  LunarMansionSpec(number: 13, name: 'العواء', transliteration: 'Al-Awwa', asterism: 'نجوم العواء', anchorStarIds: ['arcturus', 'muphrid'], note: 'مجموعة في العواء قرب السماك الرامح.'),
  LunarMansionSpec(number: 14, name: 'السماك', transliteration: 'As-Simak', asterism: 'السماك الأعزل', anchorStarIds: ['spica'], note: 'السماك الأعزل في كوكبة العذراء.'),
  LunarMansionSpec(number: 15, name: 'الغفر', transliteration: 'Al-Ghafr', asterism: 'نجوم العذراء', anchorStarIds: ['spica'], note: 'مجموعة نجوم في العذراء؛ النجوم المحددة تختلف حسب المصدر.'),
  LunarMansionSpec(number: 16, name: 'الزبانا', transliteration: 'Az-Zubana', asterism: 'مخالب العقرب', anchorStarIds: [], note: 'ترتبط تقليدياً بمنطقة الميزان ومخالب العقرب.'),
  LunarMansionSpec(number: 17, name: 'الإكليل', transliteration: 'Al-Iklil', asterism: 'إكليل العقرب', anchorStarIds: ['antares'], note: 'منطقة رأس العقرب؛ يلزم استكمال نجوم الإكليل.'),
  LunarMansionSpec(number: 18, name: 'القلب', transliteration: 'Al-Qalb', asterism: 'قلب العقرب', anchorStarIds: ['antares'], note: 'قلب العقرب هو النجم الأحمر Antares.'),
  LunarMansionSpec(number: 19, name: 'الشولة', transliteration: 'Ash-Shaulah', asterism: 'إبرة العقرب', anchorStarIds: ['shaula'], note: 'نجوم ذيل العقرب ولسعته.'),
  LunarMansionSpec(number: 20, name: 'النعائم', transliteration: 'An-Naayim', asterism: 'نجوم القوس', anchorStarIds: ['kaus_australis'], note: 'مجموعة في القوس؛ مرجعها الحالي تمثيلي جزئي.'),
  LunarMansionSpec(number: 21, name: 'البلدة', transliteration: 'Al-Baldah', asterism: 'منطقة القوس', anchorStarIds: ['kaus_australis'], note: 'منطقة خالية نسبياً من النجوم اللامعة في القوس.'),
  LunarMansionSpec(number: 22, name: 'سعد الذابح', transliteration: 'Sad adh-Dhabih', asterism: 'نجوم الجدي', anchorStarIds: [], note: 'مجموعة في الجدي؛ لا يتوفر مرجعها النجمي في الفهرس الحالي.'),
  LunarMansionSpec(number: 23, name: 'سعد بلع', transliteration: 'Sad Bula', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ لا يتوفر مرجعها النجمي في الفهرس الحالي.'),
  LunarMansionSpec(number: 24, name: 'سعد السعود', transliteration: 'Sad as-Suud', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ تحتاج إلى إضافة نجومها المرجعية.'),
  LunarMansionSpec(number: 25, name: 'سعد الأخبية', transliteration: 'Sad al-Akhbiyah', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ تحتاج إلى إضافة نجومها المرجعية.'),
  LunarMansionSpec(number: 26, name: 'الفرغ المقدم', transliteration: 'Al-Fargh al-Muqaddam', asterism: 'مربع الفرس', anchorStarIds: ['alpheratz'], note: 'نجم مرجعي من منطقة الفرس؛ يلزم استكمال بقية نجوم المربع.'),
  LunarMansionSpec(number: 27, name: 'الفرغ المؤخر', transliteration: 'Al-Fargh al-Muakhkhar', asterism: 'مربع الفرس', anchorStarIds: ['alpheratz'], note: 'نجم مرجعي من منطقة الفرس؛ يلزم استكمال بقية نجوم المربع.'),
  LunarMansionSpec(number: 28, name: 'بطن الحوت', transliteration: 'Batn al-Hut', asterism: 'منطقة الحوت', anchorStarIds: ['fomalhaut'], note: 'يرتبط الاسم بمنطقة الحوت؛ فم الحوت مرجع مجاور وليس بديلاً عن فهرس نجمي كامل.'),
];
