/// Public, in-memory discovery-source health. Keys are source labels/hosts,
/// never complete URLs, paths, query strings, playlist contents or credentials.
class CatalogSourceHealthSnapshot {
  const CatalogSourceHealthSnapshot({
    required this.sourceId,
    required this.failureCount,
    required this.coolingDown,
    this.lastSuccessAt,
    this.retryAt,
  });

  final String sourceId;
  final int failureCount;
  final bool coolingDown;
  final DateTime? lastSuccessAt;
  final DateTime? retryAt;
}

class CatalogSourceHealthRegistry {
  CatalogSourceHealthRegistry({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const int _maxEntries = 128;
  static const int _baseDelaySeconds = 15;
  static const int _maxDelaySeconds = 300;

  final DateTime Function() _clock;
  final Map<String, _CatalogSourceHealthEntry> _entries =
      <String, _CatalogSourceHealthEntry>{};

  String _key(String sourceId) {
    final raw = sourceId.trim();
    if (raw.isEmpty) return '';
    // Defend against accidentally passing a full URL into this registry.
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return uri.host.toLowerCase();
    }
    final normalized = raw.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9._:@-]'),
      '_',
    );
    return normalized.length <= 100 ? normalized : normalized.substring(0, 100);
  }

  bool shouldAttempt(String sourceId, {DateTime? now}) {
    final key = _key(sourceId);
    if (key.isEmpty) return true;
    final entry = _entries[key];
    if (entry == null || entry.retryAt == null) return true;
    return !entry.retryAt!.isAfter(now ?? _clock());
  }

  void recordSuccess(String sourceId, {DateTime? now}) {
    final key = _key(sourceId);
    if (key.isEmpty) return;
    final entry = _entries.putIfAbsent(key, _CatalogSourceHealthEntry.new);
    entry.failureCount = 0;
    entry.retryAt = null;
    entry.lastSuccessAt = now ?? _clock();
    _trim();
  }

  void recordFailure(String sourceId, {DateTime? now}) {
    final key = _key(sourceId);
    if (key.isEmpty) return;
    final entry = _entries.putIfAbsent(key, _CatalogSourceHealthEntry.new);
    entry.failureCount = entry.failureCount < 16 ? entry.failureCount + 1 : 16;
    entry.lastFailureAt = now ?? _clock();
    final exponent = entry.failureCount - 1 > 5 ? 5 : entry.failureCount - 1;
    final exponentialDelay = _baseDelaySeconds * (1 << exponent);
    final delaySeconds = exponentialDelay > _maxDelaySeconds
        ? _maxDelaySeconds
        : exponentialDelay;
    entry.retryAt = entry.lastFailureAt!.add(Duration(seconds: delaySeconds));
    _trim();
  }

  List<CatalogSourceHealthSnapshot> get snapshots {
    final now = _clock();
    final result =
        _entries.entries
            .map((entry) {
              final value = entry.value;
              return CatalogSourceHealthSnapshot(
                sourceId: entry.key,
                failureCount: value.failureCount,
                coolingDown:
                    value.retryAt != null && value.retryAt!.isAfter(now),
                lastSuccessAt: value.lastSuccessAt,
                retryAt: value.retryAt,
              );
            })
            .toList(growable: false)
          ..sort((a, b) => a.sourceId.compareTo(b.sourceId));
    return result;
  }

  int get coolingDownCount =>
      snapshots.where((entry) => entry.coolingDown).length;

  void _trim() {
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

class _CatalogSourceHealthEntry {
  int failureCount = 0;
  DateTime? lastSuccessAt;
  DateTime? lastFailureAt;
  DateTime? retryAt;
}

class CatalogDiscoveryLimits {
  const CatalogDiscoveryLimits._();

  static const int maxConfiguredAddons = 64;
  static const int maxCatalogSearchRequests = 128;
  static const int maxConcurrentRequests = 8;
  static const int maxResults = 400;
  static const Duration requestTimeout = Duration(seconds: 8);
}

Future<List<T>> runCatalogTasksBounded<T>(
  Iterable<Future<T> Function()> operations, {
  int maxConcurrent = CatalogDiscoveryLimits.maxConcurrentRequests,
}) async {
  final tasks = operations.toList(growable: false);
  if (tasks.isEmpty) return <T>[];
  final concurrency = maxConcurrent < tasks.length
      ? (maxConcurrent < 1 ? 1 : maxConcurrent)
      : tasks.length;
  final output = List<T?>.filled(tasks.length, null);
  var nextIndex = 0;

  Future<void> worker() async {
    while (true) {
      final index = nextIndex++;
      if (index >= tasks.length) return;
      output[index] = await tasks[index]();
    }
  }

  await Future.wait(List<Future<void>>.generate(concurrency, (_) => worker()));
  return output.cast<T>();
}

List<String> catalogIdentityKeys({
  required String type,
  required String id,
  required String name,
  required String year,
}) {
  final normalizedType = type.trim().toLowerCase();
  if (normalizedType.isEmpty) return const <String>[];

  final keys = <String>[];
  final normalizedId = id.trim().toLowerCase();
  if (normalizedId.isNotEmpty) {
    keys.add('id:$normalizedType:$normalizedId');
  }

  final normalizedName = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'''[.,!?:;()'"“”‘’\[\]{}\-_/]+'''), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final yearMatch = RegExp(r'\b(18|19|20|21)\d{2}\b').firstMatch(year);
  if (normalizedName.length > 1 && yearMatch != null) {
    keys.add(
      'title:' +
          normalizedType +
          ':' +
          normalizedName +
          ':' +
          yearMatch.group(0)!,
    );
  }
  return keys;
}

List<T> mergeCatalogResults<T>(
  Iterable<T> input, {
  required List<String> Function(T item) identityKeys,
  required T Function(T current, T incoming) merge,
  int maxResults = CatalogDiscoveryLimits.maxResults,
}) {
  if (maxResults <= 0) return <T>[];
  final values = <T>[];
  final parents = <int>[];
  final keyToIndex = <String, int>{};

  int root(int index) {
    var current = index;
    while (parents[current] != current) {
      parents[current] = parents[parents[current]];
      current = parents[current];
    }
    return current;
  }

  for (final item in input) {
    final keys = identityKeys(
      item,
    ).map((key) => key.trim()).where((key) => key.isNotEmpty).toSet();
    final matches = <int>{};
    for (final key in keys) {
      final found = keyToIndex[key];
      if (found != null) matches.add(root(found));
    }

    if (matches.isEmpty) {
      if (values.length >= maxResults) continue;
      final index = values.length;
      values.add(item);
      parents.add(index);
      for (final key in keys) {
        keyToIndex[key] = index;
      }
      continue;
    }

    final roots = matches.toList()..sort();
    final target = roots.first;
    var combined = values[target];
    for (final other in roots.skip(1)) {
      if (other == target) continue;
      combined = merge(combined, values[other]);
      parents[other] = target;
    }
    combined = merge(combined, item);
    values[target] = combined;
    for (final key in keys) {
      keyToIndex[key] = target;
    }
  }

  return List<T>.unmodifiable([
    for (var index = 0; index < values.length; index++)
      if (root(index) == index) values[index],
  ]);
}
