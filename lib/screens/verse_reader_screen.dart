import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../data/gita_models.dart';
import '../data/gita_repository.dart';
import '../main.dart';
import '../services/ad_service.dart';
import '../services/app_prefs.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/quote_card.dart';

/// Swipe left/right through the verses of one chapter. No ads are shown while reading;
/// only the anchored banner below the action bar.
class VerseReaderScreen extends StatefulWidget {
  const VerseReaderScreen({super.key, required this.chapter, required this.initialVerse});
  final int chapter;
  final int initialVerse;

  @override
  State<VerseReaderScreen> createState() => _VerseReaderScreenState();
}

class _VerseReaderScreenState extends State<VerseReaderScreen> {
  late Future<List<GitaSloke>> _future = GitaRepository.instance.chapter(widget.chapter);
  PageController? _pages;
  List<GitaSloke> _verses = const [];
  int _index = 0;
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    _tts.setCompletionHandler(() => mounted ? setState(() => _speaking = false) : null);
    _tts.setCancelHandler(() => mounted ? setState(() => _speaking = false) : null);
    _tts.setErrorHandler((_) => mounted ? setState(() => _speaking = false) : null);
  }

  @override
  void dispose() {
    _tts.stop();
    _pages?.dispose();
    super.dispose();
  }

  GitaSloke get _current => _verses[_index];

  Future<void> _toggleSpeak() async {
    if (_speaking) {
      await _tts.stop();
      return;
    }
    try {
      await _tts.setLanguage('hi-IN');
      setState(() => _speaking = true);
      await _tts.speak(_current.text);
    } catch (_) {
      if (mounted) setState(() => _speaking = false);
    }
  }

  String _plainText(GitaSloke s) =>
      '${s.text.trim()}\n\n${s.cleanMeaning}\n\n— Bhagwat Gita ${s.chapter}.${s.verse}';

  void _snack(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));

  Future<void> _shareCard({required bool hd}) async {
    final s = _current;
    final hindi = AppPrefs.instance.hindi;
    try {
      final bytes = await ScreenshotController().captureFromLongWidget(
        QuoteCard(sloke: s, hindi: hindi),
        pixelRatio: hd ? 4.0 : 1.5,
        context: context,
        delay: const Duration(milliseconds: 50),
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/gita_${s.chapter}_${s.verse}${hd ? '_hd' : ''}.png');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Bhagwat Gita ${s.ref}'));
    } catch (_) {
      if (mounted) _snack(T(hindi).loadError);
    }
  }

  void _shareSheet() {
    final t = T(AppPrefs.instance.hindi);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.text_snippet_outlined),
            title: Text(t.shareText),
            onTap: () {
              Navigator.pop(ctx);
              SharePlus.instance.share(ShareParams(text: _plainText(_current)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text(t.shareStandard),
            onTap: () {
              Navigator.pop(ctx);
              _shareCard(hd: false);
            },
          ),
          // Opt-in rewarded placement: the user chooses to watch an ad to unlock the HD card.
          ListTile(
            leading: const Icon(Icons.hd_outlined, color: GitaApp.saffron),
            title: Text(t.shareHd),
            onTap: () {
              Navigator.pop(ctx);
              AdService.instance.showRewarded(
                onReward: () => _shareCard(hd: true),
                onUnavailable: () {
                  _snack(t.adUnavailable); // never punish the user for a missing ad
                  _shareCard(hd: true);
                },
              );
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppPrefs.instance;
    final t = T(prefs.hindi);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _verses.isEmpty ? t.chapter(widget.chapter) : '${t.chapter(widget.chapter)} • ${t.verse(_current.verse)}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      bottomNavigationBar: const BannerAdWidget(),
      body: FutureBuilder<List<GitaSloke>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: GitaApp.saffron));
          }
          final data = snap.data;
          if (snap.hasError || data == null || data.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(t.loadError),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => setState(() => _future = GitaRepository.instance.chapter(widget.chapter, refresh: true)),
                  child: Text(t.retry),
                ),
              ]),
            );
          }
          if (_pages == null) {
            _verses = data;
            _index = data.indexWhere((v) => v.verse == widget.initialVerse).clamp(0, data.length - 1);
            _pages = PageController(initialPage: _index);
            prefs.setLastRead(_current.ref);
          }
          return ListenableBuilder(
            listenable: prefs,
            builder: (context, _) => Column(children: [
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _verses.length,
                  onPageChanged: (i) {
                    _tts.stop();
                    setState(() => _index = i);
                    prefs.setLastRead(_verses[i].ref);
                  },
                  itemBuilder: (_, i) => _VersePage(sloke: _verses[i], t: t),
                ),
              ),
              _ActionBar(
                t: t,
                speaking: _speaking,
                bookmarked: prefs.isBookmarked(_current.ref),
                onListen: _toggleSpeak,
                onCopy: () async {
                  await Clipboard.setData(ClipboardData(text: _plainText(_current)));
                  if (mounted) _snack(t.copied);
                },
                onShare: _shareSheet,
                onBookmark: () {
                  prefs.toggleBookmark(_current.ref);
                  _snack(prefs.isBookmarked(_current.ref) ? t.saved : t.save);
                },
              ),
              const SizedBox(height: 6),
            ]),
          );
        },
      ),
    );
  }
}

class _VersePage extends StatelessWidget {
  const _VersePage({required this.sloke, required this.t});
  final GitaSloke sloke;
  final T t;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF7B2D0E), Color(0xFFB8470F)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(sloke.text.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 20, height: 1.7, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 18),
        _Section(title: t.transliteration, body: sloke.transliteration.trim()),
        const SizedBox(height: 14),
        _Section(title: t.meaning, body: sloke.cleanMeaning),
        const SizedBox(height: 8),
        Text('← →', textAlign: TextAlign.center, style: TextStyle(color: Colors.black.withValues(alpha: 0.3))),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    if (body.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: GitaApp.saffron, fontSize: 15)),
      const SizedBox(height: 6),
      Text(body, style: const TextStyle(fontSize: 16, height: 1.55)),
    ]);
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.t,
    required this.speaking,
    required this.bookmarked,
    required this.onListen,
    required this.onCopy,
    required this.onShare,
    required this.onBookmark,
  });
  final T t;
  final bool speaking, bookmarked;
  final VoidCallback onListen, onCopy, onShare, onBookmark;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String label, VoidCallback onTap, {Color? color}) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: color ?? GitaApp.maroon),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 12)),
              ]),
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
      ]),
      child: Row(children: [
        item(speaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined, speaking ? t.stop : t.listen, onListen),
        item(Icons.copy_outlined, t.copy, onCopy),
        item(Icons.share_outlined, t.share, onShare),
        item(bookmarked ? Icons.bookmark : Icons.bookmark_border, bookmarked ? t.saved : t.save, onBookmark,
            color: bookmarked ? GitaApp.saffron : null),
      ]),
    );
  }
}
