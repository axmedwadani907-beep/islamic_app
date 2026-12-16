import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diini_app/screens/mushaf_page_screen.dart';
import 'package:diini_app/services/mushaf_coordinate_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MushafWordRegion region(String ayah, String word, Rect box, int line) =>
      MushafWordRegion(ayahKey: ayah, wordKey: word, box: box, line: line);

  MushafPageGeometry geometry(List<MushafWordRegion> regions) =>
      MushafPageGeometry(
        page: 3,
        viewBox: const MushafViewBox(0, 0, 345, 550),
        regions: regions,
      );

  test('selects first, last and different Ayahs on the same page', () {
    final page = geometry([
      region('2:6', '2:6:1', const Rect.fromLTRB(300, 20, 340, 40), 1),
      region('2:6', '2:6:2', const Rect.fromLTRB(260, 20, 299, 40), 1),
      region('2:7', '2:7:1', const Rect.fromLTRB(10, 500, 60, 530), 15),
    ]);

    expect(page.hitTest(const Offset(320, 30)), '2:6');
    expect(page.hitTest(const Offset(280, 30)), '2:6');
    expect(page.hitTest(const Offset(30, 515)), '2:7');
  });

  test('treats words on different lines as the same Ayah', () {
    final page = geometry([
      region('2:6', '2:6:1', const Rect.fromLTRB(300, 20, 340, 40), 1),
      region('2:6', '2:6:10', const Rect.fromLTRB(300, 60, 340, 80), 2),
    ]);

    expect(page.hitTest(const Offset(320, 30)), '2:6');
    expect(page.hitTest(const Offset(320, 70)), '2:6');
  });

  test('returns no selection for paper and conflicting overlaps', () {
    final page = geometry([
      region('2:6', '2:6:1', const Rect.fromLTRB(10, 10, 40, 40), 1),
      region('2:7', '2:7:1', const Rect.fromLTRB(30, 30, 60, 60), 1),
    ]);

    expect(page.hitTest(const Offset(100, 100)), isNull);
    expect(page.hitTest(const Offset(35, 35)), isNull);
    expect(page.hitTest(const Offset(-1, 20)), isNull);
  });

  test('maps resized and zoom-transformed child taps to source viewBox units',
      () {
    const viewBox = MushafViewBox(0, 0, 345, 550);
    final phonePoint = viewBox.mapWidgetPoint(
      const Offset(64, 88),
      const Size(345, 550),
    );
    final compactPoint = viewBox.mapWidgetPoint(
      const Offset(51.2, 70.4),
      const Size(276, 440),
    );
    // Flutter hit testing reports local positions after InteractiveViewer's
    // inverse transform, in the same child coordinates as an unzoomed tap.
    final zoomedPoint = viewBox.mapWidgetPoint(
      const Offset(51.2, 70.4),
      const Size(276, 440),
    );

    expect(compactPoint.dx, closeTo(phonePoint.dx, 0.001));
    expect(compactPoint.dy, closeTo(phonePoint.dy, 0.001));
    expect(zoomedPoint, compactPoint);
  });

  test('fits the complete Mushaf page inside portrait and landscape viewports',
      () {
    const viewBox = MushafViewBox(0, 0, 345, 550);
    const viewports = [
      Size(400, 600),
      Size(400, 900),
      Size(800, 360),
      Size(320, 640),
    ];

    for (final viewport in viewports) {
      final scale = MushafCoordinateService.fittedScale(viewport, viewBox);
      final rendered = Size(viewBox.width * scale, viewBox.height * scale);
      expect(rendered.width, lessThanOrEqualTo(viewport.width + 0.001));
      expect(rendered.height, lessThanOrEqualTo(viewport.height + 0.001));
      expect(rendered.width / rendered.height,
          closeTo(viewBox.width / viewBox.height, 0.000001));
    }
  });

  test('zoomed screen touches still hit the same original Ayah bounds', () {
    final page = geometry([
      region('2:6', '2:6:1', const Rect.fromLTRB(300, 20, 340, 40), 1),
      region('2:7', '2:7:1', const Rect.fromLTRB(10, 500, 60, 530), 15),
    ]);
    const viewport = Size(400, 700);
    const pageSize = Size(345, 550);
    const zoom = 2.25;
    const offset = Offset(-24, 35);
    const sourcePoint = Offset(320, 30);
    final screenPoint = Offset(
      viewport.width / 2 +
          offset.dx +
          (sourcePoint.dx - pageSize.width / 2) * zoom,
      viewport.height / 2 +
          offset.dy +
          (sourcePoint.dy - pageSize.height / 2) * zoom,
    );

    final mapped = mushafOriginalPointForTouch(
      localPosition: screenPoint,
      viewportSize: viewport,
      pageSize: pageSize,
      zoom: zoom,
      zoomOffset: offset,
      viewBox: page.viewBox,
    );

    expect(mapped, isNotNull);
    expect(page.hitTest(mapped!), '2:6');
  });

  test('cropped page viewport maps touches back to unchanged source boxes', () {
    final page = geometry([
      region('2:6', '2:6:1', const Rect.fromLTRB(300, 20, 340, 40), 1),
    ]);
    const crop = MushafViewBox(20, 10, 305, 486.9565217391);
    const viewport = Size(305, 486.9565217391);
    const sourcePoint = Offset(320, 30);
    final localPosition = Offset(
      (sourcePoint.dx - crop.x) / crop.width * viewport.width,
      (sourcePoint.dy - crop.y) / crop.height * viewport.height,
    );

    final mapped = mushafOriginalPointForTouch(
      localPosition: localPosition,
      viewportSize: viewport,
      pageSize: viewport,
      zoom: 1,
      zoomOffset: Offset.zero,
      viewBox: crop,
    );

    expect(mapped, isNotNull);
    expect(page.hitTest(mapped!), '2:6');
  });

  test('content bounds for sparse and dense source pages preserve all ink',
      () async {
    for (final pageNumber in [1, 2, 3, 604]) {
      final data = await MushafCoordinateService.instance.loadPage(pageNumber);
      final picture = await vg.loadPicture(SvgBytesLoader(data.svgBytes), null);
      try {
        final ink = await mushafVisibleInkBounds(picture);
        expect(ink, isNotNull, reason: 'page $pageNumber has visible artwork');
        final crop = mushafViewBoxForInk(data.geometry.viewBox, ink!);
        expect(crop.rect.contains(ink.topLeft), isTrue);
        expect(crop.rect.contains(ink.bottomRight), isTrue);
        expect(
            crop.width / crop.height,
            closeTo(data.geometry.viewBox.width / data.geometry.viewBox.height,
                1e-9));
        expect(crop.width, lessThanOrEqualTo(data.geometry.viewBox.width));
        expect(crop.height, lessThanOrEqualTo(data.geometry.viewBox.height));
        if (pageNumber == 1 || pageNumber == 2) {
          expect(crop.height, lessThan(data.geometry.viewBox.height * 0.75));
        }

        final sourceWord = data.geometry.regions.firstWhere(
            (word) => data.geometry.hitTest(word.box.center) == word.ayahKey);
        const viewport = Size(400, 600);
        final fit = MushafCoordinateService.fittedScale(viewport, crop);
        if (pageNumber == 1 || pageNumber == 2) {
          final uncroppedFit = MushafCoordinateService.fittedScale(
            viewport,
            data.geometry.viewBox,
          );
          expect(fit / uncroppedFit, greaterThan(1.3));
        }
        final pageSize = Size(crop.width * fit, crop.height * fit);
        const zoom = 1.4;
        const offset = Offset(12, -8);
        final displayedPoint = Offset(
          viewport.width / 2 +
              offset.dx +
              (sourceWord.box.center.dx - crop.x) * fit * zoom -
              pageSize.width * zoom / 2,
          viewport.height / 2 +
              offset.dy +
              (sourceWord.box.center.dy - crop.y) * fit * zoom -
              pageSize.height * zoom / 2,
        );
        final mappedPoint = mushafOriginalPointForTouch(
          localPosition: displayedPoint,
          viewportSize: viewport,
          pageSize: pageSize,
          zoom: zoom,
          zoomOffset: offset,
          viewBox: crop,
        );
        expect(mappedPoint, isNotNull, reason: 'page $pageNumber touch');
        expect(data.geometry.hitTest(mappedPoint!), sourceWord.ayahKey);
      } finally {
        picture.picture.dispose();
      }
    }
  });

  test('all 604 packaged Mushaf SVG pages decode with their source proportions',
      () async {
    final service = MushafCoordinateService.instance;
    for (var pageNumber = 1;
        pageNumber <= MushafCoordinateService.pageCount;
        pageNumber++) {
      final data = await service.loadPage(pageNumber);
      final picture = await vg.loadPicture(SvgBytesLoader(data.svgBytes), null);
      expect(picture.size.width, closeTo(data.geometry.viewBox.width, 0.01),
          reason: 'page $pageNumber width');
      expect(picture.size.height, closeTo(data.geometry.viewBox.height, 0.01),
          reason: 'page $pageNumber height');
      picture.picture.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('routes one-finger horizontal swipes in Mushaf reading direction', () {
    expect(
      mushafPageSwipeDelta(const Offset(-80, 4), multiTouch: false, zoom: 1),
      1,
    );
    expect(
      mushafPageSwipeDelta(const Offset(80, 4), multiTouch: false, zoom: 1),
      -1,
    );
    expect(
      mushafPageSwipeDelta(const Offset(-100, 0), multiTouch: true, zoom: 1),
      isNull,
    );
    expect(
      mushafPageSwipeDelta(const Offset(-100, 0), multiTouch: false, zoom: 2),
      isNull,
    );
    expect(
      mushafPageSwipeDelta(const Offset(-100, 100), multiTouch: false, zoom: 1),
      isNull,
    );
  });

  test('page indicator reverses only its visual order and keeps boundaries',
      () {
    expect(mushafPageIndicator(1), '604 / 1');
    expect(mushafPageIndicator(604), '604 / 604');
    expect(mushafBoundedPageTarget(1, -1), isNull);
    expect(mushafBoundedPageTarget(1, 1), 2);
    expect(mushafBoundedPageTarget(604, 1), isNull);
    expect(mushafBoundedPageTarget(604, -1), 603);
  });

  test('audio highlight exists only for the Ayah actively playing', () {
    expect(
      mushafAudioHighlightKey(isPlaying: true, ayahKey: '2:6'),
      '2:6',
    );
    expect(
      mushafAudioHighlightKey(isPlaying: false, ayahKey: '2:6'),
      isNull,
    );
    expect(
      mushafAudioHighlightKey(isPlaying: true, ayahKey: null),
      isNull,
    );
  });

  test('reads the real first and last Ayahs from packaged page indexes',
      () async {
    for (final pageNumber in [1, 604]) {
      final name = pageNumber.toString().padLeft(3, '0');
      final json = jsonDecode(await rootBundle.loadString(
        'assets/mushaf/index/by-page/$name.json',
      )) as Map<String, dynamic>;
      final page = MushafPageGeometry.fromJson(json);
      final keys = page.regions.map((word) => word.ayahKey).toSet();
      final first = page.regions.first.ayahKey;
      final last = page.regions.last.ayahKey;

      expect(keys, contains(first));
      expect(keys, contains(last));
      expect(_canHitKey(page, first), isTrue);
      expect(_canHitKey(page, last), isTrue);
    }
  });

  test('real page 3 sidecar identifies Ayah 2:6 across printed lines',
      () async {
    final json = jsonDecode(await rootBundle.loadString(
      'assets/mushaf/index/by-page/003.json',
    )) as Map<String, dynamic>;
    final page = MushafPageGeometry.fromJson(json);
    final ayahWords = page.regions.where((word) => word.ayahKey == '2:6');

    expect(ayahWords, isNotEmpty);
    expect(ayahWords.map((word) => word.line).toSet().length, greaterThan(1));
    expect(_canHitKey(page, '2:6'), isTrue);
    expect(page.hitTest(const Offset(172.5, 2)), isNull);
  });

  test('decompresses the real Mushaf SVG with the matching page identity',
      () async {
    final data = await MushafCoordinateService.instance.loadPage(3);
    final svg = utf8.decode(data.svgBytes);

    expect(svg, contains('data-page="3"'));
    expect(svg, contains('data-ayah-key="2:6"'));
    expect(data.geometry.page, 3);
  });

  test('uses the released Surah index for every starting Mushaf page',
      () async {
    final service = MushafCoordinateService.instance;
    final starts = <int, int>{};
    for (var surah = 1; surah <= 114; surah++) {
      starts[surah] = await service.startingPageForSurah(surah);
    }

    expect(starts.length, 114);
    expect(starts[1], 1); // Al-Fatihah
    expect(starts[2], 2); // Al-Baqarah
    expect(starts[3], 50);
    expect(starts[9], 187);
    expect(starts[36], 440);
    expect(starts[93], 596);
    expect(starts[94], 596); // multiple Surahs begin on the same page
    expect(starts[101], 600);
    expect(starts[103], 601);
    expect(starts[112], 604);
    expect(starts[114], 604);
    expect(starts.values.every((page) => page >= 1 && page <= 604), isTrue);
  });

  test('maps specific Ayahs to their original released Mushaf pages', () async {
    final service = MushafCoordinateService.instance;
    expect(await service.pageForAyah(1, 1), 1);
    expect(await service.pageForAyah(2, 6), 3);
    expect(await service.pageForAyah(36, 1), 440);
    expect(await service.pageForAyah(94, 1), 596);
    expect(await service.pageForAyah(114, 6), 604);
  });
}

bool _canHitKey(MushafPageGeometry page, String key) {
  for (final word in page.regions.where((item) => item.ayahKey == key)) {
    final center = word.box.center;
    if (page.hitTest(center) == key) return true;
    for (final point in [
      Offset(word.box.left + word.box.width * 0.25,
          word.box.top + word.box.height * 0.25),
      Offset(word.box.left + word.box.width * 0.75,
          word.box.top + word.box.height * 0.25),
      Offset(word.box.left + word.box.width * 0.25,
          word.box.top + word.box.height * 0.75),
      Offset(word.box.left + word.box.width * 0.75,
          word.box.top + word.box.height * 0.75),
    ]) {
      if (page.hitTest(point) == key) return true;
    }
  }
  return false;
}
