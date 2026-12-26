import 'package:flutter/material.dart';

import '../data/gita_models.dart';
import '../data/gita_repository.dart';
import '../main.dart';
import '../services/ad_service.dart';
import '../services/app_prefs.dart';
import '../widgets/banner_ad_widget.dart';
import 'bookmarks_screen.dart';
import 'chapter_screen.dart';
import 'verse_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<GitaSloke?> _daily = _loadDaily();

  Future<GitaSloke?> _loadDaily() {
    final (c, v) = GitaRepository.instance.todaysPick();
    return GitaRepository.instance.verse(c, v);
  }

  void _openChapter(GitaChapter ch) {
    // Natural break between chapters: the only place an interstitial may appear.
    AdService.instance.maybeShowInterstitial(() {
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ChapterScreen(chapter: ch)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppPrefs.instance;
    final t = T(prefs.hindi);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.appTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: t.bookmarks,
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute<void>(builder: (_) => const BookmarksScreen())),
          ),
          PopupMenuButton<bool>(
            tooltip: t.language,
            icon: const Icon(Icons.translate),
            onSelected: prefs.setHindi,
            itemBuilder: (_) => const [
              PopupMenuItem(value: true, child: Text('हिन्दी')),
              PopupMenuItem(value: false, child: Text('English')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const BannerAdWidget(),
      body: RefreshIndicator(
        onRefresh: () async => setState(() => _daily = _loadDaily()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 3,
                child: Image.asset('assets/images/gita_banner.jpg', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 16),
            _DailyCard(future: _daily, t: t, onRetry: () => setState(() => _daily = _loadDaily())),
            if (prefs.lastRead != null) ...[
              const SizedBox(height: 12),
              _ContinueTile(ref: prefs.lastRead!, t: t),
            ],
            const SizedBox(height: 20),
            Text(t.chapters,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: GitaApp.maroon)),
            const SizedBox(height: 8),
            for (final ch in kGitaChapters)
              _ChapterTile(chapter: ch, hindi: prefs.hindi, t: t, onTap: () => _openChapter(ch)),
          ],
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.future, required this.t, required this.onRetry});
  final Future<GitaSloke?> future;
  final T t;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF7B2D0E), Color(0xFFB8470F)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: FutureBuilder<GitaSloke?>(
        future: future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const SizedBox(height: 90, child: Center(child: CircularProgressIndicator(color: Colors.white)));
          }
          final v = snap.data;
          if (v == null) {
            return Row(children: [
              Expanded(child: Text(t.loadError, style: const TextStyle(color: Colors.white))),
              TextButton(onPressed: onRetry, child: Text(t.retry, style: const TextStyle(color: Color(0xFFFFD54F)))),
            ]);
          }
          return InkWell(
            onTap: () => Navigator.push(context,
                MaterialPageRoute<void>(builder: (_) => VerseReaderScreen(chapter: v.chapter, initialVerse: v.verse))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${t.verseOfDay}  •  ${v.chapter}.${v.verse}',
                  style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(v.text.trim(),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.5)),
            ]),
          );
        },
      ),
    );
  }
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile({required this.ref, required this.t});
  final String ref;
  final T t;

  @override
  Widget build(BuildContext context) {
    final p = ref.split('.').map(int.parse).toList();
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.menu_book, color: GitaApp.saffron),
        title: Text(t.continueReading),
        subtitle: Text('${t.chapter(p[0])} • ${t.verse(p[1])}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
            context, MaterialPageRoute<void>(builder: (_) => VerseReaderScreen(chapter: p[0], initialVerse: p[1]))),
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.chapter, required this.hindi, required this.t, required this.onTap});
  final GitaChapter chapter;
  final bool hindi;
  final T t;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              CircleAvatar(
                backgroundColor: GitaApp.saffron,
                foregroundColor: Colors.white,
                child: Text('${chapter.number}'),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.chapter(chapter.number), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(hindi ? chapter.hindiTopic : chapter.englishTopic,
                      style: const TextStyle(color: GitaApp.maroon)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: Colors.black38),
            ]),
          ),
        ),
      ),
    );
  }
}
