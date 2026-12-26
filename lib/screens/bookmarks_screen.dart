import 'package:flutter/material.dart';

import '../services/app_prefs.dart';
import '../widgets/banner_ad_widget.dart';
import 'verse_reader_screen.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppPrefs.instance,
      builder: (context, _) {
        final prefs = AppPrefs.instance;
        final t = T(prefs.hindi);
        final refs = prefs.bookmarks;
        return Scaffold(
          appBar: AppBar(title: Text(t.bookmarks)),
          bottomNavigationBar: const BannerAdWidget(),
          body: refs.isEmpty
              ? Center(child: Text(t.noBookmarks))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: refs.length,
                  itemBuilder: (context, i) {
                    final p = refs[i].split('.').map(int.parse).toList();
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.bookmark, color: Color(0xFFE65100)),
                        title: Text('${t.chapter(p[0])} • ${t.verse(p[1])}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => prefs.toggleBookmark(refs[i]),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (_) => VerseReaderScreen(chapter: p[0], initialVerse: p[1])),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
