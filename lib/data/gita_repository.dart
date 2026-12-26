import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gita_models.dart';

/// Loads chapters from the Gita API and keeps the last good copy on disk, so a chapter
/// that was read once also opens offline.
class GitaRepository {
  GitaRepository._();
  static final GitaRepository instance = GitaRepository._();

  static const _baseUrl = 'https://manage.connectup.in/api';
  static const _cachePrefix = 'gita_chapter_v1_';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    responseType: ResponseType.plain,
  ));
  final Map<int, List<GitaSloke>> _memory = {};

  /// Famous verses cycled by day for "Verse of the day" (chapter, verse).
  static const _dailyPicks = <(int, int)>[
    (2, 47), (2, 20), (4, 7), (4, 8), (18, 66), (9, 22), (12, 13), (3, 35),
    (6, 5), (2, 14), (2, 62), (2, 63), (3, 19), (4, 18), (6, 17), (9, 34),
    (10, 8), (11, 33), (12, 15), (13, 28), (14, 22), (15, 15), (16, 21),
    (17, 3), (18, 61), (18, 78), (2, 38), (3, 21), (5, 18), (6, 6),
  ];

  (int, int) todaysPick([DateTime? now]) {
    final d = now ?? DateTime.now();
    final dayOfYear = d.difference(DateTime(d.year)).inDays;
    return _dailyPicks[dayOfYear % _dailyPicks.length];
  }

  /// Returns the shloks of [chapter]; throws if there is neither network nor cache.
  Future<List<GitaSloke>> chapter(int chapter, {bool refresh = false}) async {
    if (!refresh && _memory.containsKey(chapter)) return _memory[chapter]!;
    final prefs = await SharedPreferences.getInstance();
    final key = '$_cachePrefix$chapter';
    final cached = prefs.getString(key);

    if (!refresh && cached != null) {
      try {
        final list = GitaSloke.listFromResponse(cached);
        if (list.isNotEmpty) return _memory[chapter] = list;
      } catch (_) {/* corrupt cache: fall through to network */}
    }
    try {
      final res = await _dio.get<String>('/gita', queryParameters: {'chapter': chapter});
      final body = res.data ?? '';
      final list = GitaSloke.listFromResponse(body);
      if (list.isEmpty) throw const FormatException('empty chapter');
      await prefs.setString(key, body);
      return _memory[chapter] = list;
    } catch (e) {
      if (cached != null) {
        final list = GitaSloke.listFromResponse(cached);
        if (list.isNotEmpty) return _memory[chapter] = list;
      }
      rethrow;
    }
  }

  Future<GitaSloke?> verse(int chapter, int verse) async {
    final list = await this.chapter(chapter);
    for (final s in list) {
      if (s.verse == verse) return s;
    }
    return list.isEmpty ? null : list.first;
  }
}
