/// Cache management utility with LRU (Least Recently Used) eviction
class CacheManager<K, V> {
  final int maxSize;
  final Map<K, V> _cache = {};
  final List<K> _accessOrder = []; // Track access order for LRU

  CacheManager({this.maxSize = 100});

  /// Add or update a value in the cache
  void put(K key, V value) {
    if (_cache.containsKey(key)) {
      // Remove from access order and re-add at end
      _accessOrder.remove(key);
    } else if (_cache.length >= maxSize) {
      // Evict least recently used
      final lruKey = _accessOrder.removeAt(0);
      _cache.remove(lruKey);
    }

    _cache[key] = value;
    _accessOrder.add(key);
  }

  /// Get a value and mark as recently used
  V? get(K key) {
    if (_cache.containsKey(key)) {
      // Move to end (most recently used)
      _accessOrder.remove(key);
      _accessOrder.add(key);
      return _cache[key];
    }
    return null;
  }

  /// Check if key exists
  bool containsKey(K key) => _cache.containsKey(key);

  /// Clear all cache
  void clear() {
    _cache.clear();
    _accessOrder.clear();
  }

  /// Get cache size
  int get size => _cache.length;

  /// Get cache hit rate (for diagnostics)
  Map<String, int> getStats() {
    return {
      'size': _cache.length,
      'maxSize': maxSize,
      'accessOrderLength': _accessOrder.length,
    };
  }
}
