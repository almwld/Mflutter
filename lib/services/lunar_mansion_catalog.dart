/// Traditional Arabic lunar stations (manazil al-qamar).
///
/// The star anchors are deliberately sparse: only stars already present in
/// AstronomyService are referenced. Empty anchors mean that the current
/// curated star catalogue cannot yet support a positional match for that
/// mansion. The catalogue does not pretend that the 28 stations are 28 equal
/// ecliptic sectors; historical Arabic practice is asterism-based.
/// Star identifications cross-reference the University of Arizona Arabic Star
/// Catalog and Petra G. Schmidl's scholarly table of the lunar mansions.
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
  LunarMansionSpec(number: 1, name: 'الشرطان', transliteration: 'Ash-Sharatan', asterism: 'رأسا الحمل', anchorStarIds: ['beta_ari', 'gamma_ari'], note: 'نجما الشرطين في قرني الحمل.'),
  LunarMansionSpec(number: 2, name: 'البطين', transliteration: 'Al-Butayn', asterism: 'بطن الحمل', anchorStarIds: ['delta_ari', 'epsilon_ari'], note: 'مرجعان نجميان من مجموعة البطين في الحمل.'),
  LunarMansionSpec(number: 3, name: 'الثريا', transliteration: 'Ath-Thurayya', asterism: 'عنقود الثريا المفتوح', anchorStarIds: ['maia', 'electra'], note: 'عنقود نجمي مفتوح في كوكبة الثور.'),
  LunarMansionSpec(number: 4, name: 'الدبران', transliteration: 'Ad-Dabaran', asterism: 'عين الثور', anchorStarIds: ['aldebaran'], note: 'الدبران يتبع الثريا ظاهرياً في مسار السماء.'),
  LunarMansionSpec(number: 5, name: 'الهقعة', transliteration: 'Al-Haqah', asterism: 'رأس الجبار', anchorStarIds: ['lambda_ori', 'phi1_ori', 'phi2_ori'], note: 'نجوم رأس الجبار: λ Ori وφ¹ Ori وφ² Ori.'),
  LunarMansionSpec(number: 6, name: 'الهنعة', transliteration: 'Al-Hanah', asterism: 'نجوم التوأمين', anchorStarIds: ['gamma_gem', 'xi_gem'], note: 'مرجعا الهنعة في كوكبة التوأمين: γ Gem وξ Gem.'),
  LunarMansionSpec(number: 7, name: 'الذراع', transliteration: 'Adh-Dhira', asterism: 'نجوم التوأمين والسرطان', anchorStarIds: ['castor', 'pollux'], note: 'نجما الذراع من التوأمين.'),
  LunarMansionSpec(number: 8, name: 'النثرة', transliteration: 'An-Nathrah', asterism: 'منطقة السرطان', anchorStarIds: ['praesepe'], note: 'عنقود النثرة (خلية النحل) في كوكبة السرطان.'),
  LunarMansionSpec(number: 9, name: 'الطرف', transliteration: 'At-Tarf', asterism: 'عين الأسد', anchorStarIds: ['lambda_leo', 'chi_cnc'], note: 'مراجع الطرف المنسوبة إلى منطقة السرطان والأسد في جداول المنازل.'),
  LunarMansionSpec(number: 10, name: 'الجبهة', transliteration: 'Al-Jabhah', asterism: 'جبهة الأسد', anchorStarIds: ['regulus', 'algieba', 'zeta_leo', 'eta_leo'], note: 'نجوم جبهة الأسد؛ تمثيل للمجموعة النجمية المرجعية.'),
  LunarMansionSpec(number: 11, name: 'الزبرة', transliteration: 'Az-Zubrah', asterism: 'ظهر الأسد', anchorStarIds: ['delta_leo', 'theta_leo'], note: 'مرجعا الزبرة في الأسد.'),
  LunarMansionSpec(number: 12, name: 'الصرفة', transliteration: 'As-Sarfah', asterism: 'ذنب الأسد', anchorStarIds: ['denebola'], note: 'تُعرف بارتباطها بمنطقة ذنب الأسد.'),
  LunarMansionSpec(number: 13, name: 'العواء', transliteration: 'Al-Awwa', asterism: 'نجوم العواء', anchorStarIds: ['zavijava', 'zaniah', 'porrima', 'vindemiatrix', 'heze'], note: 'مراجع نجوم العواء والعذراء المتاحة في الفهرس.'),
  LunarMansionSpec(number: 14, name: 'السماك', transliteration: 'As-Simak', asterism: 'السماك الأعزل', anchorStarIds: ['spica'], note: 'السماك الأعزل في كوكبة العذراء.'),
  LunarMansionSpec(number: 15, name: 'الغفر', transliteration: 'Al-Ghafr', asterism: 'نجوم العذراء', anchorStarIds: ['syrma', 'kappa_vir', 'lambda_vir'], note: 'مراجع الغفر في العذراء.'),
  LunarMansionSpec(number: 16, name: 'الزبانا', transliteration: 'Az-Zubana', asterism: 'مخالب العقرب', anchorStarIds: ['alpha_lib', 'beta_lib'], note: 'الزبانا هما مخلبا العقرب في التسميات التقليدية.'),
  LunarMansionSpec(number: 17, name: 'الإكليل', transliteration: 'Al-Iklil', asterism: 'إكليل العقرب', anchorStarIds: ['acrab', 'dschubba', 'pi_sco'], note: 'نجوم الإكليل في مقدمة العقرب.'),
  LunarMansionSpec(number: 18, name: 'القلب', transliteration: 'Al-Qalb', asterism: 'قلب العقرب', anchorStarIds: ['antares'], note: 'قلب العقرب هو النجم الأحمر Antares.'),
  LunarMansionSpec(number: 19, name: 'الشولة', transliteration: 'Ash-Shaulah', asterism: 'إبرة العقرب', anchorStarIds: ['shaula', 'lesath'], note: 'الشولة واللسعة في طرف ذيل العقرب.'),
  LunarMansionSpec(number: 20, name: 'النعائم', transliteration: 'An-Naayim', asterism: 'نجوم القوس', anchorStarIds: ['kaus_australis', 'nunki', 'ascella'], note: 'مراجع مجموعة النعائم في كوكبة القوس.'),
  LunarMansionSpec(number: 21, name: 'البلدة', transliteration: 'Al-Baldah', asterism: 'منطقة القوس', anchorStarIds: [], note: 'منطقة خالية نسبياً من النجوم بين النعائم وسعد الذابح؛ لا تُسنَد إلى نجم منفرد.'),
  LunarMansionSpec(number: 22, name: 'سعد الذابح', transliteration: 'Sad adh-Dhabih', asterism: 'نجوم الجدي', anchorStarIds: ['dabih', 'algedi'], note: 'بيتا وألفا الجدي؛ مرجعا سعد الذابح.'),
  LunarMansionSpec(number: 23, name: 'سعد بلع', transliteration: 'Sad Bula', asterism: 'نجوم الدلو', anchorStarIds: ['sadalmelik', 'sadalsuud'], note: 'ألفا وبيتا الدلو؛ مرجعا سعد بلع.'),
  LunarMansionSpec(number: 24, name: 'سعد السعود', transliteration: 'Sad as-Suud', asterism: 'نجوم الدلو', anchorStarIds: ['sadalsuud', 'xi_aqr'], note: 'مرجعا سعد السعود في الدلو.'),
  LunarMansionSpec(number: 25, name: 'سعد الأخبية', transliteration: 'Sad al-Akhbiyah', asterism: 'نجوم الدلو', anchorStarIds: ['sadachbia', 'zeta_aqr', 'eta_aqr'], note: 'مرجع سعد الأخبية في الدلو؛ المجموعة التقليدية أوسع من هذه النجوم.'),
  LunarMansionSpec(number: 26, name: 'الفرغ المقدم', transliteration: 'Al-Fargh al-Muqaddam', asterism: 'مربع الفرس', anchorStarIds: ['algenib', 'markab'], note: 'مراجع الفرغ المقدم في الفرس.'),
  LunarMansionSpec(number: 27, name: 'الفرغ المؤخر', transliteration: 'Al-Fargh al-Muakhkhar', asterism: 'مربع الفرس', anchorStarIds: ['scheat', 'markab'], note: 'مراجع الفرغ المؤخر في الفرس.'),
  LunarMansionSpec(number: 28, name: 'بطن الحوت', transliteration: 'Batn al-Hut', asterism: 'منطقة الحوت', anchorStarIds: ['alrescha'], note: 'الرشاء عند عقدة شريطي الحوت؛ تمثيل مرجعي للمجموعة.'),
];
