import 'dart:convert';
import 'dart:typed_data';

import 'fish_api_error.dart';
import 'fish_puzzle.dart';

const pngSignature = [0x89, 0x50, 0x4E, 0x47];
const minCount = 0;
const maxCount = 20;

FishPuzzle parseFishApiBody(String body) {
  final trimmed = body.trim();
  if (trimmed.isEmpty) {
    throw const FishApiError(
      FishApiErrorCode.invalidJson,
      'Empty response body',
    );
  }

  final Object decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException catch (error) {
    throw FishApiError(FishApiErrorCode.invalidJson, error.message);
  }

  if (decoded is! Map) {
    throw const FishApiError(
      FishApiErrorCode.invalidJson,
      'Response is not a JSON object',
    );
  }
  final map = Map<String, dynamic>.from(decoded);

  final question = map['question'];
  if (question is! String || question.isEmpty) {
    throw const FishApiError(
      FishApiErrorCode.missingFields,
      'Missing question image',
    );
  }

  final fish = _parseCount(map['fish'], 'fish');
  final chest = _parseCount(map['chest'], 'chest');
  final imageBytes = _decodePng(question);
  return FishPuzzle(imageBytes: imageBytes, fish: fish, chest: chest);
}

int _parseCount(Object? value, String field) {
  final int? parsed;
  if (value is int) {
    parsed = value;
  } else if (value is num && value == value.roundToDouble()) {
    parsed = value.toInt();
  } else if (value is String) {
    parsed = int.tryParse(value);
  } else {
    parsed = null;
  }
  if (parsed == null) {
    throw FishApiError(
      FishApiErrorCode.invalidCounts,
      '$field is not an integer',
    );
  }
  if (parsed < minCount || parsed > maxCount) {
    throw FishApiError(
      FishApiErrorCode.invalidCounts,
      '$field is out of range',
    );
  }
  return parsed;
}

Uint8List _decodePng(String base64Image) {
  final Uint8List bytes;
  try {
    bytes = Uint8List.fromList(
      base64.decode(base64Image.replaceAll(RegExp(r'\s'), '')),
    );
  } on FormatException {
    throw const FishApiError(
      FishApiErrorCode.invalidImage,
      'question is not valid base64',
    );
  }
  if (bytes.length < pngSignature.length) {
    throw const FishApiError(
      FishApiErrorCode.invalidImage,
      'question is not a PNG',
    );
  }
  for (var i = 0; i < pngSignature.length; i++) {
    if (bytes[i] != pngSignature[i]) {
      throw const FishApiError(
        FishApiErrorCode.invalidImage,
        'question is not a PNG',
      );
    }
  }
  return bytes;
}
