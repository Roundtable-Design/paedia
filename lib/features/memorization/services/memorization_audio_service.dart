import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Fetches AI narration once and caches MP3 bytes on device for replay.
class MemorizationAudioService {
  MemorizationAudioService({http.Client? client, String? apiBaseUrl})
      : _client = client ?? http.Client(),
        _apiBaseUrl = apiBaseUrl ?? _defaultApiBase();

  final http.Client _client;
  final String _apiBaseUrl;

  static String _defaultApiBase() {
    if (kIsWeb) return Uri.base.origin;
    return const String.fromEnvironment(
      'GRADING_API_BASE',
      defaultValue: 'https://staging.paedia.co',
    );
  }

  Future<Uint8List> getChunkAudio({
    required String text,
    required String voiceId,
    required String cacheKey,
  }) async {
    final file = await _cacheFile(voiceId, cacheKey);
    if (await file.exists()) {
      return file.readAsBytes();
    }

    final uri = Uri.parse('$_apiBaseUrl/api/memorization/generate-speech');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'text': text, 'voice': voiceId}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Speech API error ${response.statusCode}: ${response.body}',
      );
    }

    final bytes = response.bodyBytes;
    if (bytes.isEmpty) {
      throw Exception('Speech API returned empty audio');
    }

    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return bytes;
  }

  Future<void> clearCache() async {
    final dir = await _cacheDirectory();
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File) {
        await entity.delete();
      }
    }
  }

  Future<File> _cacheFile(String voiceId, String cacheKey) async {
    final digest = sha256.convert(utf8.encode('$voiceId::$cacheKey'));
    final dir = await _cacheDirectory();
    return File('${dir.path}/${digest.toString()}.mp3');
  }

  Future<Directory> _cacheDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/memorization_audio');
  }
}
