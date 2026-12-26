import 'package:flutter/material.dart';

import '../data/gita_models.dart';
import '../data/gita_repository.dart';
import '../main.dart';
import '../services/app_prefs.dart';
import '../widgets/banner_ad_widget.dart';
import 'verse_reader_screen.dart';

class ChapterScreen extends StatefulWidget {
  const ChapterScreen({super.key, required this.chapter});
  final GitaChapter chapter;

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  late Future<List<GitaSloke>> _future = GitaRepository.instance.chapter(widget.chapter.number);

  @override
  Widget build(BuildContext context) {
    final hindi = AppPrefs.instance.hindi;
    final t = T(hindi);
    final ch = widget.chapter;
    return Scaffold(
      appBar: AppBar(
        title: Column(children: [
          Text(t.chapter(ch.number), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          Text(hindi ? ch.hindiTopic : ch.englishTopic, style: const TextStyle(fontSize: 12)),
        ]),
      ),
      bottomNavigationBar: const BannerAdWidget(),
      body: FutureBuilder<List<GitaSloke>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: GitaApp.saffron));
          }
          if (snap.hasError || (snap.data?.isEmpty ?? true)) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(t.loadError),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => setState(() => _future = GitaRepository.instance.chapter(ch.number, refresh: true)),
                  child: Text(t.retry),
                ),
              ]),
            );
          }
          final verses = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: verses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final v = verses[i];
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                elevation: 1,
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: CircleAvatar(
                    backgroundColor: GitaApp.maroon,
                    foregroundColor: Colors.white,
                    radius: 18,
                    child: Text('${v.verse}', style: const TextStyle(fontSize: 13)),
                  ),
                  title: Text(v.firstLine, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: AppPrefs.instance.isBookmarked(v.ref)
                      ? const Icon(Icons.bookmark, color: GitaApp.saffron)
                      : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => VerseReaderScreen(chapter: ch.number, initialVerse: v.verse)),
                  ).then((_) => setState(() {})),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
