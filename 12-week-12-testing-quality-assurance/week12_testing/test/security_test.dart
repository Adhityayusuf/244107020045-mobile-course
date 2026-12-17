import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:week12_testing/core/failures.dart';
import 'package:week12_testing/core/security/api_key_store.dart';
import 'package:week12_testing/data/api_client.dart';
import 'package:week12_testing/data/preview_fakes.dart';
import 'package:week12_testing/data/providers.dart';
import 'package:week12_testing/features/ai/data/repositories/ai_repository_impl.dart';
import 'package:week12_testing/pages/settings_page.dart';

const _dummyKey = 'AIzaDummyWeek15TestKey';

/// Adapter palsu: merekam RequestOptions dan mengembalikan respons buatan.
class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.body, this.throwDio});

  final String? body;
  final DioException Function(RequestOptions options)? throwDio;

  int callCount = 0;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    lastOptions = options;
    if (throwDio != null) throw throwDio!(options);
    return ResponseBody.fromString(
      body ?? jsonEncode(_validGeminiResponse),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _validGeminiResponse = {
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': 'Halo dari AI uji.'},
        ],
      },
    },
  ],
};

AiRepositoryImpl _repoWith(_RecordingAdapter adapter, {ApiKeyStore? store}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://contoh.invalid'))
    ..httpClientAdapter = adapter;
  return AiRepositoryImpl(
    dio: dio,
    apiKeyStore: store ?? InMemoryApiKeyStore(_dummyKey),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('SEC-002: API key dikirim lewat header, bukan query string', () {
    test('request memakai header x-goog-api-key dan URL tanpa ?key=', () async {
      final adapter = _RecordingAdapter();
      final repo = _repoWith(adapter);

      final result = await repo.ask('Apa itu Flutter?');

      expect(result.failure, isNull);
      expect(result.text, 'Halo dari AI uji.');
      expect(adapter.callCount, 1);
      final options = adapter.lastOptions!;
      expect(options.headers['x-goog-api-key'], _dummyKey);
      expect(options.uri.queryParameters.containsKey('key'), isFalse);
      expect(options.uri.query, isEmpty);
      expect(options.uri.toString(), isNot(contains(_dummyKey)));
      expect(options.uri.path, endsWith(':generateContent'));
      // Body pertanyaan tetap terkirim ke endpoint yang benar.
      expect(options.data as String, contains('Apa itu Flutter?'));
    });
  });

  group('SEC-003: pesan error tidak membocorkan detail mentah', () {
    test('DioException connectionError tidak memuat alasan internal', () async {
      final adapter = _RecordingAdapter(
        throwDio: (options) => DioException.connectionError(
          requestOptions: options,
          reason: 'rahasia-internal-socket-123',
        ),
      );
      final repo = _repoWith(adapter);

      final result = await repo.ask('Halo');

      expect(result.failure, isA<NetworkFailure>());
      expect(result.failure!.message, contains('periksa koneksi internet'));
      expect(result.failure!.message, isNot(contains('rahasia-internal')));
      expect(result.failure!.message, isNot(contains(_dummyKey)));
    });

    test(
      'respons AI tidak valid tidak menampilkan pesan exception mentah',
      () async {
        final adapter = _RecordingAdapter(
          body: jsonEncode({'candidates': 'bukan-list'}),
        );
        final repo = _repoWith(adapter);

        final result = await repo.ask('Halo');

        expect(result.failure, isA<NetworkFailure>());
        expect(
          result.failure!.message,
          'Terjadi kesalahan pada layanan AI. Coba lagi nanti.',
        );
        expect(result.failure!.message, isNot(contains('bukan-list')));
        expect(result.failure!.message, isNot(contains('type')));
        expect(result.failure!.message, isNot(contains(_dummyKey)));
      },
    );

    test(
      'gagal membaca secure storage menjadi LocalFailure tanpa detail',
      () async {
        final adapter = _RecordingAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://contoh.invalid'))
          ..httpClientAdapter = adapter;
        final repo = AiRepositoryImpl(
          dio: dio,
          apiKeyStore: _ThrowingStore(StateError('detail-storage-rahasia')),
        );

        final result = await repo.ask('Halo');

        expect(result.failure, isA<LocalFailure>());
        expect(result.failure!.message, contains('secure storage'));
        expect(result.failure!.message, isNot(contains('detail-storage')));
        expect(adapter.callCount, 0);
      },
    );

    test('API key kosong gagal lokal tanpa memanggil jaringan', () async {
      final adapter = _RecordingAdapter();
      final repo = _repoWith(adapter, store: InMemoryApiKeyStore());

      final result = await repo.ask('Halo');

      expect(result.failure, isA<NetworkFailure>());
      expect(result.failure!.message, contains('API key AI belum diatur'));
      expect(adapter.callCount, 0);
    });
  });

  group('SEC-004: ApiKeyStore terpusat di secure storage', () {
    test('save memangkas spasi, read/hasKey/clear bekerja konsisten', () async {
      final store = SecureApiKeyStore();

      expect(await store.hasKey(), isFalse);
      expect(await store.read(), isNull);

      await store.save('  $_dummyKey  ');
      expect(await store.read(), _dummyKey);
      expect(await store.hasKey(), isTrue);

      await store.save('   ');
      expect(await store.hasKey(), isFalse);
      expect(await store.read(), isNull);

      await store.save(_dummyKey);
      await store.clear();
      expect(await store.read(), isNull);
      expect(await store.hasKey(), isFalse);
    });

    test('nilai tersimpan di entri secure storage ai_api_key', () async {
      final store = SecureApiKeyStore();
      await store.save(_dummyKey);

      final raw = await const FlutterSecureStorage().read(
        key: SecureApiKeyStore.storageKey,
      );
      expect(raw, _dummyKey);
    });
  });

  group('SEC-005: logging jaringan hanya saat debug dan tanpa rahasia', () {
    test('createDio(enableLogging: false) tidak memasang LogInterceptor', () {
      final dio = createDio(enableLogging: false);
      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
    });

    test('LogInterceptor tidak mencetak header, body, maupun error', () {
      final dio = createDio(enableLogging: true);
      final logs = dio.interceptors.whereType<LogInterceptor>().toList();
      expect(logs, hasLength(1));
      final log = logs.single;
      expect(log.request, isTrue);
      expect(log.requestHeader, isFalse);
      expect(log.requestBody, isFalse);
      expect(log.responseHeader, isFalse);
      expect(log.responseBody, isFalse);
      expect(log.error, isFalse);
    });
  });

  group('SEC-001: halaman Pengaturan tidak menampilkan ulang API key', () {
    Widget app() {
      return ProviderScope(
        overrides: [
          prefsRepositoryProvider.overrideWithValue(
            FakePrefsRepository(lastOpened: '2026-12-17T08:00:00.000'),
          ),
        ],
        child: const MaterialApp(home: SettingsPage()),
      );
    }

    testWidgets('input tersamar dan key tersimpan tidak di-prefill', (
      tester,
    ) async {
      // Layar tinggi agar seluruh item ListView (termasuk bagian API key)
      // ikut dibangun dalam test.
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      FlutterSecureStorage.setMockInitialValues({
        SecureApiKeyStore.storageKey: _dummyKey,
      });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(
        find.text('API key tersimpan (disamarkan) di secure storage.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const Key('api-key-field')),
      );
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      expect(field.controller!.text, isEmpty);
      expect(find.textContaining('AIzaDummy'), findsNothing);
      // Tombol hapus tersedia saat key sudah tersimpan.
      expect(find.byKey(const Key('clear-api-key')), findsOneWidget);
    });

    testWidgets('simpan dan hapus key lewat store memperbarui status', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada API key tersimpan di secure storage.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('clear-api-key')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('api-key-field')),
        '  $_dummyKey  ',
      );
      await tester.ensureVisible(find.byKey(const Key('save-api-key')));
      await tester.tap(find.byKey(const Key('save-api-key')));
      await tester.pumpAndSettle();

      expect(await SecureApiKeyStore().read(), _dummyKey);
      expect(
        find.text('API key tersimpan (disamarkan) di secure storage.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const Key('api-key-field')),
      );
      expect(field.controller!.text, isEmpty);
      expect(find.textContaining('AIzaDummy'), findsNothing);
      expect(find.text('API key disimpan ke secure storage.'), findsOneWidget);

      // Biarkan snackbar simpan hilang sebelum aksi berikutnya.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('clear-api-key')));
      await tester.tap(find.byKey(const Key('clear-api-key')));
      await tester.pumpAndSettle();

      expect(await SecureApiKeyStore().hasKey(), isFalse);
      expect(
        find.text('Belum ada API key tersimpan di secure storage.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('clear-api-key')), findsNothing);
      expect(find.text('API key dihapus dari secure storage.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}

class _ThrowingStore implements ApiKeyStore {
  _ThrowingStore(this.error);

  final Object error;

  @override
  Future<String?> read() async => throw error;

  @override
  Future<bool> hasKey() async => throw error;

  @override
  Future<void> save(String value) async => throw error;

  @override
  Future<void> clear() async => throw error;
}
