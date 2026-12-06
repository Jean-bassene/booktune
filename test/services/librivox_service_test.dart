import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:booktune/models/librivox_book.dart';
import 'package:booktune/services/librivox_service.dart';

/// Client HTTP factice : évite mockito, qui ne gère pas les paramètres
/// non-nullables (`Uri`) avec `any`.
class FakeHttpClient extends http.BaseClient {
  int statusCode = 200;
  String body = '{}';
  final List<Uri> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      statusCode,
      request: request,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LibrivoxService librivoxService;
  late FakeHttpClient fakeHttpClient;

  setUp(() {
    fakeHttpClient = FakeHttpClient();
    librivoxService = LibrivoxService(httpClient: fakeHttpClient);
  });

  group('LibrivoxService', () {
    group('getRecentBooks', () {
      test('returns a list of LibrivoxBook on successful API call', () async {
        final apiResponse = {
          "books": [
            {
              "id": 1234,
              "title": "Test Book 1",
              "authors": [
                {"display_name": "Author 1"}
              ],
            }
          ]
        };
        fakeHttpClient.body = json.encode(apiResponse);

        final books = await librivoxService.getRecentBooks();

        expect(books, isA<List<LibrivoxBook>>());
        expect(books.length, 1);
        expect(books.first.id, '1234');
        expect(books.first.author, 'Author 1');
      });
    });

    group('searchBooks', () {
      test('returns a list of LibrivoxBook on successful search', () async {
        final apiResponse = {
          "books": [
            {
              "id": 5678,
              "title": "Searched Book",
              "authors": [
                {"display_name": "Search Author"}
              ],
            }
          ]
        };
        fakeHttpClient.body = json.encode(apiResponse);

        final books = await librivoxService.searchBooks('test');

        expect(books, isA<List<LibrivoxBook>>());
        // Les recherches auteur + titre + générale renvoient le même livre :
        // il doit être dédoublonné par identifiant.
        expect(books.length, 1);
        expect(books.first.id, '5678');
      });
    });

    group('getBookDetails', () {
      const rss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd" version="2.0">
<channel>
  <title><![CDATA[Moby Dick by Herman Melville]]></title>
  <itunes:author><![CDATA[Herman Melville]]></itunes:author>
  <language><![CDATA[English]]></language>
  <description><![CDATA[The great American novel.]]></description>
  <item>
    <title><![CDATA[Chapter 1]]></title>
    <itunes:duration><![CDATA[1753]]></itunes:duration>
    <enclosure url="https://ia800506.us.archive.org/1/items/moby_dick_librivox/mobydick_01_melville_128kb.mp3" />
  </item>
  <item>
    <title><![CDATA[Chapter 2]]></title>
    <itunes:duration><![CDATA[1436]]></itunes:duration>
    <enclosure url="https://ia800506.us.archive.org/1/items/moby_dick_librivox/mobydick_02_melville_128kb.mp3" />
  </item>
  <item>
    <title><![CDATA[Cover]]></title>
    <enclosure url="https://ia800506.us.archive.org/1/items/moby_dick_librivox/cover.jpg" />
  </item>
</channel>
</rss>''';

      test('returns a complete book from the LibriVox RSS feed', () async {
        fakeHttpClient.body = rss;

        final book = await librivoxService.getBookDetails('moby_dick_librivox');

        expect(book, isA<LibrivoxBook>());
        expect(book?.id, 'moby_dick_librivox');
        expect(book?.author, 'Herman Melville');
        expect(book?.language, 'English');
        expect(book?.chapters.length, 2);
        expect(book?.totalDuration, const Duration(seconds: 3189));

        expect(book?.chapters[0].url,
            'https://ia800506.us.archive.org/1/items/moby_dick_librivox/mobydick_01_melville_128kb.mp3');
        expect(book?.chapters[0].duration, const Duration(seconds: 1753));
        expect(book?.chapters[0].title, contains('Chapter 1'));
      });

      test('returns null when the RSS feed fails', () async {
        fakeHttpClient.statusCode = 500;
        fakeHttpClient.body = 'Error';

        final book = await librivoxService.getBookDetails('any_id');

        expect(book, isNull);
      });
    });
  });
}
