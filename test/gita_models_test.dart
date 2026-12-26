import 'package:flutter_test/flutter_test.dart';
import 'package:gita/data/gita_models.dart';
import 'package:gita/data/gita_repository.dart';
import 'package:gita/services/ad_config.dart';

void main() {
  test('parses chapter response and cleans meaning marker', () {
    const body =
        '{"success":true,"data":{"chapter":"1","total_shloks":2,"shloks":['
        '{"chapter":1,"verse":2,"text":"b","transliteration":"t","meaning":"।।1.2।।अर्थ"},'
        '{"chapter":1,"verse":1,"text":"a\\nline2","transliteration":"t","meaning":"m"}]}}';
    final list = GitaSloke.listFromResponse(body);
    expect(list.map((s) => s.verse), [1, 2]);
    expect(list.last.cleanMeaning, 'अर्थ');
    expect(list.first.firstLine, 'a');
  });

  test('has 18 chapters and a valid daily pick', () {
    expect(kGitaChapters.length, 18);
    final (c, v) = GitaRepository.instance.todaysPick(DateTime(2027, 1, 1));
    expect(c, inInclusiveRange(1, 18));
    expect(v, greaterThan(0));
  });

  test('ads use test unit ids while real ids are empty', () {
    expect(AdConfig.banner, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdConfig.interstitial, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdConfig.rewarded, startsWith('ca-app-pub-3940256099942544/'));
  });
}
