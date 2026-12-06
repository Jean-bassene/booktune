import 'package:flutter_test/flutter_test.dart';
import 'package:booktune/utils/cache_manager.dart';
import 'package:booktune/models/audiobook.dart';

void main() {
  group('CacheManager', () {
    late CacheManager<String, String> cache;

    setUp(() {
      cache = CacheManager<String, String>(maxSize: 3);
    });

    test('put and get values', () {
      cache.put('key1', 'value1');
      expect(cache.get('key1'), equals('value1'));
    });

    test('cache respects max size', () {
      cache.put('key1', 'value1');
      cache.put('key2', 'value2');
      cache.put('key3', 'value3');
      cache.put('key4', 'value4'); // Should evict key1 (LRU)

      expect(cache.size, equals(3));
      expect(cache.containsKey('key1'), false); // Evicted
      expect(cache.containsKey('key4'), true);
    });

    test('accessed items move to end (LRU)', () {
      cache.put('key1', 'value1');
      cache.put('key2', 'value2');
      cache.put('key3', 'value3');

      // Access key1 - should move to most recent
      cache.get('key1');

      // Add new item - should evict key2 (now least recent)
      cache.put('key4', 'value4');

      expect(cache.containsKey('key1'), true);
      expect(cache.containsKey('key2'), false); // Evicted
      expect(cache.containsKey('key4'), true);
    });

    test('clear removes all items', () {
      cache.put('key1', 'value1');
      cache.put('key2', 'value2');
      cache.clear();

      expect(cache.size, equals(0));
      expect(cache.containsKey('key1'), false);
    });

    test('get stats', () {
      cache.put('key1', 'value1');
      cache.put('key2', 'value2');

      final stats = cache.getStats();
      expect(stats['size'], equals(2));
      expect(stats['maxSize'], equals(3));
    });
  });

  group('Audiobook Model', () {
    test('creates audiobook with all fields', () {
      final book = Audiobook(
        id: 1,
        title: 'Test Book',
        author: 'Test Author',
        filePath: '/path/to/file.mp3',
        duration: 3600,
        coverArtPath: '/path/to/cover.jpg',
        lastPosition: 1800,
        isFavorite: true,
      );

      expect(book.title, equals('Test Book'));
      expect(book.author, equals('Test Author'));
      expect(book.isFavorite, true);
    });

    test('audiobook toMap and fromMap', () {
      final originalBook = Audiobook(
        id: 1,
        title: 'Test Book',
        author: 'Test Author',
        filePath: '/path/to/file.mp3',
        duration: 3600,
        coverArtPath: '/path/to/cover.jpg',
        lastPosition: 1800,
        isFavorite: true,
      );

      final map = originalBook.toMap();
      final recoveredBook = Audiobook.fromMap(map);

      expect(recoveredBook.title, equals(originalBook.title));
      expect(recoveredBook.author, equals(originalBook.author));
      expect(recoveredBook.lastPosition, equals(1800));
    });

    test('validates corrupted position data', () {
      // Simulating corrupted data where lastPosition > duration
      final corruptMap = {
        'id': 1,
        'title': 'Test Book',
        'author': 'Test Author',
        'filePath': '/path/to/file.mp3',
        'duration': 3600,
        'lastPosition': 5000, // > duration!
        'dateImported': DateTime.now().millisecondsSinceEpoch,
      };

      final book = Audiobook.fromMap(corruptMap);
      expect(book.lastPosition, equals(0)); // Should be reset to 0
    });

    test('handles null duration', () {
      final map = {
        'id': 1,
        'title': 'Test Book',
        'author': 'Test Author',
        'filePath': '/path/to/file.mp3',
        'duration': null,
        'lastPosition': 0,
        'dateImported': DateTime.now().millisecondsSinceEpoch,
      };

      final book = Audiobook.fromMap(map);
      expect(book.duration, isNull);
    });
  });
}
