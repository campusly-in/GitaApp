import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Language, bookmarks and "continue reading", persisted locally.
class AppPrefs extends ChangeNotifier {
  AppPrefs._();
  static final AppPrefs instance = AppPrefs._();

  late SharedPreferences _p;
  bool hindi = true;
  Set<String> _bookmarks = {};
  String? lastRead; // "chapter.verse"

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    hindi = _p.getBool('hindi') ?? true;
    _bookmarks = (_p.getStringList('bookmarks') ?? const []).toSet();
    lastRead = _p.getString('last_read');
  }

  List<String> get bookmarks {
    final l = _bookmarks.toList();
    l.sort((a, b) {
      final pa = a.split('.').map(int.parse).toList(), pb = b.split('.').map(int.parse).toList();
      return pa[0] != pb[0] ? pa[0].compareTo(pb[0]) : pa[1].compareTo(pb[1]);
    });
    return l;
  }

  bool isBookmarked(String ref) => _bookmarks.contains(ref);

  void setHindi(bool v) {
    hindi = v;
    _p.setBool('hindi', v);
    notifyListeners();
  }

  void toggleBookmark(String ref) {
    _bookmarks.contains(ref) ? _bookmarks.remove(ref) : _bookmarks.add(ref);
    _p.setStringList('bookmarks', _bookmarks.toList());
    notifyListeners();
  }

  void setLastRead(String ref) {
    if (lastRead == ref) return;
    lastRead = ref;
    _p.setString('last_read', ref);
    // No notify: avoids rebuilding the reader while paging.
  }
}

/// Tiny two-language string table (Hindi / English).
class T {
  T(this.hi);
  final bool hi;
  String _(String h, String e) => hi ? h : e;

  String get appTitle => _('श्रीमद् भगवद् गीता', 'Bhagwat Gita');
  String get verseOfDay => _('आज का श्लोक', 'Verse of the day');
  String get continueReading => _('पढ़ना जारी रखें', 'Continue reading');
  String get chapters => _('अध्याय', 'Chapters');
  String chapter(int n) => _('अध्याय $n', 'Chapter $n');
  String verse(int n) => _('श्लोक $n', 'Verse $n');
  String get meaning => _('अर्थ', 'Meaning');
  String get transliteration => _('लिप्यंतरण', 'Transliteration');
  String get listen => _('सुनें', 'Listen');
  String get stop => _('रोकें', 'Stop');
  String get copy => _('कॉपी', 'Copy');
  String get share => _('शेयर', 'Share');
  String get saved => _('सेव किया', 'Saved');
  String get save => _('सेव करें', 'Save');
  String get bookmarks => _('सेव किए श्लोक', 'Saved verses');
  String get noBookmarks => _('अभी कोई श्लोक सेव नहीं है', 'No saved verses yet');
  String get copied => _('कॉपी हो गया', 'Copied');
  String get retry => _('फिर कोशिश करें', 'Try again');
  String get loadError => _('श्लोक लोड नहीं हो सके। इंटरनेट जाँचें।', 'Could not load. Check your internet.');
  String get shareCard => _('कार्ड शेयर करें', 'Share as card');
  String get shareStandard => _('सामान्य कार्ड', 'Standard card');
  String get shareHd => _('HD कार्ड (छोटा विज्ञापन देखें)', 'HD card (watch a short ad)');
  String get adUnavailable => _('विज्ञापन उपलब्ध नहीं, HD कार्ड अनलॉक किया', 'Ad unavailable, HD card unlocked');
  String get language => _('भाषा', 'Language');
  String get shareText => _('श्लोक शेयर करें', 'Share verse');
}
