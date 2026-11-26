// Problem Statement: Implement a generic LRUCache with a fixed capacity. When the cache is full, inserting a new key must evict the least recently used entry.

class LRUCache<K, V> {
  final int capacity;
  final Map<K, V> _cache = {};
  final List<K> _order = [];

  LRUCache(this.capacity);

  V? get(K key) {
    if (_cache.containsKey(key)) {
      _order.remove(key);
      _order.add(key);
      return _cache[key];
    }
    return null;
  }

  void put(K key, V value) {
    if (_cache.containsKey(key)) {
      _order.remove(key);
    } else if (_cache.length >= capacity) {
      K lruKey = _order.removeAt(0);
      _cache.remove(lruKey);
    }
    _cache[key] = value;
    _order.add(key);
  }
}

void main() {
  LRUCache<int, String> cache = LRUCache(2);
  cache.put(1, "one");
  cache.put(2, "two");
  print(cache.get(1)); // Output: one
  cache.put(3, "three"); // Evicts key 2
  print(cache.get(2)); // Output: null
  cache.put(4, "four"); // Evicts key 1
  print(cache.get(1)); // Output: null
  print(cache.get(3)); // Output: three
  print(cache.get(4)); // Output: four
}
