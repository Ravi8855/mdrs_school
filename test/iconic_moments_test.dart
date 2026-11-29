import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('Cloud Iconic Moments format and deduplication test', () async {
    const cloudApiUrl = 'https://api.restful-api.dev/objects/ff808181a09d98f701a222a11c8e7451';
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Cache-Control': 'no-cache, no-store, must-revalidate',
      'Pragma': 'no-cache',
      'User-Agent': 'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    };

    final res = await http.get(Uri.parse('$cloudApiUrl?t=${DateTime.now().millisecondsSinceEpoch}'), headers: headers);
    expect(res.statusCode, 200);

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final momentsJson = (data['data'] as Map<String, dynamic>)['momentsJson'] as String;
    final moments = jsonDecode(momentsJson) as List;

    print('Fetched ${moments.length} moments from cloud:');
    for (var m in moments) {
      print('- ${m['studentName']} (${m['batch']}): "${m['title']}" - ${m['story']}');
    }

    final hasSunil = moments.any((m) => m['studentName'] == 'Sunil');
    final hasRavi = moments.any((m) => m['studentName'] == 'Ravi');
    final raviCount = moments.where((m) => m['studentName'] == 'Ravi').length;

    expect(hasSunil, isTrue);
    expect(hasRavi, isTrue);
    expect(raviCount, 1);
  });
}
