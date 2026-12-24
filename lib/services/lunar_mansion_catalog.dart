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
  LunarMansionSpec(number: 5, name: 'الهقعة', transliteration: 'Al-Haqah', asterism: 'رأس الجبار', anchorStarIds: [], note: 'تتكون من λ Ori وφ¹ Ori وφ² Ori؛ يلزم إدراج نجوم رأس الجبار المحددة.'),
  LunarMansionSpec(number: 6, name: 'الهنعة', transliteration: 'Al-Hanah', asterism: 'نجوم التوأمين', anchorStarIds: [], note: 'تتكون من γ Gem وξ Gem؛ يلزم إدراج هذين النجمين في الفهرس.'),
  LunarMansionSpec(number: 7, name: 'الذراع', transliteration: 'Adh-Dhira', asterism: 'نجوم التوأمين والسرطان', anchorStarIds: ['procyon'], note: 'تتكون من Procyon وGomeisa؛ يتوفر الأول فقط في فهرس المرصد الحالي.'),
  LunarMansionSpec(number: 8, name: 'النثرة', transliteration: 'An-Nathrah', asterism: 'منطقة السرطان', anchorStarIds: [], note: 'موضع نجمي في السرطان؛ يحتاج الفهرس إلى نجوم مرجعية إضافية.'),
  LunarMansionSpec(number: 9, name: 'الطرف', transliteration: 'At-Tarf', asterism: 'عين الأسد', anchorStarIds: [], note: 'تتكون من ε Leo وο Leo؛ يلزم إدراج نجميها المرجعيين.'),
  LunarMansionSpec(number: 10, name: 'الجبهة', transliteration: 'Al-Jabhah', asterism: 'جبهة الأسد', anchorStarIds: ['regulus', 'algieba'], note: 'تضم Regulus وAlgieba ونجمين آخرين؛ يتوفر نجمان في الفهرس.'),
  LunarMansionSpec(number: 11, name: 'الزبرة', transliteration: 'Az-Zubrah', asterism: 'ظهر الأسد', anchorStarIds: [], note: 'تتكون من δ Leo وθ Leo؛ يلزم إدراجهما في الفهرس.'),
  LunarMansionSpec(number: 12, name: 'الصرفة', transliteration: 'As-Sarfah', asterism: 'ذنب الأسد', anchorStarIds: ['denebola'], note: 'تُعرف بارتباطها بمنطقة ذنب الأسد.'),
  LunarMansionSpec(number: 13, name: 'العواء', transliteration: 'Al-Awwa', asterism: 'نجوم العواء', anchorStarIds: [], note: 'تضم خمسة نجوم من العذراء؛ يلزم استكمال Zavijava وZaniah وPorrima وVindemiatrix وغيرها.'),
  LunarMansionSpec(number: 14, name: 'السماك', transliteration: 'As-Simak', asterism: 'السماك الأعزل', anchorStarIds: ['spica'], note: 'السماك الأعزل في كوكبة العذراء.'),
  LunarMansionSpec(number: 15, name: 'الغفر', transliteration: 'Al-Ghafr', asterism: 'نجوم العذراء', anchorStarIds: [], note: 'تتكون من Syrma وκ Vir وλ Vir؛ يلزم إدراجها في الفهرس.'),
  LunarMansionSpec(number: 16, name: 'الزبانا', transliteration: 'Az-Zubana', asterism: 'مخالب العقرب', anchorStarIds: [], note: 'ترتبط تقليدياً بمنطقة الميزان ومخالب العقرب.'),
  LunarMansionSpec(number: 17, name: 'الإكليل', transliteration: 'Al-Iklil', asterism: 'إكليل العقرب', anchorStarIds: [], note: 'تتكون من Acrab وDschubba وπ Sco؛ يلزم إدراج نجوم الإكليل.'),
  LunarMansionSpec(number: 18, name: 'القلب', transliteration: 'Al-Qalb', asterism: 'قلب العقرب', anchorStarIds: ['antares'], note: 'قلب العقرب هو النجم الأحمر Antares.'),
  LunarMansionSpec(number: 19, name: 'الشولة', transliteration: 'Ash-Shaulah', asterism: 'إبرة العقرب', anchorStarIds: ['shaula'], note: 'نجوم ذيل العقرب ولسعته.'),
  LunarMansionSpec(number: 20, name: 'النعائم', transliteration: 'An-Naayim', asterism: 'نجوم القوس', anchorStarIds: ['kaus_australis'], note: 'مجموعة في القوس؛ مرجعها الحالي تمثيلي جزئي.'),
  LunarMansionSpec(number: 21, name: 'البلدة', transliteration: 'Al-Baldah', asterism: 'منطقة القوس', anchorStarIds: [], note: 'منطقة خالية نسبياً من النجوم بين النعائم وسعد الذابح؛ لا تُسنَد إلى نجم منفرد.'),
  LunarMansionSpec(number: 22, name: 'سعد الذابح', transliteration: 'Sad adh-Dhabih', asterism: 'نجوم الجدي', anchorStarIds: [], note: 'مجموعة في الجدي؛ لا يتوفر مرجعها النجمي في الفهرس الحالي.'),
  LunarMansionSpec(number: 23, name: 'سعد بلع', transliteration: 'Sad Bula', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ لا يتوفر مرجعها النجمي في الفهرس الحالي.'),
  LunarMansionSpec(number: 24, name: 'سعد السعود', transliteration: 'Sad as-Suud', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ تحتاج إلى إضافة نجومها المرجعية.'),
  LunarMansionSpec(number: 25, name: 'سعد الأخبية', transliteration: 'Sad al-Akhbiyah', asterism: 'نجوم الدلو', anchorStarIds: [], note: 'مجموعة في الدلو؛ تحتاج إلى إضافة نجومها المرجعية.'),
  LunarMansionSpec(number: 26, name: 'الفرغ المقدم', transliteration: 'Al-Fargh al-Muqaddam', asterism: 'مربع الفرس', anchorStarIds: ['alpheratz'], note: 'تتكون من Alpheratz وAlgenib؛ يتوفر Alpheratz فقط في الفهرس الحالي.'),
  LunarMansionSpec(number: 27, name: 'الفرغ المؤخر', transliteration: 'Al-Fargh al-Muakhkhar', asterism: 'مربع الفرس', anchorStarIds: [], note: 'تتكون من Scheat وMarkab؛ يلزم إدراج النجمين في الفهرس.'),
  LunarMansionSpec(number: 28, name: 'بطن الحوت', transliteration: 'Batn al-Hut', asterism: 'منطقة الحوت', anchorStarIds: ['mirach'], note: 'تضم β And (Mirach) وقوسي نجوم يشكلان هيئة السمكة؛ يلزم استكمال نجوم القوسين.'),
];
