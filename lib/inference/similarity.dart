import 'dart:math' as math;

final RegExp _tokenPattern = RegExp(r'[a-z0-9]+');

const Set<String> stopwords = {
  'a',
  'about',
  'above',
  'after',
  'again',
  'another',
  'all',
  'also',
  'am',
  'an',
  'and',
  'any',
  'are',
  'as',
  'at',
  'be',
  'because',
  'been',
  'before',
  'being',
  'below',
  'between',
  'both',
  'but',
  'by',
  'can',
  'could',
  'did',
  'do',
  'does',
  'doing',
  'down',
  'during',
  'each',
  'feel',
  'few',
  'for',
  'from',
  'further',
  'had',
  'has',
  'have',
  'having',
  'he',
  'her',
  'here',
  'hers',
  'herself',
  'him',
  'himself',
  'his',
  'how',
  'however',
  'i',
  'if',
  'in',
  'into',
  'is',
  'it',
  'its',
  'itself',
  'just',
  'like',
  'look',
  'maybe',
  'me',
  'more',
  'most',
  'my',
  'myself',
  'no',
  'nor',
  'not',
  'of',
  'off',
  'on',
  'once',
  'only',
  'or',
  'other',
  'our',
  'ours',
  'ourselves',
  'out',
  'over',
  'own',
  'same',
  'she',
  'should',
  'so',
  'some',
  'still',
  'such',
  'than',
  'that',
  'the',
  'their',
  'theirs',
  'them',
  'themselves',
  'then',
  'there',
  'these',
  'they',
  'this',
  'those',
  'through',
  'to',
  'too',
  'under',
  'until',
  'up',
  'very',
  'was',
  'we',
  'were',
  'what',
  'when',
  'where',
  'which',
  'while',
  'who',
  'whom',
  'why',
  'will',
  'with',
  'would',
  'you',
  'your',
  'yours',
  'yourself',
  'yourselves',
};

const Set<String> noStem = {
  'anything',
  'being',
  'bring',
  'building',
  'ceiling',
  'during',
  'evening',
  'everything',
  'feeling',
  'king',
  'meaning',
  'meeting',
  'morning',
  'nothing',
  'opening',
  'ring',
  'sing',
  'something',
  'spring',
  'string',
  'thing',
  'warning',
  'wing',
};

double roundTo(double value, int digits) {
  final factor = math.pow(10, digits);
  return (value * factor).round() / factor;
}

/// Cosine similarity between two dense vectors, clamped to [-1, 1].
double cosineSimilarity(List<double> first, List<double> second) {
  if (first.isEmpty || second.isEmpty) return 0.0;
  final length = first.length < second.length ? first.length : second.length;
  var dot = 0.0;
  var firstSq = 0.0;
  var secondSq = 0.0;
  for (var i = 0; i < length; i++) {
    dot += first[i] * second[i];
    firstSq += first[i] * first[i];
    secondSq += second[i] * second[i];
  }
  if (firstSq <= 0.0 || secondSq <= 0.0) return 0.0;
  final value = dot / math.sqrt(firstSq * secondSq);
  return roundTo(math.max(-1.0, math.min(1.0, value)), 6);
}

String _stem(String token) {
  if (noStem.contains(token)) return token;
  if (token.length > 4 && token.endsWith('ies')) {
    return '${token.substring(0, token.length - 3)}y';
  }
  if (token.length > 5 && token.endsWith('ing')) {
    final base = token.substring(0, token.length - 3);
    if (base.length >= 3) return base;
  }
  if (token.length > 4 && token.endsWith('ed')) {
    final base = token.substring(0, token.length - 2);
    if (base.length >= 3) return base;
  }
  if (token.length > 3 && token.endsWith('s') && !token.endsWith('ss')) {
    return token.substring(0, token.length - 1);
  }
  return token;
}

List<String> tokenize(String text) {
  final tokens = <String>[];
  for (final raw in _tokenPattern.allMatches(text.toLowerCase())) {
    final token = raw.group(0)!;
    if (token.length < 2 || stopwords.contains(token)) continue;
    final stemmed = _stem(token);
    if (stemmed.length >= 2 && !stopwords.contains(stemmed)) {
      tokens.add(stemmed);
    }
  }
  return tokens;
}

/// Small deterministic TF-IDF cosine index over a set of documents.
class SimilarityIndex {
  SimilarityIndex(Map<String, String> documents)
    : documents = Map.of(documents) {
    for (final entry in this.documents.entries) {
      tokens[entry.key] = tokenize(entry.value);
    }
    final docCount = this.documents.length;
    final documentFrequency = <String, int>{};
    for (final docTokens in tokens.values) {
      for (final token in docTokens.toSet()) {
        documentFrequency[token] = (documentFrequency[token] ?? 0) + 1;
      }
    }
    for (final entry in documentFrequency.entries) {
      idf[entry.key] = math.log((1 + docCount) / (1 + entry.value)) + 1.0;
    }
    for (final entry in tokens.entries) {
      final counts = <String, int>{};
      for (final token in entry.value) {
        counts[token] = (counts[token] ?? 0) + 1;
      }
      final vector = <String, double>{};
      for (final countEntry in counts.entries) {
        vector[countEntry.key] =
            (1.0 + math.log(countEntry.value)) * (idf[countEntry.key] ?? 1.0);
      }
      vectors[entry.key] = vector;
      norms[entry.key] = math.sqrt(
        vector.values.fold<double>(0, (sum, weight) => sum + weight * weight),
      );
    }
  }

  final Map<String, String> documents;
  final Map<String, List<String>> tokens = {};
  final Map<String, double> idf = {};
  final Map<String, Map<String, double>> vectors = {};
  final Map<String, double> norms = {};

  double cosine(String firstId, String secondId) {
    if (firstId == secondId) {
      return (tokens[firstId]?.isNotEmpty ?? false) ? 1.0 : 0.0;
    }
    var first = vectors[firstId] ?? const <String, double>{};
    var second = vectors[secondId] ?? const <String, double>{};
    if (first.isEmpty || second.isEmpty) return 0.0;
    if (first.length > second.length) {
      final swap = first;
      first = second;
      second = swap;
    }
    var dot = 0.0;
    for (final entry in first.entries) {
      dot += entry.value * (second[entry.key] ?? 0.0);
    }
    if (dot == 0.0) return 0.0;
    final denominator = (norms[firstId] ?? 0.0) * (norms[secondId] ?? 0.0);
    if (denominator == 0.0) return 0.0;
    return roundTo(math.min(1.0, dot / denominator), 4);
  }

  List<String> sharedTerms(String firstId, String secondId, {int limit = 5}) {
    final firstTokens = (tokens[firstId] ?? const <String>[]).toSet();
    final secondTokens = (tokens[secondId] ?? const <String>[]).toSet();
    final shared = firstTokens.intersection(secondTokens);
    if (shared.isEmpty) return [];
    final ranked = shared.toList()
      ..sort((a, b) {
        final idfCompare = (idf[b] ?? 0.0).compareTo(idf[a] ?? 0.0);
        if (idfCompare != 0) return idfCompare;
        return a.compareTo(b);
      });
    return ranked.take(limit).toList();
  }
}
