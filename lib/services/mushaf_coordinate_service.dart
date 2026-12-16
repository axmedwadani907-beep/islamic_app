import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

@immutable
class MushafViewBox {
  final double x;
  final double y;
  final double width;
  final double height;

  const MushafViewBox(this.x, this.y, this.width, this.height);

  factory MushafViewBox.parse(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).map(double.parse).toList();
    if (parts.length != 4 || parts[2] <= 0 || parts[3] <= 0) {
      throw FormatException('Invalid Mushaf view_box: $value');
    }
    return MushafViewBox(parts[0], parts[1], parts[2], parts[3]);
  }

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  Offset mapWidgetPoint(Offset point, Size renderedSize) {
    if (renderedSize.width <= 0 || renderedSize.height <= 0) {
      throw ArgumentError.value(renderedSize, 'renderedSize');
    }
    return Offset(
      x + point.dx / renderedSize.width * width,
      y + point.dy / renderedSize.height * height,
    );
  }
}

@immutable
class MushafWordRegion {
  final String ayahKey;
  final String wordKey;
  final int line;
  final Rect box;

  const MushafWordRegion({
    required this.ayahKey,
    required this.wordKey,
    required this.line,
    required this.box,
  });

  factory MushafWordRegion.fromJson(Map<String, dynamic> json) {
    final values = (json['box'] as List<dynamic>).cast<num>();
    if (values.length != 4) throw const FormatException('Invalid word box');
    return MushafWordRegion(
      ayahKey: json['ayah_key'] as String,
      wordKey: json['word_key'] as String,
      line: json['line'] as int,
      box: Rect.fromLTRB(
        values[0].toDouble(),
        values[1].toDouble(),
        values[2].toDouble(),
        values[3].toDouble(),
      ),
    );
  }
}

@immutable
class MushafPageGeometry {
  static const double _cellSize = 24;
  final int page;
  final MushafViewBox viewBox;
  final List<MushafWordRegion> regions;
  final Map<int, List<MushafWordRegion>> _spatialIndex;

  MushafPageGeometry({
    required this.page,
    required this.viewBox,
    required List<MushafWordRegion> regions,
  })  : regions = List.unmodifiable(regions),
        _spatialIndex = _buildSpatialIndex(viewBox, regions);

  static Map<int, List<MushafWordRegion>> _buildSpatialIndex(
    MushafViewBox viewBox,
    List<MushafWordRegion> regions,
  ) {
    final cells = <int, List<MushafWordRegion>>{};
    for (final region in regions) {
      final left = ((region.box.left - viewBox.x) / _cellSize).floor();
      final right = ((region.box.right - viewBox.x) / _cellSize).floor();
      final top = ((region.box.top - viewBox.y) / _cellSize).floor();
      final bottom = ((region.box.bottom - viewBox.y) / _cellSize).floor();
      for (var row = top; row <= bottom; row++) {
        for (var column = left; column <= right; column++) {
          cells.putIfAbsent(_cellKey(column, row), () => []).add(region);
        }
      }
    }
    return cells;
  }

  static int _cellKey(int column, int row) => (row << 16) ^ column;

  String? get firstAyahKey => regions.isEmpty ? null : regions.first.ayahKey;

  List<MushafWordRegion> regionsForAyah(String ayahKey) => regions
      .where((region) => region.ayahKey == ayahKey)
      .toList(growable: false);

  factory MushafPageGeometry.fromJson(Map<String, dynamic> json) {
    if (json['schema'] != 'quran-svg-elements/page-words' ||
        json['schema_version'] != '1.0.0') {
      throw const FormatException('Unsupported Mushaf page index schema');
    }
    return MushafPageGeometry(
      page: json['page'] as int,
      viewBox: MushafViewBox.parse(json['view_box'] as String),
      regions: (json['words'] as List<dynamic>)
          .map(
              (word) => MushafWordRegion.fromJson(word as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// Returns null on paper, outside all word bounds, or where different
  /// Ayahs' source bounds overlap. Ambiguous taps never guess an Ayah.
  String? hitTest(Offset point) {
    if (!viewBox.rect.contains(point)) return null;
    String? match;
    final column = ((point.dx - viewBox.x) / _cellSize).floor();
    final row = ((point.dy - viewBox.y) / _cellSize).floor();
    for (final region in _spatialIndex[_cellKey(column, row)] ?? const []) {
      if (!region.box.contains(point)) continue;
      if (match != null && match != region.ayahKey) return null;
      match = region.ayahKey;
    }
    return match;
  }
}

@immutable
class MushafPageData {
  final MushafPageGeometry geometry;
  final Uint8List svgBytes;

  const MushafPageData({required this.geometry, required this.svgBytes});
}

class MushafCoordinateService {
  MushafCoordinateService._();

  static final MushafCoordinateService instance = MushafCoordinateService._();
  static const int pageCount = 604;
  static const int _cacheCapacity = 3;

  final LinkedHashMap<int, Future<MushafPageData>> _cache =
      LinkedHashMap<int, Future<MushafPageData>>();
  Future<Map<int, int>>? _surahStartPages;
  Future<List<_MushafAyahPageRange>>? _ayahPageRanges;

  Future<int> pageForAyah(int surahNumber, int ayahNumber) async {
    if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
      throw ArgumentError('Invalid Ayah reference $surahNumber:$ayahNumber');
    }
    final ranges = await (_ayahPageRanges ??= _readAyahPageRanges());
    final target = surahNumber * 1000 + ayahNumber;
    var low = 0;
    var high = ranges.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final range = ranges[mid];
      if (target < range.first) {
        high = mid - 1;
      } else if (target > range.last) {
        low = mid + 1;
      } else {
        return range.page;
      }
    }
    throw StateError('No Mushaf page for Ayah $surahNumber:$ayahNumber');
  }

  Future<List<_MushafAyahPageRange>> _readAyahPageRanges() async {
    try {
      final json = jsonDecode(await rootBundle.loadString(
        'assets/mushaf/index/pages.json',
      )) as Map<String, dynamic>;
      if (json['schema'] != 'quran-svg-elements/pages' ||
          json['schema_version'] != '1.0.0') {
        throw const FormatException('Unsupported Mushaf pages index schema');
      }
      final pages = (json['pages'] as List<dynamic>)
          .map((entry) =>
              _MushafAyahPageRange.fromJson(entry as Map<String, dynamic>))
          .toList(growable: false);
      if (pages.length != pageCount) {
        throw const FormatException('Mushaf page index must contain 604 pages');
      }
      return pages;
    } catch (_) {
      _ayahPageRanges = null;
      rethrow;
    }
  }

  Future<int> startingPageForSurah(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) {
      throw RangeError.range(surahNumber, 1, 114, 'surahNumber');
    }
    final pages = await (_surahStartPages ??= _readSurahStartPages());
    final page = pages[surahNumber];
    if (page == null) {
      throw StateError('No Mushaf start page for Surah $surahNumber');
    }
    return page;
  }

  Future<Map<int, int>> _readSurahStartPages() async {
    try {
      final json = jsonDecode(await rootBundle.loadString(
        'assets/mushaf/index/surahs.json',
      )) as Map<String, dynamic>;
      if (json['schema'] != 'quran-svg-elements/surahs' ||
          json['schema_version'] != '1.0.0') {
        throw const FormatException('Unsupported Mushaf Surah index schema');
      }
      final result = <int, int>{};
      for (final entry in json['surahs'] as List<dynamic>) {
        final surah = entry as Map<String, dynamic>;
        final number = surah['number'] as int;
        final pageRange = (surah['pages'] as List<dynamic>).cast<int>();
        if (pageRange.length != 2 ||
            pageRange.first < 1 ||
            pageRange.last > pageCount ||
            pageRange.first > pageRange.last ||
            result.containsKey(number)) {
          throw FormatException('Invalid page range for Surah $number');
        }
        result[number] = pageRange.first;
      }
      if (result.length != 114) {
        throw const FormatException('Mushaf index must contain 114 Surahs');
      }
      return Map.unmodifiable(result);
    } catch (_) {
      _surahStartPages = null;
      rethrow;
    }
  }

  Future<MushafPageData> loadPage(int page) {
    if (page < 1 || page > pageCount) {
      throw RangeError.range(page, 1, pageCount, 'page');
    }
    final cached = _cache.remove(page);
    if (cached != null) {
      _cache[page] = cached;
      return cached;
    }

    final future = _readPage(page).catchError((Object error) {
      _cache.remove(page);
      throw error;
    });
    _cache[page] = future;
    while (_cache.length > _cacheCapacity) {
      _cache.remove(_cache.keys.first);
    }
    return future;
  }

  Future<MushafPageData> _readPage(int page) async {
    final name = page.toString().padLeft(3, '0');
    final indexFuture = rootBundle.loadString(
      'assets/mushaf/index/by-page/$name.json',
    );
    final svgFuture = rootBundle.load('assets/mushaf/pages/$name.svg.gz');
    final indexString = await indexFuture;
    final svgData = await svgFuture;
    final json = jsonDecode(indexString) as Map<String, dynamic>;
    final geometry = MushafPageGeometry.fromJson(json);
    if (geometry.page != page) {
      throw FormatException('Mushaf sidecar page mismatch for $page');
    }
    final compressed = svgData.buffer.asUint8List(
      svgData.offsetInBytes,
      svgData.lengthInBytes,
    );
    final svgBytes = Uint8List.fromList(
      const GZipDecoder().decodeBytes(compressed),
    );
    return MushafPageData(geometry: geometry, svgBytes: svgBytes);
  }

  static double fittedScale(Size available, MushafViewBox viewBox) {
    if (available.width <= 0 || available.height <= 0) return 0;
    final widthScale = available.width / viewBox.width;
    final heightScale = available.height / viewBox.height;
    return math.min(widthScale, heightScale);
  }

  @visibleForTesting
  void clearCache() {
    _cache.clear();
    _surahStartPages = null;
    _ayahPageRanges = null;
  }
}

@immutable
class _MushafAyahPageRange {
  final int page;
  final int first;
  final int last;

  const _MushafAyahPageRange(this.page, this.first, this.last);

  factory _MushafAyahPageRange.fromJson(Map<String, dynamic> json) {
    int key(String value) {
      final parts = value.split(':');
      if (parts.length != 2) throw FormatException('Invalid Ayah key $value');
      final surah = int.parse(parts[0]);
      final ayah = int.parse(parts[1]);
      return surah * 1000 + ayah;
    }

    final page = json['page'] as int;
    final first = key(json['first_ayah'] as String);
    final last = key(json['last_ayah'] as String);
    if (page < 1 || page > MushafCoordinateService.pageCount || first > last) {
      throw FormatException('Invalid Ayah range on Mushaf page $page');
    }
    return _MushafAyahPageRange(page, first, last);
  }
}
