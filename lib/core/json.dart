import 'dart:convert';

/// Deterministic JSON encoding for evidence and sync payloads.
///
/// Map keys are sorted recursively so stored evidence and exported bundles are
/// stable across runs and platforms.
String canonicalJsonEncode(Object? value) {
  return jsonEncode(_canonicalize(value));
}

Object? _canonicalize(Object? value) {
  if (value is Map) {
    final entries = value.entries.toList()
      ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
    return {
      for (final entry in entries)
        entry.key.toString(): _canonicalize(entry.value),
    };
  }
  if (value is List) {
    return value.map(_canonicalize).toList();
  }
  return value;
}

Map<String, Object?> decodeEvidence(String value) {
  if (value.trim().isEmpty) return const {};
  try {
    final decoded = jsonDecode(value);
    if (decoded is Map) {
      return decoded.map((key, mapValue) => MapEntry(key.toString(), mapValue));
    }
  } on FormatException {
    // Corrupt evidence should never break the lenses.
  }
  return const {};
}
