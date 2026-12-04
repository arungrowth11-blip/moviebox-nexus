import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/main.dart' as app;
import 'package:moviebox_nexus/src/catalog/discovery_policy.dart';

Future<void> _sendJson(HttpResponse response, Object value) async {
  response.statusCode = HttpStatus.ok;
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(value));
  await response.close();
}

Future<T> _withRealHttpClient<T>(Future<T> Function() action) {
  return HttpOverrides.runZoned(
    action,
    createHttpClient: (_) => Zone.root.run(() => HttpClient()),
  );
}

class _Fixture {
  const _Fixture({
    required this.id,
    required this.title,
    required this.year,
    required this.sources,
  });

  final String id;
  final String title;
  final String year;
  final List<String> sources;
}

void main() {
  test('source health applies bounded exponential cooldown and resets', () {
    var now = DateTime.utc(2026, 12, 4);
    final registry = CatalogSourceHealthRegistry(clock: () => now);

    expect(registry.shouldAttempt('Cinemeta@catalog.example'), isTrue);
    registry.recordFailure('Cinemeta@catalog.example');
    expect(registry.shouldAttempt('Cinemeta@catalog.example'), isFalse);
    expect(registry.coolingDownCount, 1);

    now = now.add(const Duration(seconds: 15));
    expect(registry.shouldAttempt('Cinemeta@catalog.example'), isTrue);
    registry.recordFailure('Cinemeta@catalog.example');
    expect(registry.shouldAttempt('Cinemeta@catalog.example'), isFalse);

    now = now.add(const Duration(seconds: 30));
    expect(registry.shouldAttempt('Cinemeta@catalog.example'), isTrue);
    registry.recordSuccess('Cinemeta@catalog.example');
    expect(registry.coolingDownCount, 0);
    expect(registry.snapshots.single.failureCount, 0);
  });

  test('source health never retains a full URL or query credentials', () {
    final registry = CatalogSourceHealthRegistry();
    registry.recordFailure(
      'https://catalog.example/config/path?api_key=do-not-store',
    );
    expect(registry.snapshots.single.sourceId, 'catalog.example');
    expect(registry.snapshots.single.sourceId, isNot(contains('do-not-store')));
  });

  test('bounded tasks preserve order and cap simultaneous work', () async {
    var active = 0;
    var maximumActive = 0;
    final tasks = List<Future<int> Function()>.generate(12, (index) {
      return () async {
        active++;
        if (active > maximumActive) maximumActive = active;
        await Future<void>.delayed(Duration(milliseconds: 3 + (index % 3)));
        active--;
        return index;
      };
    });

    final results = await runCatalogTasksBounded(tasks, maxConcurrent: 3);
    expect(results, List<int>.generate(12, (index) => index));
    expect(maximumActive, lessThanOrEqualTo(3));
    expect(maximumActive, greaterThan(1));
  });

  test('catalogue merger bridges different source IDs by title and year', () {
    final merged = mergeCatalogResults<_Fixture>(
      const [
        _Fixture(
          id: 'tt0113481',
          title: 'Arrival',
          year: '2016',
          sources: ['Cinemeta'],
        ),
        _Fixture(
          id: 'alpha:movie:44',
          title: 'ARRIVAL!',
          year: '2016',
          sources: ['Alpha catalogue'],
        ),
        _Fixture(
          id: 'tt0113481',
          title: 'Arrival',
          year: '2016',
          sources: ['Beta catalogue'],
        ),
        _Fixture(
          id: 'tt9000001',
          title: 'Arrival',
          year: '2023',
          sources: ['Different release'],
        ),
      ],
      identityKeys: (item) => catalogIdentityKeys(
        type: 'movie',
        id: item.id,
        name: item.title,
        year: item.year,
      ),
      merge: (current, incoming) => _Fixture(
        id: current.id,
        title: current.title,
        year: current.year,
        sources: {...current.sources, ...incoming.sources}.toList(),
      ),
    );

    expect(merged, hasLength(2));
    final original = merged.singleWhere((item) => item.year == '2016');
    expect(
      original.sources,
      containsAll(['Cinemeta', 'Alpha catalogue', 'Beta catalogue']),
    );
  });

  test(
    'universal search fans out, deduplicates and attributes sources',
    () async {
      await _withRealHttpClient(() async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final requestedPaths = <String>[];
        final base = 'http://127.0.0.1:' + server.port.toString();

        Map<String, dynamic> manifest(
          String id,
          String name, {
          required bool searchable,
        }) => {
          'id': id,
          'name': name,
          'version': '1.0.0',
          'types': ['movie'],
          'resources': ['catalog'],
          'catalogs': [
            {
              'type': 'movie',
              'id': 'films',
              'name': name,
              'extra': searchable
                  ? [
                      {'name': 'search', 'isRequired': false},
                    ]
                  : <Map<String, Object>>[],
            },
          ],
        };

        server.listen((request) async {
          requestedPaths.add(request.uri.path);
          switch (request.uri.path) {
            case '/catalog/movie/top/search=arrival.json':
              await _sendJson(request.response, {
                'metas': [
                  {
                    'id': 'tt0113481',
                    'type': 'movie',
                    'name': 'Arrival',
                    'year': '2016',
                    'poster': 'https://images.example/arrival.jpg',
                  },
                ],
              });
              return;
            case '/catalog/series/top/search=arrival.json':
              await _sendJson(request.response, {'metas': <Object>[]});
              return;
            case '/alpha/manifest.json':
              await _sendJson(
                request.response,
                manifest('org.alpha', 'Alpha', searchable: true),
              );
              return;
            case '/beta/manifest.json':
              await _sendJson(
                request.response,
                manifest('org.beta', 'Beta', searchable: true),
              );
              return;
            case '/limited/manifest.json':
              await _sendJson(
                request.response,
                manifest('org.limited', 'Limited', searchable: false),
              );
              return;
            case '/alpha/catalog/movie/films/search=arrival.json':
              await _sendJson(request.response, {
                'metas': [
                  {
                    'id': 'alpha:movie:44',
                    'type': 'movie',
                    'name': 'ARRIVAL!',
                    'year': '2016',
                    'description': 'A longer synopsis supplied by Alpha.',
                  },
                ],
              });
              return;
            case '/beta/catalog/movie/films/search=arrival.json':
              await _sendJson(request.response, {
                'metas': [
                  {
                    'id': 'tt0113481',
                    'type': 'movie',
                    'name': 'Arrival',
                    'year': '2016',
                    'genres': ['Drama', 'Science Fiction'],
                  },
                  {
                    'id': 'tt9000001',
                    'type': 'movie',
                    'name': 'Arrival: The Documentary',
                    'year': '2023',
                  },
                ],
              });
              return;
            default:
              request.response.statusCode = HttpStatus.notFound;
              await request.response.close();
          }
        });

        final engine = app.CatalogEngine(cinemetaBaseUrl: base);
        final addons = [
          app.ManagedAddon(
            name: 'Alpha',
            manifestUrl: base + '/alpha/manifest.json',
            baseUrl: base + '/alpha',
          ),
          app.ManagedAddon(
            name: 'Beta',
            manifestUrl: base + '/beta/manifest.json',
            baseUrl: base + '/beta',
          ),
          app.ManagedAddon(
            name: 'Limited',
            manifestUrl: base + '/limited/manifest.json',
            baseUrl: base + '/limited',
          ),
        ];

        try {
          final results = await engine.search('arrival', addons: addons);
          expect(results, hasLength(2));
          final arrival = results.singleWhere((item) => item.year == '2016');
          expect(
            arrival.sourceNames,
            containsAll(['Cinemeta', 'Alpha', 'Beta']),
          );
          expect(arrival.poster, 'https://images.example/arrival.jpg');
          expect(arrival.description, contains('longer synopsis'));
          expect(arrival.genres, contains('Science Fiction'));
          expect(
            requestedPaths,
            isNot(contains('/limited/catalog/movie/films/search=arrival.json')),
            reason:
                'An addon without a declared search extra must not be queried.',
          );
          expect(engine.sourceHealth.coolingDownCount, 0);
        } finally {
          engine.close();
          await server.close(force: true);
        }
      });
    },
  );
}
