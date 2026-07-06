import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

/// Fetches AI narration once and caches MP3 bytes for replay.
class MemorizationAudioService {
  MemorizationAudioService({http.Client? client, String? apiBaseUrl})
      : _client = client ?? http.Client(),
        _apiBaseUrl = apiBaseUrl ?? _defaultApiBase();

  final http.Client _client;
  final String _apiBaseUrl;
  final _webCache = <String, Uint8List>{};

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
    final digest = sha256.convert(utf8.encode('$voiceId::$cacheKey'));
    final cacheId = digest.toString();

    if (kIsWeb) {
      final cached = _webCache[cacheId];
      if (cached != null) return cached;
    } else {
      final file = await _cacheFile(cacheId);
      if (await file.exists()) {
        return file.readAsBytes();
      }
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

    if (kIsWeb) {
      _webCache[cacheId] = bytes;
    } else {
      final file = await _cacheFile(cacheId);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    }
    return bytes;
  }

  Future<void> clearCache() async {
    _webCache.clear();
    if (kIsWeb) return;
    final dir = await _cacheDirectory();
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File) {
        await entity.delete();
      }
    }
  }

  Future<File> _cacheFile(String cacheId) async {
    final dir = await _cacheDirectory();
    return File('${dir.path}/$cacheId.mp3');
  }

  Future<Directory> _cacheDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/memorization_audio');
  }
}
