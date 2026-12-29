import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

class WordService {
  final Random _random;
  final AssetBundle _bundle;

  List<String>? _targets5;
  List<String>? _valid5;
  List<String>? _words4;
  List<String>? _words6;

  WordService({Random? random, AssetBundle? bundle})
      : _random = random ?? Random(),
        _bundle = bundle ?? rootBundle;

  Future<void> ensureLoaded(int length) async {
    switch (length) {
      case 4:
        _words4 ??= await _loadList('assets/words/words_4.txt');
        break;
      case 6:
        _words6 ??= await _loadList('assets/words/words_6.txt');
        break;
      default:
        _targets5 ??= (await _loadList('assets/words/targets_5.txt'))
          ..shuffle(Random(20261123));
        _valid5 ??= await _loadList('assets/words/valid_5.txt');
        break;
    }
  }

  Future<void> ensureAllLoaded() async {
    await Future.wait([
      ensureLoaded(4),
      ensureLoaded(5),
      ensureLoaded(6),
    ]);
  }

  Future<List<String>> _loadList(String path) async {
    final raw = await _bundle.loadString(path);
    return LineSplitter.split(raw)
        .map((w) => w.trim())
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
  }

  String getDailyWord([DateTime? date]) {
    final targets = _targets5;
    if (targets == null || targets.isEmpty) {
      throw StateError('5-letter words not loaded');
    }
    final targetDate = date?.toUtc() ?? DateTime.now().toUtc();
    final epoch = DateTime.utc(2026, 11, 23);
    final days = DateTime.utc(targetDate.year, targetDate.month, targetDate.day)
        .difference(epoch)
        .inDays;
    final index = days % targets.length;
    return targets[index < 0 ? 0 : index];
  }

  int getDailyNumber([DateTime? date]) {
    final targetDate = date?.toUtc() ?? DateTime.now().toUtc();
    final epoch = DateTime.utc(2026, 11, 23);
    final days = DateTime.utc(targetDate.year, targetDate.month, targetDate.day)
        .difference(epoch)
        .inDays;
    return days < 0 ? 1 : days + 1;
  }

  String getRandomWord({int length = 5}) {
    final list = switch (length) {
      4 => _words4,
      6 => _words6,
      _ => _targets5,
    };
    if (list == null || list.isEmpty) {
      throw StateError('$length-letter words not loaded');
    }
    return list[_random.nextInt(list.length)];
  }

  bool isValidWord(String word, {int? length}) {
    final upper = word.toUpperCase();
    final len = length ?? upper.length;
    final list = switch (len) {
      4 => _words4,
      6 => _words6,
      5 => _valid5,
      _ => null,
    };
    if (list == null) {
      return false;
    }
    return _binarySearch(list, upper);
  }

  bool _binarySearch(List<String> sorted, String target) {
    var low = 0;
    var high = sorted.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final cmp = sorted[mid].compareTo(target);
      if (cmp == 0) {
        return true;
      }
      if (cmp < 0) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return false;
  }
}
