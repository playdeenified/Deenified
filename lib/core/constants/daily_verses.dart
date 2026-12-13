// GENERATED from the quran-json dataset (github.com/risan/quran-json, v3.1.2).
// Arabic: Uthmani text from The Noble Qur'an Encyclopedia (quranenc.com).
// English: Saheeh International (via tanzil.net).
// Dataset licence: CC BY-SA 4.0 per its LICENSE file (its package.json says
// CC-BY-4.0) — credit the sources in the app's acknowledgements.
// Do not hand-edit the verse text. The only changes made to the dataset are:
// closing punctuation added to each translation, and the leading hizb mark
// (U+06DE, a page-division sign that is not part of the ayah) removed.

/// One entry in the Verse of the Day rotation.
class DailyVerse {
  const DailyVerse({
    required this.arabic,
    required this.translation,
    required this.surah,
    required this.reference,
  });

  final String arabic;
  final String translation;

  /// Transliterated surah name, e.g. `Ash-Sharh`.
  final String surah;

  /// `surah:ayah`, e.g. `94:6`.
  final String reference;

  String get source => '$surah · $reference';
}

/// The verse shown for the calendar day of [now] (device local time).
///
/// Every calendar day maps to the next verse in [dailyVerses], so the verse
/// changes at local midnight, is the same all day, and two consecutive days
/// never show the same verse.
DailyVerse verseOfTheDay(DateTime now) {
  // Build the day number from the local calendar date using UTC arithmetic,
  // so daylight-saving shifts can never skip or repeat a day.
  final day = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(2024, 1, 1))
      .inDays;
  return dailyVerses[day % dailyVerses.length];
}

const List<DailyVerse> dailyVerses = [
  DailyVerse(
    arabic: 'إِنَّ مَعَ ٱلۡعُسۡرِ يُسۡرٗا',
    translation:
        'Indeed, with hardship [will be] ease.',
    surah: 'Ash-Sharh',
    reference: '94:6',
  ),
  DailyVerse(
    arabic: 'مَا وَدَّعَكَ رَبُّكَ وَمَا قَلَىٰ',
    translation:
        'Your Lord has not taken leave of you, [O Muhammad], nor has He detested [you].',
    surah: 'Ad-Duhaa',
    reference: '93:3',
  ),
  DailyVerse(
    arabic: 'فَٱذۡكُرُونِيٓ أَذۡكُرۡكُمۡ وَٱشۡكُرُواْ لِي وَلَا تَكۡفُرُونِ',
    translation:
        'So remember Me; I will remember you. And be grateful to Me and do not deny Me.',
    surah: 'Al-Baqarah',
    reference: '2:152',
  ),
  DailyVerse(
    arabic: 'وَإِنَّكَ لَعَلَىٰ خُلُقٍ عَظِيمٖ',
    translation:
        'And indeed, you are of a great moral character.',
    surah: 'Al-Qalam',
    reference: '68:4',
  ),
  DailyVerse(
    arabic: 'وَأَقِيمُواْ ٱلصَّلَوٰةَ وَءَاتُواْ ٱلزَّكَوٰةَ وَٱرۡكَعُواْ مَعَ ٱلرَّـٰكِعِينَ',
    translation:
        'And establish prayer and give zakah and bow with those who bow [in worship and obedience].',
    surah: 'Al-Baqarah',
    reference: '2:43',
  ),
  DailyVerse(
    arabic: 'وَلَا تَهِنُواْ وَلَا تَحۡزَنُواْ وَأَنتُمُ ٱلۡأَعۡلَوۡنَ إِن كُنتُم مُّؤۡمِنِينَ',
    translation:
        'So do not weaken and do not grieve, and you will be superior if you are [true] believers.',
    surah: 'Ali \'Imran',
    reference: '3:139',
  ),
  DailyVerse(
    arabic: 'هَلۡ جَزَآءُ ٱلۡإِحۡسَٰنِ إِلَّا ٱلۡإِحۡسَٰنُ',
    translation:
        'Is the reward for good [anything] but good?',
    surah: 'Ar-Rahman',
    reference: '55:60',
  ),
  DailyVerse(
    arabic: 'وَأَطِيعُواْ ٱللَّهَ وَرَسُولَهُۥ وَلَا تَنَٰزَعُواْ فَتَفۡشَلُواْ وَتَذۡهَبَ رِيحُكُمۡۖ وَٱصۡبِرُوٓاْۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّـٰبِرِينَ',
    translation:
        'And obey Allah and His Messenger, and do not dispute and [thus] lose courage and [then] your strength would depart; and be patient. Indeed, Allah is with the patient.',
    surah: 'Al-Anfal',
    reference: '8:46',
  ),
  DailyVerse(
    arabic: 'قَدۡ أَفۡلَحَ مَن تَزَكَّىٰ',
    translation:
        'He has certainly succeeded who purifies himself.',
    surah: 'Al-A\'la',
    reference: '87:14',
  ),
  DailyVerse(
    arabic: 'وَٱذۡكُرِ ٱسۡمَ رَبِّكَ وَتَبَتَّلۡ إِلَيۡهِ تَبۡتِيلٗا',
    translation:
        'And remember the name of your Lord and devote yourself to Him with [complete] devotion.',
    surah: 'Al-Muzzammil',
    reference: '73:8',
  ),
  DailyVerse(
    arabic: 'وَٱسۡتَعِينُواْ بِٱلصَّبۡرِ وَٱلصَّلَوٰةِۚ وَإِنَّهَا لَكَبِيرَةٌ إِلَّا عَلَى ٱلۡخَٰشِعِينَ',
    translation:
        'And seek help through patience and prayer, and indeed, it is difficult except for the humbly submissive [to Allah].',
    surah: 'Al-Baqarah',
    reference: '2:45',
  ),
  DailyVerse(
    arabic: 'وَنُنَزِّلُ مِنَ ٱلۡقُرۡءَانِ مَا هُوَ شِفَآءٞ وَرَحۡمَةٞ لِّلۡمُؤۡمِنِينَ وَلَا يَزِيدُ ٱلظَّـٰلِمِينَ إِلَّا خَسَارٗا',
    translation:
        'And We send down of the Qur\'an that which is healing and mercy for the believers, but it does not increase the wrongdoers except in loss.',
    surah: 'Al-Isra',
    reference: '17:82',
  ),
  DailyVerse(
    arabic: 'ٱلۡمَالُ وَٱلۡبَنُونَ زِينَةُ ٱلۡحَيَوٰةِ ٱلدُّنۡيَاۖ وَٱلۡبَٰقِيَٰتُ ٱلصَّـٰلِحَٰتُ خَيۡرٌ عِندَ رَبِّكَ ثَوَابٗا وَخَيۡرٌ أَمَلٗا',
    translation:
        'Wealth and children are [but] adornment of the worldly life. But the enduring good deeds are better to your Lord for reward and better for [one\'s] hope.',
    surah: 'Al-Kahf',
    reference: '18:46',
  ),
  DailyVerse(
    arabic: 'وَٱصۡبِرۡ فَإِنَّ ٱللَّهَ لَا يُضِيعُ أَجۡرَ ٱلۡمُحۡسِنِينَ',
    translation:
        'And be patient, for indeed, Allah does not allow to be lost the reward of those who do good.',
    surah: 'Hud',
    reference: '11:115',
  ),
  DailyVerse(
    arabic: 'فَبِأَيِّ ءَالَآءِ رَبِّكُمَا تُكَذِّبَانِ',
    translation:
        'So which of the favors of your Lord would you deny?',
    surah: 'Ar-Rahman',
    reference: '55:13',
  ),
  DailyVerse(
    arabic: 'ٱلَّذِي خَلَقَ ٱلۡمَوۡتَ وَٱلۡحَيَوٰةَ لِيَبۡلُوَكُمۡ أَيُّكُمۡ أَحۡسَنُ عَمَلٗاۚ وَهُوَ ٱلۡعَزِيزُ ٱلۡغَفُورُ',
    translation:
        '[He] who created death and life to test you [as to] which of you is best in deed - and He is the Exalted in Might, the Forgiving.',
    surah: 'Al-Mulk',
    reference: '67:2',
  ),
  DailyVerse(
    arabic: 'مَآ أَصَابَ مِن مُّصِيبَةٍ إِلَّا بِإِذۡنِ ٱللَّهِۗ وَمَن يُؤۡمِنۢ بِٱللَّهِ يَهۡدِ قَلۡبَهُۥۚ وَٱللَّهُ بِكُلِّ شَيۡءٍ عَلِيمٞ',
    translation:
        'No disaster strikes except by permission of Allah. And whoever believes in Allah - He will guide his heart. And Allah is Knowing of all things.',
    surah: 'At-Taghabun',
    reference: '64:11',
  ),
  DailyVerse(
    arabic: 'وَلَا تُفۡسِدُواْ فِي ٱلۡأَرۡضِ بَعۡدَ إِصۡلَٰحِهَا وَٱدۡعُوهُ خَوۡفٗا وَطَمَعًاۚ إِنَّ رَحۡمَتَ ٱللَّهِ قَرِيبٞ مِّنَ ٱلۡمُحۡسِنِينَ',
    translation:
        'And cause not corruption upon the earth after its reformation. And invoke Him in fear and aspiration. Indeed, the mercy of Allah is near to the doers of good.',
    surah: 'Al-A\'raf',
    reference: '7:56',
  ),
  DailyVerse(
    arabic: 'وَلَلۡأٓخِرَةُ خَيۡرٞ لَّكَ مِنَ ٱلۡأُولَىٰ',
    translation:
        'And the Hereafter is better for you than the first [life].',
    surah: 'Ad-Duhaa',
    reference: '93:4',
  ),
  DailyVerse(
    arabic: 'وَمَن يَعۡمَلۡ مِثۡقَالَ ذَرَّةٖ شَرّٗا يَرَهُۥ',
    translation:
        'And whoever does an atom\'s weight of evil will see it.',
    surah: 'Az-Zalzalah',
    reference: '99:8',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلنَّاسُ أَنتُمُ ٱلۡفُقَرَآءُ إِلَى ٱللَّهِۖ وَٱللَّهُ هُوَ ٱلۡغَنِيُّ ٱلۡحَمِيدُ',
    translation:
        'O mankind, you are those in need of Allah, while Allah is the Free of need, the Praiseworthy.',
    surah: 'Fatir',
    reference: '35:15',
  ),
  DailyVerse(
    arabic: 'رَبِّ ٱجۡعَلۡنِي مُقِيمَ ٱلصَّلَوٰةِ وَمِن ذُرِّيَّتِيۚ رَبَّنَا وَتَقَبَّلۡ دُعَآءِ',
    translation:
        'My Lord, make me an establisher of prayer, and [many] from my descendants. Our Lord, and accept my supplication.',
    surah: 'Ibrahim',
    reference: '14:40',
  ),
  DailyVerse(
    arabic: 'ٱلَّذِينَ ءَامَنُواْ وَتَطۡمَئِنُّ قُلُوبُهُم بِذِكۡرِ ٱللَّهِۗ أَلَا بِذِكۡرِ ٱللَّهِ تَطۡمَئِنُّ ٱلۡقُلُوبُ',
    translation:
        'Those who have believed and whose hearts are assured by the remembrance of Allah. Unquestionably, by the remembrance of Allah hearts are assured.',
    surah: 'Ar-Ra\'d',
    reference: '13:28',
  ),
  DailyVerse(
    arabic: 'وَلَقَدۡ خَلَقۡنَا ٱلۡإِنسَٰنَ وَنَعۡلَمُ مَا تُوَسۡوِسُ بِهِۦ نَفۡسُهُۥۖ وَنَحۡنُ أَقۡرَبُ إِلَيۡهِ مِنۡ حَبۡلِ ٱلۡوَرِيدِ',
    translation:
        'And We have already created man and know what his soul whispers to him, and We are closer to him than [his] jugular vein.',
    surah: 'Qaf',
    reference: '50:16',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱتَّقُواْ ٱللَّهَ وَلۡتَنظُرۡ نَفۡسٞ مَّا قَدَّمَتۡ لِغَدٖۖ وَٱتَّقُواْ ٱللَّهَۚ إِنَّ ٱللَّهَ خَبِيرُۢ بِمَا تَعۡمَلُونَ',
    translation:
        'O you who have believed, fear Allah. And let every soul look to what it has put forth for tomorrow - and fear Allah. Indeed, Allah is Acquainted with what you do.',
    surah: 'Al-Hashr',
    reference: '59:18',
  ),
  DailyVerse(
    arabic: 'فَمَن يَعۡمَلۡ مِثۡقَالَ ذَرَّةٍ خَيۡرٗا يَرَهُۥ',
    translation:
        'So whoever does an atom\'s weight of good will see it.',
    surah: 'Az-Zalzalah',
    reference: '99:7',
  ),
  DailyVerse(
    arabic: 'وَمَا خَلَقۡتُ ٱلۡجِنَّ وَٱلۡإِنسَ إِلَّا لِيَعۡبُدُونِ',
    translation:
        'And I did not create the jinn and mankind except to worship Me.',
    surah: 'Adh-Dhariyat',
    reference: '51:56',
  ),
  DailyVerse(
    arabic: 'ٱقۡرَأۡ بِٱسۡمِ رَبِّكَ ٱلَّذِي خَلَقَ',
    translation:
        'Recite in the name of your Lord who created.',
    surah: 'Al-\'Alaq',
    reference: '96:1',
  ),
  DailyVerse(
    arabic: 'أَلَآ إِنَّ أَوۡلِيَآءَ ٱللَّهِ لَا خَوۡفٌ عَلَيۡهِمۡ وَلَا هُمۡ يَحۡزَنُونَ',
    translation:
        'Unquestionably, [for] the allies of Allah there will be no fear concerning them, nor will they grieve.',
    surah: 'Yunus',
    reference: '10:62',
  ),
  DailyVerse(
    arabic: 'يُرِيدُ ٱللَّهُ أَن يُخَفِّفَ عَنكُمۡۚ وَخُلِقَ ٱلۡإِنسَٰنُ ضَعِيفٗا',
    translation:
        'And Allah wants to lighten for you [your difficulties]; and mankind was created weak.',
    surah: 'An-Nisa',
    reference: '4:28',
  ),
  DailyVerse(
    arabic: 'وَإِلَٰهُكُمۡ إِلَٰهٞ وَٰحِدٞۖ لَّآ إِلَٰهَ إِلَّا هُوَ ٱلرَّحۡمَٰنُ ٱلرَّحِيمُ',
    translation:
        'And your god is one God. There is no deity [worthy of worship] except Him, the Entirely Merciful, the Especially Merciful.',
    surah: 'Al-Baqarah',
    reference: '2:163',
  ),
  DailyVerse(
    arabic: 'وَتَوَكَّلۡ عَلَى ٱللَّهِۚ وَكَفَىٰ بِٱللَّهِ وَكِيلٗا',
    translation:
        'And rely upon Allah; and sufficient is Allah as Disposer of affairs.',
    surah: 'Al-Ahzab',
    reference: '33:3',
  ),
  DailyVerse(
    arabic: 'وَٱصۡبِرۡ وَمَا صَبۡرُكَ إِلَّا بِٱللَّهِۚ وَلَا تَحۡزَنۡ عَلَيۡهِمۡ وَلَا تَكُ فِي ضَيۡقٖ مِّمَّا يَمۡكُرُونَ',
    translation:
        'And be patient, [O Muhammad], and your patience is not but through Allah. And do not grieve over them and do not be in distress over what they conspire.',
    surah: 'An-Nahl',
    reference: '16:127',
  ),
  DailyVerse(
    arabic: 'خُذِ ٱلۡعَفۡوَ وَأۡمُرۡ بِٱلۡعُرۡفِ وَأَعۡرِضۡ عَنِ ٱلۡجَٰهِلِينَ',
    translation:
        'Take what is given freely, enjoin what is good, and turn away from the ignorant.',
    surah: 'Al-A\'raf',
    reference: '7:199',
  ),
  DailyVerse(
    arabic: 'إِنَّ ٱللَّهَ مَعَ ٱلَّذِينَ ٱتَّقَواْ وَّٱلَّذِينَ هُم مُّحۡسِنُونَ',
    translation:
        'Indeed, Allah is with those who fear Him and those who are doers of good.',
    surah: 'An-Nahl',
    reference: '16:128',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱسۡتَعِينُواْ بِٱلصَّبۡرِ وَٱلصَّلَوٰةِۚ إِنَّ ٱللَّهَ مَعَ ٱلصَّـٰبِرِينَ',
    translation:
        'O you who have believed, seek help through patience and prayer. Indeed, Allah is with the patient.',
    surah: 'Al-Baqarah',
    reference: '2:153',
  ),
  DailyVerse(
    arabic: 'وَلَسَوۡفَ يُعۡطِيكَ رَبُّكَ فَتَرۡضَىٰٓ',
    translation:
        'And your Lord is going to give you, and you will be satisfied.',
    surah: 'Ad-Duhaa',
    reference: '93:5',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱذۡكُرُواْ ٱللَّهَ ذِكۡرٗا كَثِيرٗا',
    translation:
        'O you who have believed, remember Allah with much remembrance.',
    surah: 'Al-Ahzab',
    reference: '33:41',
  ),
  DailyVerse(
    arabic: 'وَمَآ أَرۡسَلۡنَٰكَ إِلَّا رَحۡمَةٗ لِّلۡعَٰلَمِينَ',
    translation:
        'And We have not sent you, [O Muhammad], except as a mercy to the worlds.',
    surah: 'Al-Anbya',
    reference: '21:107',
  ),
  DailyVerse(
    arabic: 'وَٱلَّذِينَ جَٰهَدُواْ فِينَا لَنَهۡدِيَنَّهُمۡ سُبُلَنَاۚ وَإِنَّ ٱللَّهَ لَمَعَ ٱلۡمُحۡسِنِينَ',
    translation:
        'And those who strive for Us - We will surely guide them to Our ways. And indeed, Allah is with the doers of good.',
    surah: 'Al-\'Ankabut',
    reference: '29:69',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوٓاْ إِن تَنصُرُواْ ٱللَّهَ يَنصُرۡكُمۡ وَيُثَبِّتۡ أَقۡدَامَكُمۡ',
    translation:
        'O you who have believed, if you support Allah, He will support you and plant firmly your feet.',
    surah: 'Muhammad',
    reference: '47:7',
  ),
  DailyVerse(
    arabic: 'يَـٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ ٱصۡبِرُواْ وَصَابِرُواْ وَرَابِطُواْ وَٱتَّقُواْ ٱللَّهَ لَعَلَّكُمۡ تُفۡلِحُونَ',
    translation:
        'O you who have believed, persevere and endure and remain stationed and fear Allah that you may be successful.',
    surah: 'Ali \'Imran',
    reference: '3:200',
  ),
  DailyVerse(
    arabic: 'إِنَّمَا ٱلۡمُؤۡمِنُونَ إِخۡوَةٞ فَأَصۡلِحُواْ بَيۡنَ أَخَوَيۡكُمۡۚ وَٱتَّقُواْ ٱللَّهَ لَعَلَّكُمۡ تُرۡحَمُونَ',
    translation:
        'The believers are but brothers, so make settlement between your brothers. And fear Allah that you may receive mercy.',
    surah: 'Al-Hujurat',
    reference: '49:10',
  ),
  DailyVerse(
    arabic: 'وَإِذَا مَرِضۡتُ فَهُوَ يَشۡفِينِ',
    translation:
        'And when I am ill, it is He who cures me.',
    surah: 'Ash-Shu\'ara',
    reference: '26:80',
  ),
  DailyVerse(
    arabic: 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَۖ لَهُ ٱلۡأَسۡمَآءُ ٱلۡحُسۡنَىٰ',
    translation:
        'Allah - there is no deity except Him. To Him belong the best names.',
    surah: 'Taha',
    reference: '20:8',
  ),
];
