import 'dart:convert';

/// One chapter (adhyay) of the Bhagavad Gita.
class GitaChapter {
  const GitaChapter(this.number, this.hindiTopic, this.englishTopic);
  final int number;
  final String hindiTopic;
  final String englishTopic;
}

/// A single shlok as served by `GET /gita?chapter=N`.
class GitaSloke {
  const GitaSloke({
    required this.chapter,
    required this.verse,
    required this.text,
    required this.transliteration,
    required this.meaning,
  });

  final int chapter;
  final int verse;
  final String text;
  final String transliteration;
  final String meaning;

  String get ref => '$chapter.$verse';

  /// The API prefixes the meaning with a marker such as `।।1.1।।`; drop it.
  String get cleanMeaning =>
      meaning.replaceFirst(RegExp(r'^\s*।।[\d.\-]+।।\s*'), '').trim();

  String get firstLine => text.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => text);

  factory GitaSloke.fromMap(Map<String, dynamic> m) => GitaSloke(
        chapter: (m['chapter'] as num?)?.toInt() ?? 0,
        verse: (m['verse'] as num?)?.toInt() ?? 0,
        text: (m['text'] as String?) ?? '',
        transliteration: (m['transliteration'] as String?) ?? '',
        meaning: (m['meaning'] as String?) ?? '',
      );

  /// Parses the raw API body; returns the shloks of the chapter.
  static List<GitaSloke> listFromResponse(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final data = json['data'] as Map<String, dynamic>?;
    final list = (data?['shloks'] as List?) ?? const [];
    return [for (final m in list) GitaSloke.fromMap(m as Map<String, dynamic>)]
      ..sort((a, b) => a.verse.compareTo(b.verse));
  }
}

const List<GitaChapter> kGitaChapters = [
  GitaChapter(1, 'अर्जुन विषाद योग', 'Arjuna Vishada Yoga'),
  GitaChapter(2, 'सांख्य योग', 'Sankhya Yoga'),
  GitaChapter(3, 'कर्म योग', 'Karma Yoga'),
  GitaChapter(4, 'ज्ञान कर्म संन्यास योग', 'Jnana Karma Sanyasa Yoga'),
  GitaChapter(5, 'कर्म संन्यास योग', 'Karma Sanyasa Yoga'),
  GitaChapter(6, 'आत्म संयम योग', 'Atma Samyama Yoga'),
  GitaChapter(7, 'ज्ञान विज्ञान योग', 'Jnana Vijnana Yoga'),
  GitaChapter(8, 'अक्षर परब्रह्म योग', 'Aksara ParaBrahma Yoga'),
  GitaChapter(9, 'राज विद्या राज गुह्य योग', 'Raja Vidya Raja Guhya Yoga'),
  GitaChapter(10, 'विभूति योग', 'Vibhooti Yoga'),
  GitaChapter(11, 'विश्वरूप दर्शन योग', 'Vishwaroopa Darshana Yoga'),
  GitaChapter(12, 'भक्ति योग', 'Bhakti Yoga'),
  GitaChapter(13, 'क्षेत्र-क्षेत्रज्ञ विभाग योग', 'Ksetra Ksetrajna Vibhaaga Yoga'),
  GitaChapter(14, 'गुणत्रय विभाग योग', 'Gunatraya Vibhaga Yoga'),
  GitaChapter(15, 'पुरुषोत्तम योग', 'Purushottama Yoga'),
  GitaChapter(16, 'दैवासुर सम्पद विभाग योग', 'Daivasura Sampad Vibhaga Yoga'),
  GitaChapter(17, 'श्रद्धात्रय विभाग योग', 'Sraddhatraya Vibhaga Yoga'),
  GitaChapter(18, 'मोक्ष सन्यास योग', 'Moksha Sanyaasa Yoga'),
];
