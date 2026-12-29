import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

const int maxThoughtLength = 4000;

const Uuid _uuid = Uuid();

String newUuid() => _uuid.v4();

String normalizeContent(String value) => value.trim();

String collapseWhitespace(String value) =>
    value.replaceAll(RegExp(r'\s+'), ' ');

/// SHA-1 over normalized, whitespace-collapsed, case-folded content.
///
/// This is an identity helper for sync/merge, not a security hash.
String contentHash(String value) {
  final normalized = collapseWhitespace(normalizeContent(value)).toLowerCase();
  return sha1.convert(utf8.encode(normalized)).toString();
}

/// Validates raw capture content, returning the normalized result.
///
/// Throws [ArgumentError] with a calm, user-safe message when invalid.
String validateThoughtContent(String value) {
  final normalized = normalizeContent(value);
  if (normalized.isEmpty) {
    throw ArgumentError('Write something first — even a fragment is enough.');
  }
  if (normalized.length > maxThoughtLength) {
    throw ArgumentError(
      'That thought is longer than $maxThoughtLength characters. '
      'Try splitting it into two.',
    );
  }
  return normalized;
}

void validateTemperature(int? value) {
  if (value != null && (value < 1 || value > 5)) {
    throw ArgumentError('Temperature must be between 1 and 5, or unset.');
  }
}
