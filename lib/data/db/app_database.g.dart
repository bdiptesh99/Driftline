// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ThoughtsTable extends Thoughts
    with TableInfo<$ThoughtsTable, ThoughtRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThoughtsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _temperatureMeta = const VerificationMeta(
    'temperature',
  );
  @override
  late final GeneratedColumn<int> temperature = GeneratedColumn<int>(
    'temperature',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ventModeMeta = const VerificationMeta(
    'ventMode',
  );
  @override
  late final GeneratedColumn<String> ventMode = GeneratedColumn<String>(
    'vent_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _emotionMeta = const VerificationMeta(
    'emotion',
  );
  @override
  late final GeneratedColumn<String> emotion = GeneratedColumn<String>(
    'emotion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emotionOriginMeta = const VerificationMeta(
    'emotionOrigin',
  );
  @override
  late final GeneratedColumn<String> emotionOrigin = GeneratedColumn<String>(
    'emotion_origin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emotionConfidenceMeta = const VerificationMeta(
    'emotionConfidence',
  );
  @override
  late final GeneratedColumn<double> emotionConfidence =
      GeneratedColumn<double>(
        'emotion_confidence',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _inferredEmotionMeta = const VerificationMeta(
    'inferredEmotion',
  );
  @override
  late final GeneratedColumn<String> inferredEmotion = GeneratedColumn<String>(
    'inferred_emotion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inferredStateMeta = const VerificationMeta(
    'inferredState',
  );
  @override
  late final GeneratedColumn<String> inferredState = GeneratedColumn<String>(
    'inferred_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userEmotionMeta = const VerificationMeta(
    'userEmotion',
  );
  @override
  late final GeneratedColumn<String> userEmotion = GeneratedColumn<String>(
    'user_emotion',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userStateMeta = const VerificationMeta(
    'userState',
  );
  @override
  late final GeneratedColumn<String> userState = GeneratedColumn<String>(
    'user_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reviewStatusMeta = const VerificationMeta(
    'reviewStatus',
  );
  @override
  late final GeneratedColumn<String> reviewStatus = GeneratedColumn<String>(
    'review_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unreviewed'),
  );
  static const VerificationMeta _parkedUntilMeta = const VerificationMeta(
    'parkedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> parkedUntil = GeneratedColumn<DateTime>(
    'parked_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parkStatusMeta = const VerificationMeta(
    'parkStatus',
  );
  @override
  late final GeneratedColumn<String> parkStatus = GeneratedColumn<String>(
    'park_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    content,
    contentHash,
    createdAt,
    updatedAt,
    isDeleted,
    source,
    temperature,
    ventMode,
    emotion,
    emotionOrigin,
    emotionConfidence,
    inferredEmotion,
    inferredState,
    userEmotion,
    userState,
    reviewedAt,
    reviewStatus,
    parkedUntil,
    parkStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thoughts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThoughtRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('temperature')) {
      context.handle(
        _temperatureMeta,
        temperature.isAcceptableOrUnknown(
          data['temperature']!,
          _temperatureMeta,
        ),
      );
    }
    if (data.containsKey('vent_mode')) {
      context.handle(
        _ventModeMeta,
        ventMode.isAcceptableOrUnknown(data['vent_mode']!, _ventModeMeta),
      );
    }
    if (data.containsKey('emotion')) {
      context.handle(
        _emotionMeta,
        emotion.isAcceptableOrUnknown(data['emotion']!, _emotionMeta),
      );
    }
    if (data.containsKey('emotion_origin')) {
      context.handle(
        _emotionOriginMeta,
        emotionOrigin.isAcceptableOrUnknown(
          data['emotion_origin']!,
          _emotionOriginMeta,
        ),
      );
    }
    if (data.containsKey('emotion_confidence')) {
      context.handle(
        _emotionConfidenceMeta,
        emotionConfidence.isAcceptableOrUnknown(
          data['emotion_confidence']!,
          _emotionConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('inferred_emotion')) {
      context.handle(
        _inferredEmotionMeta,
        inferredEmotion.isAcceptableOrUnknown(
          data['inferred_emotion']!,
          _inferredEmotionMeta,
        ),
      );
    }
    if (data.containsKey('inferred_state')) {
      context.handle(
        _inferredStateMeta,
        inferredState.isAcceptableOrUnknown(
          data['inferred_state']!,
          _inferredStateMeta,
        ),
      );
    }
    if (data.containsKey('user_emotion')) {
      context.handle(
        _userEmotionMeta,
        userEmotion.isAcceptableOrUnknown(
          data['user_emotion']!,
          _userEmotionMeta,
        ),
      );
    }
    if (data.containsKey('user_state')) {
      context.handle(
        _userStateMeta,
        userState.isAcceptableOrUnknown(data['user_state']!, _userStateMeta),
      );
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    }
    if (data.containsKey('review_status')) {
      context.handle(
        _reviewStatusMeta,
        reviewStatus.isAcceptableOrUnknown(
          data['review_status']!,
          _reviewStatusMeta,
        ),
      );
    }
    if (data.containsKey('parked_until')) {
      context.handle(
        _parkedUntilMeta,
        parkedUntil.isAcceptableOrUnknown(
          data['parked_until']!,
          _parkedUntilMeta,
        ),
      );
    }
    if (data.containsKey('park_status')) {
      context.handle(
        _parkStatusMeta,
        parkStatus.isAcceptableOrUnknown(data['park_status']!, _parkStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ThoughtRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThoughtRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      temperature: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}temperature'],
      ),
      ventMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vent_mode'],
      )!,
      emotion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emotion'],
      ),
      emotionOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emotion_origin'],
      ),
      emotionConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}emotion_confidence'],
      ),
      inferredEmotion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inferred_emotion'],
      ),
      inferredState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inferred_state'],
      ),
      userEmotion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_emotion'],
      ),
      userState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_state'],
      ),
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      ),
      reviewStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_status'],
      )!,
      parkedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}parked_until'],
      ),
      parkStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}park_status'],
      )!,
    );
  }

  @override
  $ThoughtsTable createAlias(String alias) {
    return $ThoughtsTable(attachedDatabase, alias);
  }
}

class ThoughtRow extends DataClass implements Insertable<ThoughtRow> {
  final String id;
  final String? content;
  final String? contentHash;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;
  final String source;
  final int? temperature;
  final String ventMode;

  /// Unified raw emotion wire value (see `RawEmotion`).
  final String? emotion;

  /// `inferred` or `user_override`; user overrides are never overwritten.
  final String? emotionOrigin;
  final double? emotionConfidence;

  /// Blind-until-reviewed algorithmic guesses, kept separate from the
  /// authoritative user choices below. Inference may refresh these only.
  final String? inferredEmotion;
  final String? inferredState;

  /// Authoritative user choices, set only by an explicit blind review.
  final String? userEmotion;
  final String? userState;
  final DateTime? reviewedAt;
  final String reviewStatus;

  /// Park lifecycle: `none` | `parked` | `archived_faded` | `promoted`.
  final DateTime? parkedUntil;
  final String parkStatus;
  const ThoughtRow({
    required this.id,
    this.content,
    this.contentHash,
    required this.createdAt,
    required this.updatedAt,
    required this.isDeleted,
    required this.source,
    this.temperature,
    required this.ventMode,
    this.emotion,
    this.emotionOrigin,
    this.emotionConfidence,
    this.inferredEmotion,
    this.inferredState,
    this.userEmotion,
    this.userState,
    this.reviewedAt,
    required this.reviewStatus,
    this.parkedUntil,
    required this.parkStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || content != null) {
      map['content'] = Variable<String>(content);
    }
    if (!nullToAbsent || contentHash != null) {
      map['content_hash'] = Variable<String>(contentHash);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['is_deleted'] = Variable<bool>(isDeleted);
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || temperature != null) {
      map['temperature'] = Variable<int>(temperature);
    }
    map['vent_mode'] = Variable<String>(ventMode);
    if (!nullToAbsent || emotion != null) {
      map['emotion'] = Variable<String>(emotion);
    }
    if (!nullToAbsent || emotionOrigin != null) {
      map['emotion_origin'] = Variable<String>(emotionOrigin);
    }
    if (!nullToAbsent || emotionConfidence != null) {
      map['emotion_confidence'] = Variable<double>(emotionConfidence);
    }
    if (!nullToAbsent || inferredEmotion != null) {
      map['inferred_emotion'] = Variable<String>(inferredEmotion);
    }
    if (!nullToAbsent || inferredState != null) {
      map['inferred_state'] = Variable<String>(inferredState);
    }
    if (!nullToAbsent || userEmotion != null) {
      map['user_emotion'] = Variable<String>(userEmotion);
    }
    if (!nullToAbsent || userState != null) {
      map['user_state'] = Variable<String>(userState);
    }
    if (!nullToAbsent || reviewedAt != null) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    }
    map['review_status'] = Variable<String>(reviewStatus);
    if (!nullToAbsent || parkedUntil != null) {
      map['parked_until'] = Variable<DateTime>(parkedUntil);
    }
    map['park_status'] = Variable<String>(parkStatus);
    return map;
  }

  ThoughtsCompanion toCompanion(bool nullToAbsent) {
    return ThoughtsCompanion(
      id: Value(id),
      content: content == null && nullToAbsent
          ? const Value.absent()
          : Value(content),
      contentHash: contentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(contentHash),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      isDeleted: Value(isDeleted),
      source: Value(source),
      temperature: temperature == null && nullToAbsent
          ? const Value.absent()
          : Value(temperature),
      ventMode: Value(ventMode),
      emotion: emotion == null && nullToAbsent
          ? const Value.absent()
          : Value(emotion),
      emotionOrigin: emotionOrigin == null && nullToAbsent
          ? const Value.absent()
          : Value(emotionOrigin),
      emotionConfidence: emotionConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(emotionConfidence),
      inferredEmotion: inferredEmotion == null && nullToAbsent
          ? const Value.absent()
          : Value(inferredEmotion),
      inferredState: inferredState == null && nullToAbsent
          ? const Value.absent()
          : Value(inferredState),
      userEmotion: userEmotion == null && nullToAbsent
          ? const Value.absent()
          : Value(userEmotion),
      userState: userState == null && nullToAbsent
          ? const Value.absent()
          : Value(userState),
      reviewedAt: reviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewedAt),
      reviewStatus: Value(reviewStatus),
      parkedUntil: parkedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(parkedUntil),
      parkStatus: Value(parkStatus),
    );
  }

  factory ThoughtRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThoughtRow(
      id: serializer.fromJson<String>(json['id']),
      content: serializer.fromJson<String?>(json['content']),
      contentHash: serializer.fromJson<String?>(json['contentHash']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      source: serializer.fromJson<String>(json['source']),
      temperature: serializer.fromJson<int?>(json['temperature']),
      ventMode: serializer.fromJson<String>(json['ventMode']),
      emotion: serializer.fromJson<String?>(json['emotion']),
      emotionOrigin: serializer.fromJson<String?>(json['emotionOrigin']),
      emotionConfidence: serializer.fromJson<double?>(
        json['emotionConfidence'],
      ),
      inferredEmotion: serializer.fromJson<String?>(json['inferredEmotion']),
      inferredState: serializer.fromJson<String?>(json['inferredState']),
      userEmotion: serializer.fromJson<String?>(json['userEmotion']),
      userState: serializer.fromJson<String?>(json['userState']),
      reviewedAt: serializer.fromJson<DateTime?>(json['reviewedAt']),
      reviewStatus: serializer.fromJson<String>(json['reviewStatus']),
      parkedUntil: serializer.fromJson<DateTime?>(json['parkedUntil']),
      parkStatus: serializer.fromJson<String>(json['parkStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'content': serializer.toJson<String?>(content),
      'contentHash': serializer.toJson<String?>(contentHash),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'source': serializer.toJson<String>(source),
      'temperature': serializer.toJson<int?>(temperature),
      'ventMode': serializer.toJson<String>(ventMode),
      'emotion': serializer.toJson<String?>(emotion),
      'emotionOrigin': serializer.toJson<String?>(emotionOrigin),
      'emotionConfidence': serializer.toJson<double?>(emotionConfidence),
      'inferredEmotion': serializer.toJson<String?>(inferredEmotion),
      'inferredState': serializer.toJson<String?>(inferredState),
      'userEmotion': serializer.toJson<String?>(userEmotion),
      'userState': serializer.toJson<String?>(userState),
      'reviewedAt': serializer.toJson<DateTime?>(reviewedAt),
      'reviewStatus': serializer.toJson<String>(reviewStatus),
      'parkedUntil': serializer.toJson<DateTime?>(parkedUntil),
      'parkStatus': serializer.toJson<String>(parkStatus),
    };
  }

  ThoughtRow copyWith({
    String? id,
    Value<String?> content = const Value.absent(),
    Value<String?> contentHash = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
    String? source,
    Value<int?> temperature = const Value.absent(),
    String? ventMode,
    Value<String?> emotion = const Value.absent(),
    Value<String?> emotionOrigin = const Value.absent(),
    Value<double?> emotionConfidence = const Value.absent(),
    Value<String?> inferredEmotion = const Value.absent(),
    Value<String?> inferredState = const Value.absent(),
    Value<String?> userEmotion = const Value.absent(),
    Value<String?> userState = const Value.absent(),
    Value<DateTime?> reviewedAt = const Value.absent(),
    String? reviewStatus,
    Value<DateTime?> parkedUntil = const Value.absent(),
    String? parkStatus,
  }) => ThoughtRow(
    id: id ?? this.id,
    content: content.present ? content.value : this.content,
    contentHash: contentHash.present ? contentHash.value : this.contentHash,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isDeleted: isDeleted ?? this.isDeleted,
    source: source ?? this.source,
    temperature: temperature.present ? temperature.value : this.temperature,
    ventMode: ventMode ?? this.ventMode,
    emotion: emotion.present ? emotion.value : this.emotion,
    emotionOrigin: emotionOrigin.present
        ? emotionOrigin.value
        : this.emotionOrigin,
    emotionConfidence: emotionConfidence.present
        ? emotionConfidence.value
        : this.emotionConfidence,
    inferredEmotion: inferredEmotion.present
        ? inferredEmotion.value
        : this.inferredEmotion,
    inferredState: inferredState.present
        ? inferredState.value
        : this.inferredState,
    userEmotion: userEmotion.present ? userEmotion.value : this.userEmotion,
    userState: userState.present ? userState.value : this.userState,
    reviewedAt: reviewedAt.present ? reviewedAt.value : this.reviewedAt,
    reviewStatus: reviewStatus ?? this.reviewStatus,
    parkedUntil: parkedUntil.present ? parkedUntil.value : this.parkedUntil,
    parkStatus: parkStatus ?? this.parkStatus,
  );
  ThoughtRow copyWithCompanion(ThoughtsCompanion data) {
    return ThoughtRow(
      id: data.id.present ? data.id.value : this.id,
      content: data.content.present ? data.content.value : this.content,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
      source: data.source.present ? data.source.value : this.source,
      temperature: data.temperature.present
          ? data.temperature.value
          : this.temperature,
      ventMode: data.ventMode.present ? data.ventMode.value : this.ventMode,
      emotion: data.emotion.present ? data.emotion.value : this.emotion,
      emotionOrigin: data.emotionOrigin.present
          ? data.emotionOrigin.value
          : this.emotionOrigin,
      emotionConfidence: data.emotionConfidence.present
          ? data.emotionConfidence.value
          : this.emotionConfidence,
      inferredEmotion: data.inferredEmotion.present
          ? data.inferredEmotion.value
          : this.inferredEmotion,
      inferredState: data.inferredState.present
          ? data.inferredState.value
          : this.inferredState,
      userEmotion: data.userEmotion.present
          ? data.userEmotion.value
          : this.userEmotion,
      userState: data.userState.present ? data.userState.value : this.userState,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
      reviewStatus: data.reviewStatus.present
          ? data.reviewStatus.value
          : this.reviewStatus,
      parkedUntil: data.parkedUntil.present
          ? data.parkedUntil.value
          : this.parkedUntil,
      parkStatus: data.parkStatus.present
          ? data.parkStatus.value
          : this.parkStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtRow(')
          ..write('id: $id, ')
          ..write('content: $content, ')
          ..write('contentHash: $contentHash, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('source: $source, ')
          ..write('temperature: $temperature, ')
          ..write('ventMode: $ventMode, ')
          ..write('emotion: $emotion, ')
          ..write('emotionOrigin: $emotionOrigin, ')
          ..write('emotionConfidence: $emotionConfidence, ')
          ..write('inferredEmotion: $inferredEmotion, ')
          ..write('inferredState: $inferredState, ')
          ..write('userEmotion: $userEmotion, ')
          ..write('userState: $userState, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('parkedUntil: $parkedUntil, ')
          ..write('parkStatus: $parkStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    content,
    contentHash,
    createdAt,
    updatedAt,
    isDeleted,
    source,
    temperature,
    ventMode,
    emotion,
    emotionOrigin,
    emotionConfidence,
    inferredEmotion,
    inferredState,
    userEmotion,
    userState,
    reviewedAt,
    reviewStatus,
    parkedUntil,
    parkStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThoughtRow &&
          other.id == this.id &&
          other.content == this.content &&
          other.contentHash == this.contentHash &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.isDeleted == this.isDeleted &&
          other.source == this.source &&
          other.temperature == this.temperature &&
          other.ventMode == this.ventMode &&
          other.emotion == this.emotion &&
          other.emotionOrigin == this.emotionOrigin &&
          other.emotionConfidence == this.emotionConfidence &&
          other.inferredEmotion == this.inferredEmotion &&
          other.inferredState == this.inferredState &&
          other.userEmotion == this.userEmotion &&
          other.userState == this.userState &&
          other.reviewedAt == this.reviewedAt &&
          other.reviewStatus == this.reviewStatus &&
          other.parkedUntil == this.parkedUntil &&
          other.parkStatus == this.parkStatus);
}

class ThoughtsCompanion extends UpdateCompanion<ThoughtRow> {
  final Value<String> id;
  final Value<String?> content;
  final Value<String?> contentHash;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<bool> isDeleted;
  final Value<String> source;
  final Value<int?> temperature;
  final Value<String> ventMode;
  final Value<String?> emotion;
  final Value<String?> emotionOrigin;
  final Value<double?> emotionConfidence;
  final Value<String?> inferredEmotion;
  final Value<String?> inferredState;
  final Value<String?> userEmotion;
  final Value<String?> userState;
  final Value<DateTime?> reviewedAt;
  final Value<String> reviewStatus;
  final Value<DateTime?> parkedUntil;
  final Value<String> parkStatus;
  final Value<int> rowid;
  const ThoughtsCompanion({
    this.id = const Value.absent(),
    this.content = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.source = const Value.absent(),
    this.temperature = const Value.absent(),
    this.ventMode = const Value.absent(),
    this.emotion = const Value.absent(),
    this.emotionOrigin = const Value.absent(),
    this.emotionConfidence = const Value.absent(),
    this.inferredEmotion = const Value.absent(),
    this.inferredState = const Value.absent(),
    this.userEmotion = const Value.absent(),
    this.userState = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.reviewStatus = const Value.absent(),
    this.parkedUntil = const Value.absent(),
    this.parkStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThoughtsCompanion.insert({
    required String id,
    this.content = const Value.absent(),
    this.contentHash = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.isDeleted = const Value.absent(),
    required String source,
    this.temperature = const Value.absent(),
    this.ventMode = const Value.absent(),
    this.emotion = const Value.absent(),
    this.emotionOrigin = const Value.absent(),
    this.emotionConfidence = const Value.absent(),
    this.inferredEmotion = const Value.absent(),
    this.inferredState = const Value.absent(),
    this.userEmotion = const Value.absent(),
    this.userState = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.reviewStatus = const Value.absent(),
    this.parkedUntil = const Value.absent(),
    this.parkStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       source = Value(source);
  static Insertable<ThoughtRow> custom({
    Expression<String>? id,
    Expression<String>? content,
    Expression<String>? contentHash,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isDeleted,
    Expression<String>? source,
    Expression<int>? temperature,
    Expression<String>? ventMode,
    Expression<String>? emotion,
    Expression<String>? emotionOrigin,
    Expression<double>? emotionConfidence,
    Expression<String>? inferredEmotion,
    Expression<String>? inferredState,
    Expression<String>? userEmotion,
    Expression<String>? userState,
    Expression<DateTime>? reviewedAt,
    Expression<String>? reviewStatus,
    Expression<DateTime>? parkedUntil,
    Expression<String>? parkStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (content != null) 'content': content,
      if (contentHash != null) 'content_hash': contentHash,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (source != null) 'source': source,
      if (temperature != null) 'temperature': temperature,
      if (ventMode != null) 'vent_mode': ventMode,
      if (emotion != null) 'emotion': emotion,
      if (emotionOrigin != null) 'emotion_origin': emotionOrigin,
      if (emotionConfidence != null) 'emotion_confidence': emotionConfidence,
      if (inferredEmotion != null) 'inferred_emotion': inferredEmotion,
      if (inferredState != null) 'inferred_state': inferredState,
      if (userEmotion != null) 'user_emotion': userEmotion,
      if (userState != null) 'user_state': userState,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (reviewStatus != null) 'review_status': reviewStatus,
      if (parkedUntil != null) 'parked_until': parkedUntil,
      if (parkStatus != null) 'park_status': parkStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThoughtsCompanion copyWith({
    Value<String>? id,
    Value<String?>? content,
    Value<String?>? contentHash,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<bool>? isDeleted,
    Value<String>? source,
    Value<int?>? temperature,
    Value<String>? ventMode,
    Value<String?>? emotion,
    Value<String?>? emotionOrigin,
    Value<double?>? emotionConfidence,
    Value<String?>? inferredEmotion,
    Value<String?>? inferredState,
    Value<String?>? userEmotion,
    Value<String?>? userState,
    Value<DateTime?>? reviewedAt,
    Value<String>? reviewStatus,
    Value<DateTime?>? parkedUntil,
    Value<String>? parkStatus,
    Value<int>? rowid,
  }) {
    return ThoughtsCompanion(
      id: id ?? this.id,
      content: content ?? this.content,
      contentHash: contentHash ?? this.contentHash,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      source: source ?? this.source,
      temperature: temperature ?? this.temperature,
      ventMode: ventMode ?? this.ventMode,
      emotion: emotion ?? this.emotion,
      emotionOrigin: emotionOrigin ?? this.emotionOrigin,
      emotionConfidence: emotionConfidence ?? this.emotionConfidence,
      inferredEmotion: inferredEmotion ?? this.inferredEmotion,
      inferredState: inferredState ?? this.inferredState,
      userEmotion: userEmotion ?? this.userEmotion,
      userState: userState ?? this.userState,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      parkedUntil: parkedUntil ?? this.parkedUntil,
      parkStatus: parkStatus ?? this.parkStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (temperature.present) {
      map['temperature'] = Variable<int>(temperature.value);
    }
    if (ventMode.present) {
      map['vent_mode'] = Variable<String>(ventMode.value);
    }
    if (emotion.present) {
      map['emotion'] = Variable<String>(emotion.value);
    }
    if (emotionOrigin.present) {
      map['emotion_origin'] = Variable<String>(emotionOrigin.value);
    }
    if (emotionConfidence.present) {
      map['emotion_confidence'] = Variable<double>(emotionConfidence.value);
    }
    if (inferredEmotion.present) {
      map['inferred_emotion'] = Variable<String>(inferredEmotion.value);
    }
    if (inferredState.present) {
      map['inferred_state'] = Variable<String>(inferredState.value);
    }
    if (userEmotion.present) {
      map['user_emotion'] = Variable<String>(userEmotion.value);
    }
    if (userState.present) {
      map['user_state'] = Variable<String>(userState.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (reviewStatus.present) {
      map['review_status'] = Variable<String>(reviewStatus.value);
    }
    if (parkedUntil.present) {
      map['parked_until'] = Variable<DateTime>(parkedUntil.value);
    }
    if (parkStatus.present) {
      map['park_status'] = Variable<String>(parkStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtsCompanion(')
          ..write('id: $id, ')
          ..write('content: $content, ')
          ..write('contentHash: $contentHash, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('source: $source, ')
          ..write('temperature: $temperature, ')
          ..write('ventMode: $ventMode, ')
          ..write('emotion: $emotion, ')
          ..write('emotionOrigin: $emotionOrigin, ')
          ..write('emotionConfidence: $emotionConfidence, ')
          ..write('inferredEmotion: $inferredEmotion, ')
          ..write('inferredState: $inferredState, ')
          ..write('userEmotion: $userEmotion, ')
          ..write('userState: $userState, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('reviewStatus: $reviewStatus, ')
          ..write('parkedUntil: $parkedUntil, ')
          ..write('parkStatus: $parkStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VentPulsesTable extends VentPulses
    with TableInfo<$VentPulsesTable, VentPulseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VentPulsesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _thoughtIdMeta = const VerificationMeta(
    'thoughtId',
  );
  @override
  late final GeneratedColumn<String> thoughtId = GeneratedColumn<String>(
    'thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _pulseAtMeta = const VerificationMeta(
    'pulseAt',
  );
  @override
  late final GeneratedColumn<DateTime> pulseAt = GeneratedColumn<DateTime>(
    'pulse_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emotionMeta = const VerificationMeta(
    'emotion',
  );
  @override
  late final GeneratedColumn<String> emotion = GeneratedColumn<String>(
    'emotion',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intensityBoostMeta = const VerificationMeta(
    'intensityBoost',
  );
  @override
  late final GeneratedColumn<double> intensityBoost = GeneratedColumn<double>(
    'intensity_boost',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    thoughtId,
    pulseAt,
    emotion,
    intensityBoost,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vent_pulses';
  @override
  VerificationContext validateIntegrity(
    Insertable<VentPulseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('thought_id')) {
      context.handle(
        _thoughtIdMeta,
        thoughtId.isAcceptableOrUnknown(data['thought_id']!, _thoughtIdMeta),
      );
    } else if (isInserting) {
      context.missing(_thoughtIdMeta);
    }
    if (data.containsKey('pulse_at')) {
      context.handle(
        _pulseAtMeta,
        pulseAt.isAcceptableOrUnknown(data['pulse_at']!, _pulseAtMeta),
      );
    } else if (isInserting) {
      context.missing(_pulseAtMeta);
    }
    if (data.containsKey('emotion')) {
      context.handle(
        _emotionMeta,
        emotion.isAcceptableOrUnknown(data['emotion']!, _emotionMeta),
      );
    } else if (isInserting) {
      context.missing(_emotionMeta);
    }
    if (data.containsKey('intensity_boost')) {
      context.handle(
        _intensityBoostMeta,
        intensityBoost.isAcceptableOrUnknown(
          data['intensity_boost']!,
          _intensityBoostMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_intensityBoostMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {thoughtId};
  @override
  VentPulseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VentPulseRow(
      thoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thought_id'],
      )!,
      pulseAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}pulse_at'],
      )!,
      emotion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emotion'],
      )!,
      intensityBoost: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}intensity_boost'],
      )!,
    );
  }

  @override
  $VentPulsesTable createAlias(String alias) {
    return $VentPulsesTable(attachedDatabase, alias);
  }
}

class VentPulseRow extends DataClass implements Insertable<VentPulseRow> {
  final String thoughtId;
  final DateTime pulseAt;
  final String emotion;
  final double intensityBoost;
  const VentPulseRow({
    required this.thoughtId,
    required this.pulseAt,
    required this.emotion,
    required this.intensityBoost,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['thought_id'] = Variable<String>(thoughtId);
    map['pulse_at'] = Variable<DateTime>(pulseAt);
    map['emotion'] = Variable<String>(emotion);
    map['intensity_boost'] = Variable<double>(intensityBoost);
    return map;
  }

  VentPulsesCompanion toCompanion(bool nullToAbsent) {
    return VentPulsesCompanion(
      thoughtId: Value(thoughtId),
      pulseAt: Value(pulseAt),
      emotion: Value(emotion),
      intensityBoost: Value(intensityBoost),
    );
  }

  factory VentPulseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VentPulseRow(
      thoughtId: serializer.fromJson<String>(json['thoughtId']),
      pulseAt: serializer.fromJson<DateTime>(json['pulseAt']),
      emotion: serializer.fromJson<String>(json['emotion']),
      intensityBoost: serializer.fromJson<double>(json['intensityBoost']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'thoughtId': serializer.toJson<String>(thoughtId),
      'pulseAt': serializer.toJson<DateTime>(pulseAt),
      'emotion': serializer.toJson<String>(emotion),
      'intensityBoost': serializer.toJson<double>(intensityBoost),
    };
  }

  VentPulseRow copyWith({
    String? thoughtId,
    DateTime? pulseAt,
    String? emotion,
    double? intensityBoost,
  }) => VentPulseRow(
    thoughtId: thoughtId ?? this.thoughtId,
    pulseAt: pulseAt ?? this.pulseAt,
    emotion: emotion ?? this.emotion,
    intensityBoost: intensityBoost ?? this.intensityBoost,
  );
  VentPulseRow copyWithCompanion(VentPulsesCompanion data) {
    return VentPulseRow(
      thoughtId: data.thoughtId.present ? data.thoughtId.value : this.thoughtId,
      pulseAt: data.pulseAt.present ? data.pulseAt.value : this.pulseAt,
      emotion: data.emotion.present ? data.emotion.value : this.emotion,
      intensityBoost: data.intensityBoost.present
          ? data.intensityBoost.value
          : this.intensityBoost,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VentPulseRow(')
          ..write('thoughtId: $thoughtId, ')
          ..write('pulseAt: $pulseAt, ')
          ..write('emotion: $emotion, ')
          ..write('intensityBoost: $intensityBoost')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(thoughtId, pulseAt, emotion, intensityBoost);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VentPulseRow &&
          other.thoughtId == this.thoughtId &&
          other.pulseAt == this.pulseAt &&
          other.emotion == this.emotion &&
          other.intensityBoost == this.intensityBoost);
}

class VentPulsesCompanion extends UpdateCompanion<VentPulseRow> {
  final Value<String> thoughtId;
  final Value<DateTime> pulseAt;
  final Value<String> emotion;
  final Value<double> intensityBoost;
  final Value<int> rowid;
  const VentPulsesCompanion({
    this.thoughtId = const Value.absent(),
    this.pulseAt = const Value.absent(),
    this.emotion = const Value.absent(),
    this.intensityBoost = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VentPulsesCompanion.insert({
    required String thoughtId,
    required DateTime pulseAt,
    required String emotion,
    required double intensityBoost,
    this.rowid = const Value.absent(),
  }) : thoughtId = Value(thoughtId),
       pulseAt = Value(pulseAt),
       emotion = Value(emotion),
       intensityBoost = Value(intensityBoost);
  static Insertable<VentPulseRow> custom({
    Expression<String>? thoughtId,
    Expression<DateTime>? pulseAt,
    Expression<String>? emotion,
    Expression<double>? intensityBoost,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (thoughtId != null) 'thought_id': thoughtId,
      if (pulseAt != null) 'pulse_at': pulseAt,
      if (emotion != null) 'emotion': emotion,
      if (intensityBoost != null) 'intensity_boost': intensityBoost,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VentPulsesCompanion copyWith({
    Value<String>? thoughtId,
    Value<DateTime>? pulseAt,
    Value<String>? emotion,
    Value<double>? intensityBoost,
    Value<int>? rowid,
  }) {
    return VentPulsesCompanion(
      thoughtId: thoughtId ?? this.thoughtId,
      pulseAt: pulseAt ?? this.pulseAt,
      emotion: emotion ?? this.emotion,
      intensityBoost: intensityBoost ?? this.intensityBoost,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (thoughtId.present) {
      map['thought_id'] = Variable<String>(thoughtId.value);
    }
    if (pulseAt.present) {
      map['pulse_at'] = Variable<DateTime>(pulseAt.value);
    }
    if (emotion.present) {
      map['emotion'] = Variable<String>(emotion.value);
    }
    if (intensityBoost.present) {
      map['intensity_boost'] = Variable<double>(intensityBoost.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VentPulsesCompanion(')
          ..write('thoughtId: $thoughtId, ')
          ..write('pulseAt: $pulseAt, ')
          ..write('emotion: $emotion, ')
          ..write('intensityBoost: $intensityBoost, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SealedVentTextsTable extends SealedVentTexts
    with TableInfo<$SealedVentTextsTable, SealedVentTextRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SealedVentTextsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _thoughtIdMeta = const VerificationMeta(
    'thoughtId',
  );
  @override
  late final GeneratedColumn<String> thoughtId = GeneratedColumn<String>(
    'thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _sealedContentMeta = const VerificationMeta(
    'sealedContent',
  );
  @override
  late final GeneratedColumn<String> sealedContent = GeneratedColumn<String>(
    'sealed_content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sealedAtMeta = const VerificationMeta(
    'sealedAt',
  );
  @override
  late final GeneratedColumn<DateTime> sealedAt = GeneratedColumn<DateTime>(
    'sealed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    thoughtId,
    sealedContent,
    contentHash,
    sealedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sealed_vent_text';
  @override
  VerificationContext validateIntegrity(
    Insertable<SealedVentTextRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('thought_id')) {
      context.handle(
        _thoughtIdMeta,
        thoughtId.isAcceptableOrUnknown(data['thought_id']!, _thoughtIdMeta),
      );
    } else if (isInserting) {
      context.missing(_thoughtIdMeta);
    }
    if (data.containsKey('sealed_content')) {
      context.handle(
        _sealedContentMeta,
        sealedContent.isAcceptableOrUnknown(
          data['sealed_content']!,
          _sealedContentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sealedContentMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('sealed_at')) {
      context.handle(
        _sealedAtMeta,
        sealedAt.isAcceptableOrUnknown(data['sealed_at']!, _sealedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_sealedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {thoughtId};
  @override
  SealedVentTextRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SealedVentTextRow(
      thoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thought_id'],
      )!,
      sealedContent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sealed_content'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      sealedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sealed_at'],
      )!,
    );
  }

  @override
  $SealedVentTextsTable createAlias(String alias) {
    return $SealedVentTextsTable(attachedDatabase, alias);
  }
}

class SealedVentTextRow extends DataClass
    implements Insertable<SealedVentTextRow> {
  final String thoughtId;
  final String sealedContent;
  final String contentHash;
  final DateTime sealedAt;
  const SealedVentTextRow({
    required this.thoughtId,
    required this.sealedContent,
    required this.contentHash,
    required this.sealedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['thought_id'] = Variable<String>(thoughtId);
    map['sealed_content'] = Variable<String>(sealedContent);
    map['content_hash'] = Variable<String>(contentHash);
    map['sealed_at'] = Variable<DateTime>(sealedAt);
    return map;
  }

  SealedVentTextsCompanion toCompanion(bool nullToAbsent) {
    return SealedVentTextsCompanion(
      thoughtId: Value(thoughtId),
      sealedContent: Value(sealedContent),
      contentHash: Value(contentHash),
      sealedAt: Value(sealedAt),
    );
  }

  factory SealedVentTextRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SealedVentTextRow(
      thoughtId: serializer.fromJson<String>(json['thoughtId']),
      sealedContent: serializer.fromJson<String>(json['sealedContent']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      sealedAt: serializer.fromJson<DateTime>(json['sealedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'thoughtId': serializer.toJson<String>(thoughtId),
      'sealedContent': serializer.toJson<String>(sealedContent),
      'contentHash': serializer.toJson<String>(contentHash),
      'sealedAt': serializer.toJson<DateTime>(sealedAt),
    };
  }

  SealedVentTextRow copyWith({
    String? thoughtId,
    String? sealedContent,
    String? contentHash,
    DateTime? sealedAt,
  }) => SealedVentTextRow(
    thoughtId: thoughtId ?? this.thoughtId,
    sealedContent: sealedContent ?? this.sealedContent,
    contentHash: contentHash ?? this.contentHash,
    sealedAt: sealedAt ?? this.sealedAt,
  );
  SealedVentTextRow copyWithCompanion(SealedVentTextsCompanion data) {
    return SealedVentTextRow(
      thoughtId: data.thoughtId.present ? data.thoughtId.value : this.thoughtId,
      sealedContent: data.sealedContent.present
          ? data.sealedContent.value
          : this.sealedContent,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      sealedAt: data.sealedAt.present ? data.sealedAt.value : this.sealedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SealedVentTextRow(')
          ..write('thoughtId: $thoughtId, ')
          ..write('sealedContent: $sealedContent, ')
          ..write('contentHash: $contentHash, ')
          ..write('sealedAt: $sealedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(thoughtId, sealedContent, contentHash, sealedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SealedVentTextRow &&
          other.thoughtId == this.thoughtId &&
          other.sealedContent == this.sealedContent &&
          other.contentHash == this.contentHash &&
          other.sealedAt == this.sealedAt);
}

class SealedVentTextsCompanion extends UpdateCompanion<SealedVentTextRow> {
  final Value<String> thoughtId;
  final Value<String> sealedContent;
  final Value<String> contentHash;
  final Value<DateTime> sealedAt;
  final Value<int> rowid;
  const SealedVentTextsCompanion({
    this.thoughtId = const Value.absent(),
    this.sealedContent = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.sealedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SealedVentTextsCompanion.insert({
    required String thoughtId,
    required String sealedContent,
    required String contentHash,
    required DateTime sealedAt,
    this.rowid = const Value.absent(),
  }) : thoughtId = Value(thoughtId),
       sealedContent = Value(sealedContent),
       contentHash = Value(contentHash),
       sealedAt = Value(sealedAt);
  static Insertable<SealedVentTextRow> custom({
    Expression<String>? thoughtId,
    Expression<String>? sealedContent,
    Expression<String>? contentHash,
    Expression<DateTime>? sealedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (thoughtId != null) 'thought_id': thoughtId,
      if (sealedContent != null) 'sealed_content': sealedContent,
      if (contentHash != null) 'content_hash': contentHash,
      if (sealedAt != null) 'sealed_at': sealedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SealedVentTextsCompanion copyWith({
    Value<String>? thoughtId,
    Value<String>? sealedContent,
    Value<String>? contentHash,
    Value<DateTime>? sealedAt,
    Value<int>? rowid,
  }) {
    return SealedVentTextsCompanion(
      thoughtId: thoughtId ?? this.thoughtId,
      sealedContent: sealedContent ?? this.sealedContent,
      contentHash: contentHash ?? this.contentHash,
      sealedAt: sealedAt ?? this.sealedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (thoughtId.present) {
      map['thought_id'] = Variable<String>(thoughtId.value);
    }
    if (sealedContent.present) {
      map['sealed_content'] = Variable<String>(sealedContent.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (sealedAt.present) {
      map['sealed_at'] = Variable<DateTime>(sealedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SealedVentTextsCompanion(')
          ..write('thoughtId: $thoughtId, ')
          ..write('sealedContent: $sealedContent, ')
          ..write('contentHash: $contentHash, ')
          ..write('sealedAt: $sealedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThoughtDerivedTable extends ThoughtDerived
    with TableInfo<$ThoughtDerivedTable, ThoughtDerivedData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThoughtDerivedTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _thoughtIdMeta = const VerificationMeta(
    'thoughtId',
  );
  @override
  late final GeneratedColumn<String> thoughtId = GeneratedColumn<String>(
    'thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateOriginMeta = const VerificationMeta(
    'stateOrigin',
  );
  @override
  late final GeneratedColumn<String> stateOrigin = GeneratedColumn<String>(
    'state_origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateConfidenceMeta = const VerificationMeta(
    'stateConfidence',
  );
  @override
  late final GeneratedColumn<double> stateConfidence = GeneratedColumn<double>(
    'state_confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inferredTemperatureMeta =
      const VerificationMeta('inferredTemperature');
  @override
  late final GeneratedColumn<double> inferredTemperature =
      GeneratedColumn<double>(
        'inferred_temperature',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _inferenceVersionMeta = const VerificationMeta(
    'inferenceVersion',
  );
  @override
  late final GeneratedColumn<String> inferenceVersion = GeneratedColumn<String>(
    'inference_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    thoughtId,
    state,
    stateOrigin,
    stateConfidence,
    inferredTemperature,
    inferenceVersion,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thought_derived';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThoughtDerivedData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('thought_id')) {
      context.handle(
        _thoughtIdMeta,
        thoughtId.isAcceptableOrUnknown(data['thought_id']!, _thoughtIdMeta),
      );
    } else if (isInserting) {
      context.missing(_thoughtIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('state_origin')) {
      context.handle(
        _stateOriginMeta,
        stateOrigin.isAcceptableOrUnknown(
          data['state_origin']!,
          _stateOriginMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stateOriginMeta);
    }
    if (data.containsKey('state_confidence')) {
      context.handle(
        _stateConfidenceMeta,
        stateConfidence.isAcceptableOrUnknown(
          data['state_confidence']!,
          _stateConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('inferred_temperature')) {
      context.handle(
        _inferredTemperatureMeta,
        inferredTemperature.isAcceptableOrUnknown(
          data['inferred_temperature']!,
          _inferredTemperatureMeta,
        ),
      );
    }
    if (data.containsKey('inference_version')) {
      context.handle(
        _inferenceVersionMeta,
        inferenceVersion.isAcceptableOrUnknown(
          data['inference_version']!,
          _inferenceVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inferenceVersionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {thoughtId};
  @override
  ThoughtDerivedData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThoughtDerivedData(
      thoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thought_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      stateOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state_origin'],
      )!,
      stateConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}state_confidence'],
      ),
      inferredTemperature: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}inferred_temperature'],
      ),
      inferenceVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inference_version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ThoughtDerivedTable createAlias(String alias) {
    return $ThoughtDerivedTable(attachedDatabase, alias);
  }
}

class ThoughtDerivedData extends DataClass
    implements Insertable<ThoughtDerivedData> {
  final String thoughtId;
  final String state;
  final String stateOrigin;
  final double? stateConfidence;
  final double? inferredTemperature;
  final String inferenceVersion;
  final DateTime updatedAt;
  const ThoughtDerivedData({
    required this.thoughtId,
    required this.state,
    required this.stateOrigin,
    this.stateConfidence,
    this.inferredTemperature,
    required this.inferenceVersion,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['thought_id'] = Variable<String>(thoughtId);
    map['state'] = Variable<String>(state);
    map['state_origin'] = Variable<String>(stateOrigin);
    if (!nullToAbsent || stateConfidence != null) {
      map['state_confidence'] = Variable<double>(stateConfidence);
    }
    if (!nullToAbsent || inferredTemperature != null) {
      map['inferred_temperature'] = Variable<double>(inferredTemperature);
    }
    map['inference_version'] = Variable<String>(inferenceVersion);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ThoughtDerivedCompanion toCompanion(bool nullToAbsent) {
    return ThoughtDerivedCompanion(
      thoughtId: Value(thoughtId),
      state: Value(state),
      stateOrigin: Value(stateOrigin),
      stateConfidence: stateConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(stateConfidence),
      inferredTemperature: inferredTemperature == null && nullToAbsent
          ? const Value.absent()
          : Value(inferredTemperature),
      inferenceVersion: Value(inferenceVersion),
      updatedAt: Value(updatedAt),
    );
  }

  factory ThoughtDerivedData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThoughtDerivedData(
      thoughtId: serializer.fromJson<String>(json['thoughtId']),
      state: serializer.fromJson<String>(json['state']),
      stateOrigin: serializer.fromJson<String>(json['stateOrigin']),
      stateConfidence: serializer.fromJson<double?>(json['stateConfidence']),
      inferredTemperature: serializer.fromJson<double?>(
        json['inferredTemperature'],
      ),
      inferenceVersion: serializer.fromJson<String>(json['inferenceVersion']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'thoughtId': serializer.toJson<String>(thoughtId),
      'state': serializer.toJson<String>(state),
      'stateOrigin': serializer.toJson<String>(stateOrigin),
      'stateConfidence': serializer.toJson<double?>(stateConfidence),
      'inferredTemperature': serializer.toJson<double?>(inferredTemperature),
      'inferenceVersion': serializer.toJson<String>(inferenceVersion),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ThoughtDerivedData copyWith({
    String? thoughtId,
    String? state,
    String? stateOrigin,
    Value<double?> stateConfidence = const Value.absent(),
    Value<double?> inferredTemperature = const Value.absent(),
    String? inferenceVersion,
    DateTime? updatedAt,
  }) => ThoughtDerivedData(
    thoughtId: thoughtId ?? this.thoughtId,
    state: state ?? this.state,
    stateOrigin: stateOrigin ?? this.stateOrigin,
    stateConfidence: stateConfidence.present
        ? stateConfidence.value
        : this.stateConfidence,
    inferredTemperature: inferredTemperature.present
        ? inferredTemperature.value
        : this.inferredTemperature,
    inferenceVersion: inferenceVersion ?? this.inferenceVersion,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ThoughtDerivedData copyWithCompanion(ThoughtDerivedCompanion data) {
    return ThoughtDerivedData(
      thoughtId: data.thoughtId.present ? data.thoughtId.value : this.thoughtId,
      state: data.state.present ? data.state.value : this.state,
      stateOrigin: data.stateOrigin.present
          ? data.stateOrigin.value
          : this.stateOrigin,
      stateConfidence: data.stateConfidence.present
          ? data.stateConfidence.value
          : this.stateConfidence,
      inferredTemperature: data.inferredTemperature.present
          ? data.inferredTemperature.value
          : this.inferredTemperature,
      inferenceVersion: data.inferenceVersion.present
          ? data.inferenceVersion.value
          : this.inferenceVersion,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtDerivedData(')
          ..write('thoughtId: $thoughtId, ')
          ..write('state: $state, ')
          ..write('stateOrigin: $stateOrigin, ')
          ..write('stateConfidence: $stateConfidence, ')
          ..write('inferredTemperature: $inferredTemperature, ')
          ..write('inferenceVersion: $inferenceVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    thoughtId,
    state,
    stateOrigin,
    stateConfidence,
    inferredTemperature,
    inferenceVersion,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThoughtDerivedData &&
          other.thoughtId == this.thoughtId &&
          other.state == this.state &&
          other.stateOrigin == this.stateOrigin &&
          other.stateConfidence == this.stateConfidence &&
          other.inferredTemperature == this.inferredTemperature &&
          other.inferenceVersion == this.inferenceVersion &&
          other.updatedAt == this.updatedAt);
}

class ThoughtDerivedCompanion extends UpdateCompanion<ThoughtDerivedData> {
  final Value<String> thoughtId;
  final Value<String> state;
  final Value<String> stateOrigin;
  final Value<double?> stateConfidence;
  final Value<double?> inferredTemperature;
  final Value<String> inferenceVersion;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ThoughtDerivedCompanion({
    this.thoughtId = const Value.absent(),
    this.state = const Value.absent(),
    this.stateOrigin = const Value.absent(),
    this.stateConfidence = const Value.absent(),
    this.inferredTemperature = const Value.absent(),
    this.inferenceVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThoughtDerivedCompanion.insert({
    required String thoughtId,
    required String state,
    required String stateOrigin,
    this.stateConfidence = const Value.absent(),
    this.inferredTemperature = const Value.absent(),
    required String inferenceVersion,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : thoughtId = Value(thoughtId),
       state = Value(state),
       stateOrigin = Value(stateOrigin),
       inferenceVersion = Value(inferenceVersion),
       updatedAt = Value(updatedAt);
  static Insertable<ThoughtDerivedData> custom({
    Expression<String>? thoughtId,
    Expression<String>? state,
    Expression<String>? stateOrigin,
    Expression<double>? stateConfidence,
    Expression<double>? inferredTemperature,
    Expression<String>? inferenceVersion,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (thoughtId != null) 'thought_id': thoughtId,
      if (state != null) 'state': state,
      if (stateOrigin != null) 'state_origin': stateOrigin,
      if (stateConfidence != null) 'state_confidence': stateConfidence,
      if (inferredTemperature != null)
        'inferred_temperature': inferredTemperature,
      if (inferenceVersion != null) 'inference_version': inferenceVersion,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThoughtDerivedCompanion copyWith({
    Value<String>? thoughtId,
    Value<String>? state,
    Value<String>? stateOrigin,
    Value<double?>? stateConfidence,
    Value<double?>? inferredTemperature,
    Value<String>? inferenceVersion,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ThoughtDerivedCompanion(
      thoughtId: thoughtId ?? this.thoughtId,
      state: state ?? this.state,
      stateOrigin: stateOrigin ?? this.stateOrigin,
      stateConfidence: stateConfidence ?? this.stateConfidence,
      inferredTemperature: inferredTemperature ?? this.inferredTemperature,
      inferenceVersion: inferenceVersion ?? this.inferenceVersion,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (thoughtId.present) {
      map['thought_id'] = Variable<String>(thoughtId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (stateOrigin.present) {
      map['state_origin'] = Variable<String>(stateOrigin.value);
    }
    if (stateConfidence.present) {
      map['state_confidence'] = Variable<double>(stateConfidence.value);
    }
    if (inferredTemperature.present) {
      map['inferred_temperature'] = Variable<double>(inferredTemperature.value);
    }
    if (inferenceVersion.present) {
      map['inference_version'] = Variable<String>(inferenceVersion.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtDerivedCompanion(')
          ..write('thoughtId: $thoughtId, ')
          ..write('state: $state, ')
          ..write('stateOrigin: $stateOrigin, ')
          ..write('stateConfidence: $stateConfidence, ')
          ..write('inferredTemperature: $inferredTemperature, ')
          ..write('inferenceVersion: $inferenceVersion, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThoughtEmbeddingsTable extends ThoughtEmbeddings
    with TableInfo<$ThoughtEmbeddingsTable, ThoughtEmbeddingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThoughtEmbeddingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _thoughtIdMeta = const VerificationMeta(
    'thoughtId',
  );
  @override
  late final GeneratedColumn<String> thoughtId = GeneratedColumn<String>(
    'thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _modelNameMeta = const VerificationMeta(
    'modelName',
  );
  @override
  late final GeneratedColumn<String> modelName = GeneratedColumn<String>(
    'model_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _embeddingVersionMeta = const VerificationMeta(
    'embeddingVersion',
  );
  @override
  late final GeneratedColumn<String> embeddingVersion = GeneratedColumn<String>(
    'embedding_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dimensionsMeta = const VerificationMeta(
    'dimensions',
  );
  @override
  late final GeneratedColumn<int> dimensions = GeneratedColumn<int>(
    'dimensions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vectorMeta = const VerificationMeta('vector');
  @override
  late final GeneratedColumn<Uint8List> vector = GeneratedColumn<Uint8List>(
    'vector',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    thoughtId,
    modelName,
    embeddingVersion,
    dimensions,
    vector,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'thought_embeddings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThoughtEmbeddingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('thought_id')) {
      context.handle(
        _thoughtIdMeta,
        thoughtId.isAcceptableOrUnknown(data['thought_id']!, _thoughtIdMeta),
      );
    } else if (isInserting) {
      context.missing(_thoughtIdMeta);
    }
    if (data.containsKey('model_name')) {
      context.handle(
        _modelNameMeta,
        modelName.isAcceptableOrUnknown(data['model_name']!, _modelNameMeta),
      );
    } else if (isInserting) {
      context.missing(_modelNameMeta);
    }
    if (data.containsKey('embedding_version')) {
      context.handle(
        _embeddingVersionMeta,
        embeddingVersion.isAcceptableOrUnknown(
          data['embedding_version']!,
          _embeddingVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_embeddingVersionMeta);
    }
    if (data.containsKey('dimensions')) {
      context.handle(
        _dimensionsMeta,
        dimensions.isAcceptableOrUnknown(data['dimensions']!, _dimensionsMeta),
      );
    } else if (isInserting) {
      context.missing(_dimensionsMeta);
    }
    if (data.containsKey('vector')) {
      context.handle(
        _vectorMeta,
        vector.isAcceptableOrUnknown(data['vector']!, _vectorMeta),
      );
    } else if (isInserting) {
      context.missing(_vectorMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    thoughtId,
    modelName,
    embeddingVersion,
  };
  @override
  ThoughtEmbeddingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThoughtEmbeddingRow(
      thoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thought_id'],
      )!,
      modelName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_name'],
      )!,
      embeddingVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}embedding_version'],
      )!,
      dimensions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dimensions'],
      )!,
      vector: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}vector'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ThoughtEmbeddingsTable createAlias(String alias) {
    return $ThoughtEmbeddingsTable(attachedDatabase, alias);
  }
}

class ThoughtEmbeddingRow extends DataClass
    implements Insertable<ThoughtEmbeddingRow> {
  final String thoughtId;
  final String modelName;
  final String embeddingVersion;
  final int dimensions;
  final Uint8List vector;
  final DateTime createdAt;
  const ThoughtEmbeddingRow({
    required this.thoughtId,
    required this.modelName,
    required this.embeddingVersion,
    required this.dimensions,
    required this.vector,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['thought_id'] = Variable<String>(thoughtId);
    map['model_name'] = Variable<String>(modelName);
    map['embedding_version'] = Variable<String>(embeddingVersion);
    map['dimensions'] = Variable<int>(dimensions);
    map['vector'] = Variable<Uint8List>(vector);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ThoughtEmbeddingsCompanion toCompanion(bool nullToAbsent) {
    return ThoughtEmbeddingsCompanion(
      thoughtId: Value(thoughtId),
      modelName: Value(modelName),
      embeddingVersion: Value(embeddingVersion),
      dimensions: Value(dimensions),
      vector: Value(vector),
      createdAt: Value(createdAt),
    );
  }

  factory ThoughtEmbeddingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThoughtEmbeddingRow(
      thoughtId: serializer.fromJson<String>(json['thoughtId']),
      modelName: serializer.fromJson<String>(json['modelName']),
      embeddingVersion: serializer.fromJson<String>(json['embeddingVersion']),
      dimensions: serializer.fromJson<int>(json['dimensions']),
      vector: serializer.fromJson<Uint8List>(json['vector']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'thoughtId': serializer.toJson<String>(thoughtId),
      'modelName': serializer.toJson<String>(modelName),
      'embeddingVersion': serializer.toJson<String>(embeddingVersion),
      'dimensions': serializer.toJson<int>(dimensions),
      'vector': serializer.toJson<Uint8List>(vector),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ThoughtEmbeddingRow copyWith({
    String? thoughtId,
    String? modelName,
    String? embeddingVersion,
    int? dimensions,
    Uint8List? vector,
    DateTime? createdAt,
  }) => ThoughtEmbeddingRow(
    thoughtId: thoughtId ?? this.thoughtId,
    modelName: modelName ?? this.modelName,
    embeddingVersion: embeddingVersion ?? this.embeddingVersion,
    dimensions: dimensions ?? this.dimensions,
    vector: vector ?? this.vector,
    createdAt: createdAt ?? this.createdAt,
  );
  ThoughtEmbeddingRow copyWithCompanion(ThoughtEmbeddingsCompanion data) {
    return ThoughtEmbeddingRow(
      thoughtId: data.thoughtId.present ? data.thoughtId.value : this.thoughtId,
      modelName: data.modelName.present ? data.modelName.value : this.modelName,
      embeddingVersion: data.embeddingVersion.present
          ? data.embeddingVersion.value
          : this.embeddingVersion,
      dimensions: data.dimensions.present
          ? data.dimensions.value
          : this.dimensions,
      vector: data.vector.present ? data.vector.value : this.vector,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtEmbeddingRow(')
          ..write('thoughtId: $thoughtId, ')
          ..write('modelName: $modelName, ')
          ..write('embeddingVersion: $embeddingVersion, ')
          ..write('dimensions: $dimensions, ')
          ..write('vector: $vector, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    thoughtId,
    modelName,
    embeddingVersion,
    dimensions,
    $driftBlobEquality.hash(vector),
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThoughtEmbeddingRow &&
          other.thoughtId == this.thoughtId &&
          other.modelName == this.modelName &&
          other.embeddingVersion == this.embeddingVersion &&
          other.dimensions == this.dimensions &&
          $driftBlobEquality.equals(other.vector, this.vector) &&
          other.createdAt == this.createdAt);
}

class ThoughtEmbeddingsCompanion extends UpdateCompanion<ThoughtEmbeddingRow> {
  final Value<String> thoughtId;
  final Value<String> modelName;
  final Value<String> embeddingVersion;
  final Value<int> dimensions;
  final Value<Uint8List> vector;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ThoughtEmbeddingsCompanion({
    this.thoughtId = const Value.absent(),
    this.modelName = const Value.absent(),
    this.embeddingVersion = const Value.absent(),
    this.dimensions = const Value.absent(),
    this.vector = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThoughtEmbeddingsCompanion.insert({
    required String thoughtId,
    required String modelName,
    required String embeddingVersion,
    required int dimensions,
    required Uint8List vector,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : thoughtId = Value(thoughtId),
       modelName = Value(modelName),
       embeddingVersion = Value(embeddingVersion),
       dimensions = Value(dimensions),
       vector = Value(vector),
       createdAt = Value(createdAt);
  static Insertable<ThoughtEmbeddingRow> custom({
    Expression<String>? thoughtId,
    Expression<String>? modelName,
    Expression<String>? embeddingVersion,
    Expression<int>? dimensions,
    Expression<Uint8List>? vector,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (thoughtId != null) 'thought_id': thoughtId,
      if (modelName != null) 'model_name': modelName,
      if (embeddingVersion != null) 'embedding_version': embeddingVersion,
      if (dimensions != null) 'dimensions': dimensions,
      if (vector != null) 'vector': vector,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThoughtEmbeddingsCompanion copyWith({
    Value<String>? thoughtId,
    Value<String>? modelName,
    Value<String>? embeddingVersion,
    Value<int>? dimensions,
    Value<Uint8List>? vector,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ThoughtEmbeddingsCompanion(
      thoughtId: thoughtId ?? this.thoughtId,
      modelName: modelName ?? this.modelName,
      embeddingVersion: embeddingVersion ?? this.embeddingVersion,
      dimensions: dimensions ?? this.dimensions,
      vector: vector ?? this.vector,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (thoughtId.present) {
      map['thought_id'] = Variable<String>(thoughtId.value);
    }
    if (modelName.present) {
      map['model_name'] = Variable<String>(modelName.value);
    }
    if (embeddingVersion.present) {
      map['embedding_version'] = Variable<String>(embeddingVersion.value);
    }
    if (dimensions.present) {
      map['dimensions'] = Variable<int>(dimensions.value);
    }
    if (vector.present) {
      map['vector'] = Variable<Uint8List>(vector.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThoughtEmbeddingsCompanion(')
          ..write('thoughtId: $thoughtId, ')
          ..write('modelName: $modelName, ')
          ..write('embeddingVersion: $embeddingVersion, ')
          ..write('dimensions: $dimensions, ')
          ..write('vector: $vector, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EdgesTable extends Edges with TableInfo<$EdgesTable, EdgeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EdgesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromThoughtIdMeta = const VerificationMeta(
    'fromThoughtId',
  );
  @override
  late final GeneratedColumn<String> fromThoughtId = GeneratedColumn<String>(
    'from_thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _toThoughtIdMeta = const VerificationMeta(
    'toThoughtId',
  );
  @override
  late final GeneratedColumn<String> toThoughtId = GeneratedColumn<String>(
    'to_thought_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES thoughts (id)',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inferenceVersionMeta = const VerificationMeta(
    'inferenceVersion',
  );
  @override
  late final GeneratedColumn<String> inferenceVersion = GeneratedColumn<String>(
    'inference_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evidenceJsonMeta = const VerificationMeta(
    'evidenceJson',
  );
  @override
  late final GeneratedColumn<String> evidenceJson = GeneratedColumn<String>(
    'evidence_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decidedAtMeta = const VerificationMeta(
    'decidedAt',
  );
  @override
  late final GeneratedColumn<DateTime> decidedAt = GeneratedColumn<DateTime>(
    'decided_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fromThoughtId,
    toThoughtId,
    kind,
    status,
    method,
    confidence,
    inferenceVersion,
    reason,
    evidenceJson,
    createdAt,
    updatedAt,
    decidedAt,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'edges';
  @override
  VerificationContext validateIntegrity(
    Insertable<EdgeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('from_thought_id')) {
      context.handle(
        _fromThoughtIdMeta,
        fromThoughtId.isAcceptableOrUnknown(
          data['from_thought_id']!,
          _fromThoughtIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromThoughtIdMeta);
    }
    if (data.containsKey('to_thought_id')) {
      context.handle(
        _toThoughtIdMeta,
        toThoughtId.isAcceptableOrUnknown(
          data['to_thought_id']!,
          _toThoughtIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toThoughtIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('inference_version')) {
      context.handle(
        _inferenceVersionMeta,
        inferenceVersion.isAcceptableOrUnknown(
          data['inference_version']!,
          _inferenceVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_inferenceVersionMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('evidence_json')) {
      context.handle(
        _evidenceJsonMeta,
        evidenceJson.isAcceptableOrUnknown(
          data['evidence_json']!,
          _evidenceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_evidenceJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('decided_at')) {
      context.handle(
        _decidedAtMeta,
        decidedAt.isAcceptableOrUnknown(data['decided_at']!, _decidedAtMeta),
      );
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {fromThoughtId, toThoughtId, kind},
  ];
  @override
  EdgeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EdgeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fromThoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_thought_id'],
      )!,
      toThoughtId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_thought_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      inferenceVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}inference_version'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      evidenceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      decidedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}decided_at'],
      ),
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $EdgesTable createAlias(String alias) {
    return $EdgesTable(attachedDatabase, alias);
  }
}

class EdgeRow extends DataClass implements Insertable<EdgeRow> {
  final String id;
  final String fromThoughtId;
  final String toThoughtId;
  final String kind;
  final String status;
  final String method;
  final double confidence;
  final String inferenceVersion;
  final String reason;
  final String evidenceJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? decidedAt;
  final bool isDeleted;
  const EdgeRow({
    required this.id,
    required this.fromThoughtId,
    required this.toThoughtId,
    required this.kind,
    required this.status,
    required this.method,
    required this.confidence,
    required this.inferenceVersion,
    required this.reason,
    required this.evidenceJson,
    required this.createdAt,
    required this.updatedAt,
    this.decidedAt,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['from_thought_id'] = Variable<String>(fromThoughtId);
    map['to_thought_id'] = Variable<String>(toThoughtId);
    map['kind'] = Variable<String>(kind);
    map['status'] = Variable<String>(status);
    map['method'] = Variable<String>(method);
    map['confidence'] = Variable<double>(confidence);
    map['inference_version'] = Variable<String>(inferenceVersion);
    map['reason'] = Variable<String>(reason);
    map['evidence_json'] = Variable<String>(evidenceJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || decidedAt != null) {
      map['decided_at'] = Variable<DateTime>(decidedAt);
    }
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  EdgesCompanion toCompanion(bool nullToAbsent) {
    return EdgesCompanion(
      id: Value(id),
      fromThoughtId: Value(fromThoughtId),
      toThoughtId: Value(toThoughtId),
      kind: Value(kind),
      status: Value(status),
      method: Value(method),
      confidence: Value(confidence),
      inferenceVersion: Value(inferenceVersion),
      reason: Value(reason),
      evidenceJson: Value(evidenceJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      decidedAt: decidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedAt),
      isDeleted: Value(isDeleted),
    );
  }

  factory EdgeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EdgeRow(
      id: serializer.fromJson<String>(json['id']),
      fromThoughtId: serializer.fromJson<String>(json['fromThoughtId']),
      toThoughtId: serializer.fromJson<String>(json['toThoughtId']),
      kind: serializer.fromJson<String>(json['kind']),
      status: serializer.fromJson<String>(json['status']),
      method: serializer.fromJson<String>(json['method']),
      confidence: serializer.fromJson<double>(json['confidence']),
      inferenceVersion: serializer.fromJson<String>(json['inferenceVersion']),
      reason: serializer.fromJson<String>(json['reason']),
      evidenceJson: serializer.fromJson<String>(json['evidenceJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      decidedAt: serializer.fromJson<DateTime?>(json['decidedAt']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'fromThoughtId': serializer.toJson<String>(fromThoughtId),
      'toThoughtId': serializer.toJson<String>(toThoughtId),
      'kind': serializer.toJson<String>(kind),
      'status': serializer.toJson<String>(status),
      'method': serializer.toJson<String>(method),
      'confidence': serializer.toJson<double>(confidence),
      'inferenceVersion': serializer.toJson<String>(inferenceVersion),
      'reason': serializer.toJson<String>(reason),
      'evidenceJson': serializer.toJson<String>(evidenceJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'decidedAt': serializer.toJson<DateTime?>(decidedAt),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  EdgeRow copyWith({
    String? id,
    String? fromThoughtId,
    String? toThoughtId,
    String? kind,
    String? status,
    String? method,
    double? confidence,
    String? inferenceVersion,
    String? reason,
    String? evidenceJson,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> decidedAt = const Value.absent(),
    bool? isDeleted,
  }) => EdgeRow(
    id: id ?? this.id,
    fromThoughtId: fromThoughtId ?? this.fromThoughtId,
    toThoughtId: toThoughtId ?? this.toThoughtId,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    method: method ?? this.method,
    confidence: confidence ?? this.confidence,
    inferenceVersion: inferenceVersion ?? this.inferenceVersion,
    reason: reason ?? this.reason,
    evidenceJson: evidenceJson ?? this.evidenceJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    decidedAt: decidedAt.present ? decidedAt.value : this.decidedAt,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  EdgeRow copyWithCompanion(EdgesCompanion data) {
    return EdgeRow(
      id: data.id.present ? data.id.value : this.id,
      fromThoughtId: data.fromThoughtId.present
          ? data.fromThoughtId.value
          : this.fromThoughtId,
      toThoughtId: data.toThoughtId.present
          ? data.toThoughtId.value
          : this.toThoughtId,
      kind: data.kind.present ? data.kind.value : this.kind,
      status: data.status.present ? data.status.value : this.status,
      method: data.method.present ? data.method.value : this.method,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      inferenceVersion: data.inferenceVersion.present
          ? data.inferenceVersion.value
          : this.inferenceVersion,
      reason: data.reason.present ? data.reason.value : this.reason,
      evidenceJson: data.evidenceJson.present
          ? data.evidenceJson.value
          : this.evidenceJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EdgeRow(')
          ..write('id: $id, ')
          ..write('fromThoughtId: $fromThoughtId, ')
          ..write('toThoughtId: $toThoughtId, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('method: $method, ')
          ..write('confidence: $confidence, ')
          ..write('inferenceVersion: $inferenceVersion, ')
          ..write('reason: $reason, ')
          ..write('evidenceJson: $evidenceJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    fromThoughtId,
    toThoughtId,
    kind,
    status,
    method,
    confidence,
    inferenceVersion,
    reason,
    evidenceJson,
    createdAt,
    updatedAt,
    decidedAt,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EdgeRow &&
          other.id == this.id &&
          other.fromThoughtId == this.fromThoughtId &&
          other.toThoughtId == this.toThoughtId &&
          other.kind == this.kind &&
          other.status == this.status &&
          other.method == this.method &&
          other.confidence == this.confidence &&
          other.inferenceVersion == this.inferenceVersion &&
          other.reason == this.reason &&
          other.evidenceJson == this.evidenceJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.decidedAt == this.decidedAt &&
          other.isDeleted == this.isDeleted);
}

class EdgesCompanion extends UpdateCompanion<EdgeRow> {
  final Value<String> id;
  final Value<String> fromThoughtId;
  final Value<String> toThoughtId;
  final Value<String> kind;
  final Value<String> status;
  final Value<String> method;
  final Value<double> confidence;
  final Value<String> inferenceVersion;
  final Value<String> reason;
  final Value<String> evidenceJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> decidedAt;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const EdgesCompanion({
    this.id = const Value.absent(),
    this.fromThoughtId = const Value.absent(),
    this.toThoughtId = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.method = const Value.absent(),
    this.confidence = const Value.absent(),
    this.inferenceVersion = const Value.absent(),
    this.reason = const Value.absent(),
    this.evidenceJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EdgesCompanion.insert({
    required String id,
    required String fromThoughtId,
    required String toThoughtId,
    required String kind,
    required String status,
    required String method,
    required double confidence,
    required String inferenceVersion,
    required String reason,
    required String evidenceJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.decidedAt = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fromThoughtId = Value(fromThoughtId),
       toThoughtId = Value(toThoughtId),
       kind = Value(kind),
       status = Value(status),
       method = Value(method),
       confidence = Value(confidence),
       inferenceVersion = Value(inferenceVersion),
       reason = Value(reason),
       evidenceJson = Value(evidenceJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<EdgeRow> custom({
    Expression<String>? id,
    Expression<String>? fromThoughtId,
    Expression<String>? toThoughtId,
    Expression<String>? kind,
    Expression<String>? status,
    Expression<String>? method,
    Expression<double>? confidence,
    Expression<String>? inferenceVersion,
    Expression<String>? reason,
    Expression<String>? evidenceJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? decidedAt,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fromThoughtId != null) 'from_thought_id': fromThoughtId,
      if (toThoughtId != null) 'to_thought_id': toThoughtId,
      if (kind != null) 'kind': kind,
      if (status != null) 'status': status,
      if (method != null) 'method': method,
      if (confidence != null) 'confidence': confidence,
      if (inferenceVersion != null) 'inference_version': inferenceVersion,
      if (reason != null) 'reason': reason,
      if (evidenceJson != null) 'evidence_json': evidenceJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (decidedAt != null) 'decided_at': decidedAt,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EdgesCompanion copyWith({
    Value<String>? id,
    Value<String>? fromThoughtId,
    Value<String>? toThoughtId,
    Value<String>? kind,
    Value<String>? status,
    Value<String>? method,
    Value<double>? confidence,
    Value<String>? inferenceVersion,
    Value<String>? reason,
    Value<String>? evidenceJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? decidedAt,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return EdgesCompanion(
      id: id ?? this.id,
      fromThoughtId: fromThoughtId ?? this.fromThoughtId,
      toThoughtId: toThoughtId ?? this.toThoughtId,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      method: method ?? this.method,
      confidence: confidence ?? this.confidence,
      inferenceVersion: inferenceVersion ?? this.inferenceVersion,
      reason: reason ?? this.reason,
      evidenceJson: evidenceJson ?? this.evidenceJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      decidedAt: decidedAt ?? this.decidedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fromThoughtId.present) {
      map['from_thought_id'] = Variable<String>(fromThoughtId.value);
    }
    if (toThoughtId.present) {
      map['to_thought_id'] = Variable<String>(toThoughtId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (inferenceVersion.present) {
      map['inference_version'] = Variable<String>(inferenceVersion.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (evidenceJson.present) {
      map['evidence_json'] = Variable<String>(evidenceJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<DateTime>(decidedAt.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EdgesCompanion(')
          ..write('id: $id, ')
          ..write('fromThoughtId: $fromThoughtId, ')
          ..write('toThoughtId: $toThoughtId, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('method: $method, ')
          ..write('confidence: $confidence, ')
          ..write('inferenceVersion: $inferenceVersion, ')
          ..write('reason: $reason, ')
          ..write('evidenceJson: $evidenceJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  const AppSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSettingRow copyWith({String? key, String? value}) =>
      AppSettingRow(key: key ?? this.key, value: value ?? this.value);
  AppSettingRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClusterLabelsTable extends ClusterLabels
    with TableInfo<$ClusterLabelsTable, ClusterLabelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClusterLabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clusterIdMeta = const VerificationMeta(
    'clusterId',
  );
  @override
  late final GeneratedColumn<String> clusterId = GeneratedColumn<String>(
    'cluster_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [clusterId, label, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cluster_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClusterLabelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cluster_id')) {
      context.handle(
        _clusterIdMeta,
        clusterId.isAcceptableOrUnknown(data['cluster_id']!, _clusterIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clusterIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clusterId};
  @override
  ClusterLabelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClusterLabelRow(
      clusterId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cluster_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ClusterLabelsTable createAlias(String alias) {
    return $ClusterLabelsTable(attachedDatabase, alias);
  }
}

class ClusterLabelRow extends DataClass implements Insertable<ClusterLabelRow> {
  final String clusterId;
  final String label;
  final DateTime updatedAt;
  const ClusterLabelRow({
    required this.clusterId,
    required this.label,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cluster_id'] = Variable<String>(clusterId);
    map['label'] = Variable<String>(label);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ClusterLabelsCompanion toCompanion(bool nullToAbsent) {
    return ClusterLabelsCompanion(
      clusterId: Value(clusterId),
      label: Value(label),
      updatedAt: Value(updatedAt),
    );
  }

  factory ClusterLabelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClusterLabelRow(
      clusterId: serializer.fromJson<String>(json['clusterId']),
      label: serializer.fromJson<String>(json['label']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clusterId': serializer.toJson<String>(clusterId),
      'label': serializer.toJson<String>(label),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ClusterLabelRow copyWith({
    String? clusterId,
    String? label,
    DateTime? updatedAt,
  }) => ClusterLabelRow(
    clusterId: clusterId ?? this.clusterId,
    label: label ?? this.label,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ClusterLabelRow copyWithCompanion(ClusterLabelsCompanion data) {
    return ClusterLabelRow(
      clusterId: data.clusterId.present ? data.clusterId.value : this.clusterId,
      label: data.label.present ? data.label.value : this.label,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClusterLabelRow(')
          ..write('clusterId: $clusterId, ')
          ..write('label: $label, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(clusterId, label, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClusterLabelRow &&
          other.clusterId == this.clusterId &&
          other.label == this.label &&
          other.updatedAt == this.updatedAt);
}

class ClusterLabelsCompanion extends UpdateCompanion<ClusterLabelRow> {
  final Value<String> clusterId;
  final Value<String> label;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ClusterLabelsCompanion({
    this.clusterId = const Value.absent(),
    this.label = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClusterLabelsCompanion.insert({
    required String clusterId,
    required String label,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : clusterId = Value(clusterId),
       label = Value(label),
       updatedAt = Value(updatedAt);
  static Insertable<ClusterLabelRow> custom({
    Expression<String>? clusterId,
    Expression<String>? label,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clusterId != null) 'cluster_id': clusterId,
      if (label != null) 'label': label,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClusterLabelsCompanion copyWith({
    Value<String>? clusterId,
    Value<String>? label,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ClusterLabelsCompanion(
      clusterId: clusterId ?? this.clusterId,
      label: label ?? this.label,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clusterId.present) {
      map['cluster_id'] = Variable<String>(clusterId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClusterLabelsCompanion(')
          ..write('clusterId: $clusterId, ')
          ..write('label: $label, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LoopSnoozesTable extends LoopSnoozes
    with TableInfo<$LoopSnoozesTable, LoopSnoozeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoopSnoozesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clusterKeyMeta = const VerificationMeta(
    'clusterKey',
  );
  @override
  late final GeneratedColumn<String> clusterKey = GeneratedColumn<String>(
    'cluster_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snoozedUntilMeta = const VerificationMeta(
    'snoozedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> snoozedUntil = GeneratedColumn<DateTime>(
    'snoozed_until',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [clusterKey, snoozedUntil, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loop_snoozes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LoopSnoozeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cluster_key')) {
      context.handle(
        _clusterKeyMeta,
        clusterKey.isAcceptableOrUnknown(data['cluster_key']!, _clusterKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_clusterKeyMeta);
    }
    if (data.containsKey('snoozed_until')) {
      context.handle(
        _snoozedUntilMeta,
        snoozedUntil.isAcceptableOrUnknown(
          data['snoozed_until']!,
          _snoozedUntilMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snoozedUntilMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clusterKey};
  @override
  LoopSnoozeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LoopSnoozeRow(
      clusterKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cluster_key'],
      )!,
      snoozedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}snoozed_until'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LoopSnoozesTable createAlias(String alias) {
    return $LoopSnoozesTable(attachedDatabase, alias);
  }
}

class LoopSnoozeRow extends DataClass implements Insertable<LoopSnoozeRow> {
  final String clusterKey;
  final DateTime snoozedUntil;
  final DateTime updatedAt;
  const LoopSnoozeRow({
    required this.clusterKey,
    required this.snoozedUntil,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cluster_key'] = Variable<String>(clusterKey);
    map['snoozed_until'] = Variable<DateTime>(snoozedUntil);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LoopSnoozesCompanion toCompanion(bool nullToAbsent) {
    return LoopSnoozesCompanion(
      clusterKey: Value(clusterKey),
      snoozedUntil: Value(snoozedUntil),
      updatedAt: Value(updatedAt),
    );
  }

  factory LoopSnoozeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LoopSnoozeRow(
      clusterKey: serializer.fromJson<String>(json['clusterKey']),
      snoozedUntil: serializer.fromJson<DateTime>(json['snoozedUntil']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clusterKey': serializer.toJson<String>(clusterKey),
      'snoozedUntil': serializer.toJson<DateTime>(snoozedUntil),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LoopSnoozeRow copyWith({
    String? clusterKey,
    DateTime? snoozedUntil,
    DateTime? updatedAt,
  }) => LoopSnoozeRow(
    clusterKey: clusterKey ?? this.clusterKey,
    snoozedUntil: snoozedUntil ?? this.snoozedUntil,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LoopSnoozeRow copyWithCompanion(LoopSnoozesCompanion data) {
    return LoopSnoozeRow(
      clusterKey: data.clusterKey.present
          ? data.clusterKey.value
          : this.clusterKey,
      snoozedUntil: data.snoozedUntil.present
          ? data.snoozedUntil.value
          : this.snoozedUntil,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LoopSnoozeRow(')
          ..write('clusterKey: $clusterKey, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(clusterKey, snoozedUntil, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LoopSnoozeRow &&
          other.clusterKey == this.clusterKey &&
          other.snoozedUntil == this.snoozedUntil &&
          other.updatedAt == this.updatedAt);
}

class LoopSnoozesCompanion extends UpdateCompanion<LoopSnoozeRow> {
  final Value<String> clusterKey;
  final Value<DateTime> snoozedUntil;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LoopSnoozesCompanion({
    this.clusterKey = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LoopSnoozesCompanion.insert({
    required String clusterKey,
    required DateTime snoozedUntil,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : clusterKey = Value(clusterKey),
       snoozedUntil = Value(snoozedUntil),
       updatedAt = Value(updatedAt);
  static Insertable<LoopSnoozeRow> custom({
    Expression<String>? clusterKey,
    Expression<DateTime>? snoozedUntil,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clusterKey != null) 'cluster_key': clusterKey,
      if (snoozedUntil != null) 'snoozed_until': snoozedUntil,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LoopSnoozesCompanion copyWith({
    Value<String>? clusterKey,
    Value<DateTime>? snoozedUntil,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LoopSnoozesCompanion(
      clusterKey: clusterKey ?? this.clusterKey,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clusterKey.present) {
      map['cluster_key'] = Variable<String>(clusterKey.value);
    }
    if (snoozedUntil.present) {
      map['snoozed_until'] = Variable<DateTime>(snoozedUntil.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoopSnoozesCompanion(')
          ..write('clusterKey: $clusterKey, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LookbackCheckInsTable extends LookbackCheckIns
    with TableInfo<$LookbackCheckInsTable, LookbackCheckInRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LookbackCheckInsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outcomeMeta = const VerificationMeta(
    'outcome',
  );
  @override
  late final GeneratedColumn<String> outcome = GeneratedColumn<String>(
    'outcome',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta(
    'checkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, targetId, outcome, checkedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lookback_check_ins';
  @override
  VerificationContext validateIntegrity(
    Insertable<LookbackCheckInRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('outcome')) {
      context.handle(
        _outcomeMeta,
        outcome.isAcceptableOrUnknown(data['outcome']!, _outcomeMeta),
      );
    } else if (isInserting) {
      context.missing(_outcomeMeta);
    }
    if (data.containsKey('checked_at')) {
      context.handle(
        _checkedAtMeta,
        checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_checkedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LookbackCheckInRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LookbackCheckInRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      outcome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome'],
      )!,
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      )!,
    );
  }

  @override
  $LookbackCheckInsTable createAlias(String alias) {
    return $LookbackCheckInsTable(attachedDatabase, alias);
  }
}

class LookbackCheckInRow extends DataClass
    implements Insertable<LookbackCheckInRow> {
  final String id;
  final String targetId;
  final String outcome;
  final DateTime checkedAt;
  const LookbackCheckInRow({
    required this.id,
    required this.targetId,
    required this.outcome,
    required this.checkedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['target_id'] = Variable<String>(targetId);
    map['outcome'] = Variable<String>(outcome);
    map['checked_at'] = Variable<DateTime>(checkedAt);
    return map;
  }

  LookbackCheckInsCompanion toCompanion(bool nullToAbsent) {
    return LookbackCheckInsCompanion(
      id: Value(id),
      targetId: Value(targetId),
      outcome: Value(outcome),
      checkedAt: Value(checkedAt),
    );
  }

  factory LookbackCheckInRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LookbackCheckInRow(
      id: serializer.fromJson<String>(json['id']),
      targetId: serializer.fromJson<String>(json['targetId']),
      outcome: serializer.fromJson<String>(json['outcome']),
      checkedAt: serializer.fromJson<DateTime>(json['checkedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'targetId': serializer.toJson<String>(targetId),
      'outcome': serializer.toJson<String>(outcome),
      'checkedAt': serializer.toJson<DateTime>(checkedAt),
    };
  }

  LookbackCheckInRow copyWith({
    String? id,
    String? targetId,
    String? outcome,
    DateTime? checkedAt,
  }) => LookbackCheckInRow(
    id: id ?? this.id,
    targetId: targetId ?? this.targetId,
    outcome: outcome ?? this.outcome,
    checkedAt: checkedAt ?? this.checkedAt,
  );
  LookbackCheckInRow copyWithCompanion(LookbackCheckInsCompanion data) {
    return LookbackCheckInRow(
      id: data.id.present ? data.id.value : this.id,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LookbackCheckInRow(')
          ..write('id: $id, ')
          ..write('targetId: $targetId, ')
          ..write('outcome: $outcome, ')
          ..write('checkedAt: $checkedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, targetId, outcome, checkedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LookbackCheckInRow &&
          other.id == this.id &&
          other.targetId == this.targetId &&
          other.outcome == this.outcome &&
          other.checkedAt == this.checkedAt);
}

class LookbackCheckInsCompanion extends UpdateCompanion<LookbackCheckInRow> {
  final Value<String> id;
  final Value<String> targetId;
  final Value<String> outcome;
  final Value<DateTime> checkedAt;
  final Value<int> rowid;
  const LookbackCheckInsCompanion({
    this.id = const Value.absent(),
    this.targetId = const Value.absent(),
    this.outcome = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LookbackCheckInsCompanion.insert({
    required String id,
    required String targetId,
    required String outcome,
    required DateTime checkedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       targetId = Value(targetId),
       outcome = Value(outcome),
       checkedAt = Value(checkedAt);
  static Insertable<LookbackCheckInRow> custom({
    Expression<String>? id,
    Expression<String>? targetId,
    Expression<String>? outcome,
    Expression<DateTime>? checkedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (targetId != null) 'target_id': targetId,
      if (outcome != null) 'outcome': outcome,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LookbackCheckInsCompanion copyWith({
    Value<String>? id,
    Value<String>? targetId,
    Value<String>? outcome,
    Value<DateTime>? checkedAt,
    Value<int>? rowid,
  }) {
    return LookbackCheckInsCompanion(
      id: id ?? this.id,
      targetId: targetId ?? this.targetId,
      outcome: outcome ?? this.outcome,
      checkedAt: checkedAt ?? this.checkedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(outcome.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LookbackCheckInsCompanion(')
          ..write('id: $id, ')
          ..write('targetId: $targetId, ')
          ..write('outcome: $outcome, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ThoughtsTable thoughts = $ThoughtsTable(this);
  late final $VentPulsesTable ventPulses = $VentPulsesTable(this);
  late final $SealedVentTextsTable sealedVentTexts = $SealedVentTextsTable(
    this,
  );
  late final $ThoughtDerivedTable thoughtDerived = $ThoughtDerivedTable(this);
  late final $ThoughtEmbeddingsTable thoughtEmbeddings =
      $ThoughtEmbeddingsTable(this);
  late final $EdgesTable edges = $EdgesTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $ClusterLabelsTable clusterLabels = $ClusterLabelsTable(this);
  late final $LoopSnoozesTable loopSnoozes = $LoopSnoozesTable(this);
  late final $LookbackCheckInsTable lookbackCheckIns = $LookbackCheckInsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    thoughts,
    ventPulses,
    sealedVentTexts,
    thoughtDerived,
    thoughtEmbeddings,
    edges,
    appSettings,
    clusterLabels,
    loopSnoozes,
    lookbackCheckIns,
  ];
}

typedef $$ThoughtsTableCreateCompanionBuilder = ThoughtsCompanion Function({
  required String id,
  Value<String?> content,
  Value<String?> contentHash,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<bool> isDeleted,
  required String source,
  Value<int?> temperature,
  Value<String> ventMode,
  Value<String?> emotion,
  Value<String?> emotionOrigin,
  Value<double?> emotionConfidence,
  Value<String?> inferredEmotion,
  Value<String?> inferredState,
  Value<String?> userEmotion,
  Value<String?> userState,
  Value<DateTime?> reviewedAt,
  Value<String> reviewStatus,
  Value<DateTime?> parkedUntil,
  Value<String> parkStatus,
  Value<int> rowid,
});
typedef $$ThoughtsTableUpdateCompanionBuilder = ThoughtsCompanion Function({
  Value<String> id,
  Value<String?> content,
  Value<String?> contentHash,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<bool> isDeleted,
  Value<String> source,
  Value<int?> temperature,
  Value<String> ventMode,
  Value<String?> emotion,
  Value<String?> emotionOrigin,
  Value<double?> emotionConfidence,
  Value<String?> inferredEmotion,
  Value<String?> inferredState,
  Value<String?> userEmotion,
  Value<String?> userState,
  Value<DateTime?> reviewedAt,
  Value<String> reviewStatus,
  Value<DateTime?> parkedUntil,
  Value<String> parkStatus,
  Value<int> rowid,
});

final class $$ThoughtsTableReferences
    extends BaseReferences<_$AppDatabase, $ThoughtsTable, ThoughtRow> {
  $$ThoughtsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$VentPulsesTable, List<VentPulseRow>>
  _ventPulsesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.ventPulses,
    aliasName: 'thoughts__id__vent_pulses__thought_id',
  );

  $$VentPulsesTableProcessedTableManager get ventPulsesRefs {
    final manager = $$VentPulsesTableTableManager(
      $_db,
      $_db.ventPulses,
    ).filter((f) => f.thoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ventPulsesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SealedVentTextsTable, List<SealedVentTextRow>>
  _sealedVentTextsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sealedVentTexts,
    aliasName: 'thoughts__id__sealed_vent_text__thought_id',
  );

  $$SealedVentTextsTableProcessedTableManager get sealedVentTextsRefs {
    final manager = $$SealedVentTextsTableTableManager(
      $_db,
      $_db.sealedVentTexts,
    ).filter((f) => f.thoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sealedVentTextsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ThoughtDerivedTable, List<ThoughtDerivedData>>
  _thoughtDerivedRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.thoughtDerived,
    aliasName: 'thoughts__id__thought_derived__thought_id',
  );

  $$ThoughtDerivedTableProcessedTableManager get thoughtDerivedRefs {
    final manager = $$ThoughtDerivedTableTableManager(
      $_db,
      $_db.thoughtDerived,
    ).filter((f) => f.thoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_thoughtDerivedRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ThoughtEmbeddingsTable, List<ThoughtEmbeddingRow>>
  _thoughtEmbeddingsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.thoughtEmbeddings,
        aliasName: 'thoughts__id__thought_embeddings__thought_id',
      );

  $$ThoughtEmbeddingsTableProcessedTableManager get thoughtEmbeddingsRefs {
    final manager = $$ThoughtEmbeddingsTableTableManager(
      $_db,
      $_db.thoughtEmbeddings,
    ).filter((f) => f.thoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _thoughtEmbeddingsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$EdgesTable, List<EdgeRow>> _outgoingEdgesTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.edges,
    aliasName: 'thoughts__id__edges__from_thought_id',
  );

  $$EdgesTableProcessedTableManager get outgoingEdges {
    final manager = $$EdgesTableTableManager(
      $_db,
      $_db.edges,
    ).filter((f) => f.fromThoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_outgoingEdgesTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$EdgesTable, List<EdgeRow>> _incomingEdgesTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.edges,
    aliasName: 'thoughts__id__edges__to_thought_id',
  );

  $$EdgesTableProcessedTableManager get incomingEdges {
    final manager = $$EdgesTableTableManager(
      $_db,
      $_db.edges,
    ).filter((f) => f.toThoughtId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_incomingEdgesTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ThoughtsTableFilterComposer
    extends Composer<_$AppDatabase, $ThoughtsTable> {
  $$ThoughtsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ventMode => $composableBuilder(
    column: $table.ventMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emotion => $composableBuilder(
    column: $table.emotion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emotionOrigin => $composableBuilder(
    column: $table.emotionOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get emotionConfidence => $composableBuilder(
    column: $table.emotionConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inferredEmotion => $composableBuilder(
    column: $table.inferredEmotion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inferredState => $composableBuilder(
    column: $table.inferredState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userEmotion => $composableBuilder(
    column: $table.userEmotion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userState => $composableBuilder(
    column: $table.userState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get parkedUntil => $composableBuilder(
    column: $table.parkedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parkStatus => $composableBuilder(
    column: $table.parkStatus,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> ventPulsesRefs(
    Expression<bool> Function($$VentPulsesTableFilterComposer f) f,
  ) {
    final $$VentPulsesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ventPulses,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VentPulsesTableFilterComposer(
            $db: $db,
            $table: $db.ventPulses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sealedVentTextsRefs(
    Expression<bool> Function($$SealedVentTextsTableFilterComposer f) f,
  ) {
    final $$SealedVentTextsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sealedVentTexts,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SealedVentTextsTableFilterComposer(
            $db: $db,
            $table: $db.sealedVentTexts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> thoughtDerivedRefs(
    Expression<bool> Function($$ThoughtDerivedTableFilterComposer f) f,
  ) {
    final $$ThoughtDerivedTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.thoughtDerived,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtDerivedTableFilterComposer(
            $db: $db,
            $table: $db.thoughtDerived,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> thoughtEmbeddingsRefs(
    Expression<bool> Function($$ThoughtEmbeddingsTableFilterComposer f) f,
  ) {
    final $$ThoughtEmbeddingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.thoughtEmbeddings,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtEmbeddingsTableFilterComposer(
            $db: $db,
            $table: $db.thoughtEmbeddings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outgoingEdges(
    Expression<bool> Function($$EdgesTableFilterComposer f) f,
  ) {
    final $$EdgesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.edges,
      getReferencedColumn: (t) => t.fromThoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EdgesTableFilterComposer(
            $db: $db,
            $table: $db.edges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> incomingEdges(
    Expression<bool> Function($$EdgesTableFilterComposer f) f,
  ) {
    final $$EdgesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.edges,
      getReferencedColumn: (t) => t.toThoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EdgesTableFilterComposer(
            $db: $db,
            $table: $db.edges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ThoughtsTableOrderingComposer
    extends Composer<_$AppDatabase, $ThoughtsTable> {
  $$ThoughtsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ventMode => $composableBuilder(
    column: $table.ventMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emotion => $composableBuilder(
    column: $table.emotion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emotionOrigin => $composableBuilder(
    column: $table.emotionOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get emotionConfidence => $composableBuilder(
    column: $table.emotionConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inferredEmotion => $composableBuilder(
    column: $table.inferredEmotion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inferredState => $composableBuilder(
    column: $table.inferredState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userEmotion => $composableBuilder(
    column: $table.userEmotion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userState => $composableBuilder(
    column: $table.userState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get parkedUntil => $composableBuilder(
    column: $table.parkedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parkStatus => $composableBuilder(
    column: $table.parkStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ThoughtsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ThoughtsTable> {
  $$ThoughtsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ventMode =>
      $composableBuilder(column: $table.ventMode, builder: (column) => column);

  GeneratedColumn<String> get emotion =>
      $composableBuilder(column: $table.emotion, builder: (column) => column);

  GeneratedColumn<String> get emotionOrigin => $composableBuilder(
    column: $table.emotionOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<double> get emotionConfidence => $composableBuilder(
    column: $table.emotionConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inferredEmotion => $composableBuilder(
    column: $table.inferredEmotion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inferredState => $composableBuilder(
    column: $table.inferredState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userEmotion => $composableBuilder(
    column: $table.userEmotion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userState =>
      $composableBuilder(column: $table.userState, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewStatus => $composableBuilder(
    column: $table.reviewStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get parkedUntil => $composableBuilder(
    column: $table.parkedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parkStatus => $composableBuilder(
    column: $table.parkStatus,
    builder: (column) => column,
  );

  Expression<T> ventPulsesRefs<T extends Object>(
    Expression<T> Function($$VentPulsesTableAnnotationComposer a) f,
  ) {
    final $$VentPulsesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ventPulses,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VentPulsesTableAnnotationComposer(
            $db: $db,
            $table: $db.ventPulses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sealedVentTextsRefs<T extends Object>(
    Expression<T> Function($$SealedVentTextsTableAnnotationComposer a) f,
  ) {
    final $$SealedVentTextsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sealedVentTexts,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SealedVentTextsTableAnnotationComposer(
            $db: $db,
            $table: $db.sealedVentTexts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> thoughtDerivedRefs<T extends Object>(
    Expression<T> Function($$ThoughtDerivedTableAnnotationComposer a) f,
  ) {
    final $$ThoughtDerivedTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.thoughtDerived,
      getReferencedColumn: (t) => t.thoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtDerivedTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughtDerived,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> thoughtEmbeddingsRefs<T extends Object>(
    Expression<T> Function($$ThoughtEmbeddingsTableAnnotationComposer a) f,
  ) {
    final $$ThoughtEmbeddingsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.thoughtEmbeddings,
          getReferencedColumn: (t) => t.thoughtId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ThoughtEmbeddingsTableAnnotationComposer(
                $db: $db,
                $table: $db.thoughtEmbeddings,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> outgoingEdges<T extends Object>(
    Expression<T> Function($$EdgesTableAnnotationComposer a) f,
  ) {
    final $$EdgesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.edges,
      getReferencedColumn: (t) => t.fromThoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EdgesTableAnnotationComposer(
            $db: $db,
            $table: $db.edges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> incomingEdges<T extends Object>(
    Expression<T> Function($$EdgesTableAnnotationComposer a) f,
  ) {
    final $$EdgesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.edges,
      getReferencedColumn: (t) => t.toThoughtId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EdgesTableAnnotationComposer(
            $db: $db,
            $table: $db.edges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ThoughtsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ThoughtsTable,
          ThoughtRow,
          $$ThoughtsTableFilterComposer,
          $$ThoughtsTableOrderingComposer,
          $$ThoughtsTableAnnotationComposer,
          $$ThoughtsTableCreateCompanionBuilder,
          $$ThoughtsTableUpdateCompanionBuilder,
          (ThoughtRow, $$ThoughtsTableReferences),
          ThoughtRow,
          PrefetchHooks Function({
            bool ventPulsesRefs,
            bool sealedVentTextsRefs,
            bool thoughtDerivedRefs,
            bool thoughtEmbeddingsRefs,
            bool outgoingEdges,
            bool incomingEdges,
          })
        > {
  $$ThoughtsTableTableManager(_$AppDatabase db, $ThoughtsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThoughtsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThoughtsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThoughtsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> content = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int?> temperature = const Value.absent(),
                Value<String> ventMode = const Value.absent(),
                Value<String?> emotion = const Value.absent(),
                Value<String?> emotionOrigin = const Value.absent(),
                Value<double?> emotionConfidence = const Value.absent(),
                Value<String?> inferredEmotion = const Value.absent(),
                Value<String?> inferredState = const Value.absent(),
                Value<String?> userEmotion = const Value.absent(),
                Value<String?> userState = const Value.absent(),
                Value<DateTime?> reviewedAt = const Value.absent(),
                Value<String> reviewStatus = const Value.absent(),
                Value<DateTime?> parkedUntil = const Value.absent(),
                Value<String> parkStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThoughtsCompanion(
                id: id,
                content: content,
                contentHash: contentHash,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                source: source,
                temperature: temperature,
                ventMode: ventMode,
                emotion: emotion,
                emotionOrigin: emotionOrigin,
                emotionConfidence: emotionConfidence,
                inferredEmotion: inferredEmotion,
                inferredState: inferredState,
                userEmotion: userEmotion,
                userState: userState,
                reviewedAt: reviewedAt,
                reviewStatus: reviewStatus,
                parkedUntil: parkedUntil,
                parkStatus: parkStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> content = const Value.absent(),
                Value<String?> contentHash = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<bool> isDeleted = const Value.absent(),
                required String source,
                Value<int?> temperature = const Value.absent(),
                Value<String> ventMode = const Value.absent(),
                Value<String?> emotion = const Value.absent(),
                Value<String?> emotionOrigin = const Value.absent(),
                Value<double?> emotionConfidence = const Value.absent(),
                Value<String?> inferredEmotion = const Value.absent(),
                Value<String?> inferredState = const Value.absent(),
                Value<String?> userEmotion = const Value.absent(),
                Value<String?> userState = const Value.absent(),
                Value<DateTime?> reviewedAt = const Value.absent(),
                Value<String> reviewStatus = const Value.absent(),
                Value<DateTime?> parkedUntil = const Value.absent(),
                Value<String> parkStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThoughtsCompanion.insert(
                id: id,
                content: content,
                contentHash: contentHash,
                createdAt: createdAt,
                updatedAt: updatedAt,
                isDeleted: isDeleted,
                source: source,
                temperature: temperature,
                ventMode: ventMode,
                emotion: emotion,
                emotionOrigin: emotionOrigin,
                emotionConfidence: emotionConfidence,
                inferredEmotion: inferredEmotion,
                inferredState: inferredState,
                userEmotion: userEmotion,
                userState: userState,
                reviewedAt: reviewedAt,
                reviewStatus: reviewStatus,
                parkedUntil: parkedUntil,
                parkStatus: parkStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThoughtsTable, ThoughtRow>(table),
                  $$ThoughtsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                ventPulsesRefs = false,
                sealedVentTextsRefs = false,
                thoughtDerivedRefs = false,
                thoughtEmbeddingsRefs = false,
                outgoingEdges = false,
                incomingEdges = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ventPulsesRefs) db.ventPulses,
                    if (sealedVentTextsRefs) db.sealedVentTexts,
                    if (thoughtDerivedRefs) db.thoughtDerived,
                    if (thoughtEmbeddingsRefs) db.thoughtEmbeddings,
                    if (outgoingEdges) db.edges,
                    if (incomingEdges) db.edges,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ventPulsesRefs)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          VentPulseRow,
                          $VentPulsesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._ventPulsesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).ventPulsesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'thought_id',
                          typedResults: items,
                        ),
                      if (sealedVentTextsRefs)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          SealedVentTextRow,
                          $SealedVentTextsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._sealedVentTextsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).sealedVentTextsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'thought_id',
                          typedResults: items,
                        ),
                      if (thoughtDerivedRefs)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          ThoughtDerivedData,
                          $ThoughtDerivedTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._thoughtDerivedRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).thoughtDerivedRefs,
                          currentColumn: 'id',
                          referencedColumn: 'thought_id',
                          typedResults: items,
                        ),
                      if (thoughtEmbeddingsRefs)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          ThoughtEmbeddingRow,
                          $ThoughtEmbeddingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._thoughtEmbeddingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).thoughtEmbeddingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'thought_id',
                          typedResults: items,
                        ),
                      if (outgoingEdges)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          EdgeRow,
                          $EdgesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._outgoingEdgesTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).outgoingEdges,
                          currentColumn: 'id',
                          referencedColumn: 'from_thought_id',
                          typedResults: items,
                        ),
                      if (incomingEdges)
                        await $_getPrefetchedDataByColumns<
                          ThoughtRow,
                          $ThoughtsTable,
                          EdgeRow,
                          $EdgesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ThoughtsTableReferences
                              ._incomingEdgesTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ThoughtsTableReferences(
                                db,
                                table,
                                p0,
                              ).incomingEdges,
                          currentColumn: 'id',
                          referencedColumn: 'to_thought_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ThoughtsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ThoughtsTable,
      ThoughtRow,
      $$ThoughtsTableFilterComposer,
      $$ThoughtsTableOrderingComposer,
      $$ThoughtsTableAnnotationComposer,
      $$ThoughtsTableCreateCompanionBuilder,
      $$ThoughtsTableUpdateCompanionBuilder,
      (ThoughtRow, $$ThoughtsTableReferences),
      ThoughtRow,
      PrefetchHooks Function({
        bool ventPulsesRefs,
        bool sealedVentTextsRefs,
        bool thoughtDerivedRefs,
        bool thoughtEmbeddingsRefs,
        bool outgoingEdges,
        bool incomingEdges,
      })
    >;
typedef $$VentPulsesTableCreateCompanionBuilder = VentPulsesCompanion Function({
  required String thoughtId,
  required DateTime pulseAt,
  required String emotion,
  required double intensityBoost,
  Value<int> rowid,
});
typedef $$VentPulsesTableUpdateCompanionBuilder = VentPulsesCompanion Function({
  Value<String> thoughtId,
  Value<DateTime> pulseAt,
  Value<String> emotion,
  Value<double> intensityBoost,
  Value<int> rowid,
});

final class $$VentPulsesTableReferences
    extends BaseReferences<_$AppDatabase, $VentPulsesTable, VentPulseRow> {
  $$VentPulsesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ThoughtsTable _thoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('vent_pulses__thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get thoughtId {
    final $_column = $_itemColumn<String>('thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_thoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$VentPulsesTableFilterComposer
    extends Composer<_$AppDatabase, $VentPulsesTable> {
  $$VentPulsesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get pulseAt => $composableBuilder(
    column: $table.pulseAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emotion => $composableBuilder(
    column: $table.emotion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get intensityBoost => $composableBuilder(
    column: $table.intensityBoost,
    builder: (column) => ColumnFilters(column),
  );

  $$ThoughtsTableFilterComposer get thoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VentPulsesTableOrderingComposer
    extends Composer<_$AppDatabase, $VentPulsesTable> {
  $$VentPulsesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get pulseAt => $composableBuilder(
    column: $table.pulseAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emotion => $composableBuilder(
    column: $table.emotion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get intensityBoost => $composableBuilder(
    column: $table.intensityBoost,
    builder: (column) => ColumnOrderings(column),
  );

  $$ThoughtsTableOrderingComposer get thoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VentPulsesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VentPulsesTable> {
  $$VentPulsesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get pulseAt =>
      $composableBuilder(column: $table.pulseAt, builder: (column) => column);

  GeneratedColumn<String> get emotion =>
      $composableBuilder(column: $table.emotion, builder: (column) => column);

  GeneratedColumn<double> get intensityBoost => $composableBuilder(
    column: $table.intensityBoost,
    builder: (column) => column,
  );

  $$ThoughtsTableAnnotationComposer get thoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VentPulsesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VentPulsesTable,
          VentPulseRow,
          $$VentPulsesTableFilterComposer,
          $$VentPulsesTableOrderingComposer,
          $$VentPulsesTableAnnotationComposer,
          $$VentPulsesTableCreateCompanionBuilder,
          $$VentPulsesTableUpdateCompanionBuilder,
          (VentPulseRow, $$VentPulsesTableReferences),
          VentPulseRow,
          PrefetchHooks Function({bool thoughtId})
        > {
  $$VentPulsesTableTableManager(_$AppDatabase db, $VentPulsesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VentPulsesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VentPulsesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VentPulsesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> thoughtId = const Value.absent(),
                Value<DateTime> pulseAt = const Value.absent(),
                Value<String> emotion = const Value.absent(),
                Value<double> intensityBoost = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VentPulsesCompanion(
                thoughtId: thoughtId,
                pulseAt: pulseAt,
                emotion: emotion,
                intensityBoost: intensityBoost,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String thoughtId,
                required DateTime pulseAt,
                required String emotion,
                required double intensityBoost,
                Value<int> rowid = const Value.absent(),
              }) => VentPulsesCompanion.insert(
                thoughtId: thoughtId,
                pulseAt: pulseAt,
                emotion: emotion,
                intensityBoost: intensityBoost,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VentPulsesTable, VentPulseRow>(table),
                  $$VentPulsesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({thoughtId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (thoughtId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.thoughtId,
                        referencedTable: $$VentPulsesTableReferences
                            ._thoughtIdTable(db),
                        referencedColumn: $$VentPulsesTableReferences
                            ._thoughtIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$VentPulsesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VentPulsesTable,
      VentPulseRow,
      $$VentPulsesTableFilterComposer,
      $$VentPulsesTableOrderingComposer,
      $$VentPulsesTableAnnotationComposer,
      $$VentPulsesTableCreateCompanionBuilder,
      $$VentPulsesTableUpdateCompanionBuilder,
      (VentPulseRow, $$VentPulsesTableReferences),
      VentPulseRow,
      PrefetchHooks Function({bool thoughtId})
    >;
typedef $$SealedVentTextsTableCreateCompanionBuilder =
    SealedVentTextsCompanion Function({
      required String thoughtId,
      required String sealedContent,
      required String contentHash,
      required DateTime sealedAt,
      Value<int> rowid,
    });
typedef $$SealedVentTextsTableUpdateCompanionBuilder =
    SealedVentTextsCompanion Function({
      Value<String> thoughtId,
      Value<String> sealedContent,
      Value<String> contentHash,
      Value<DateTime> sealedAt,
      Value<int> rowid,
    });

final class $$SealedVentTextsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SealedVentTextsTable,
          SealedVentTextRow
        > {
  $$SealedVentTextsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ThoughtsTable _thoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('sealed_vent_text__thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get thoughtId {
    final $_column = $_itemColumn<String>('thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_thoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SealedVentTextsTableFilterComposer
    extends Composer<_$AppDatabase, $SealedVentTextsTable> {
  $$SealedVentTextsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sealedContent => $composableBuilder(
    column: $table.sealedContent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sealedAt => $composableBuilder(
    column: $table.sealedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ThoughtsTableFilterComposer get thoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SealedVentTextsTableOrderingComposer
    extends Composer<_$AppDatabase, $SealedVentTextsTable> {
  $$SealedVentTextsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sealedContent => $composableBuilder(
    column: $table.sealedContent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sealedAt => $composableBuilder(
    column: $table.sealedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ThoughtsTableOrderingComposer get thoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SealedVentTextsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SealedVentTextsTable> {
  $$SealedVentTextsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sealedContent => $composableBuilder(
    column: $table.sealedContent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get sealedAt =>
      $composableBuilder(column: $table.sealedAt, builder: (column) => column);

  $$ThoughtsTableAnnotationComposer get thoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SealedVentTextsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SealedVentTextsTable,
          SealedVentTextRow,
          $$SealedVentTextsTableFilterComposer,
          $$SealedVentTextsTableOrderingComposer,
          $$SealedVentTextsTableAnnotationComposer,
          $$SealedVentTextsTableCreateCompanionBuilder,
          $$SealedVentTextsTableUpdateCompanionBuilder,
          (SealedVentTextRow, $$SealedVentTextsTableReferences),
          SealedVentTextRow,
          PrefetchHooks Function({bool thoughtId})
        > {
  $$SealedVentTextsTableTableManager(
    _$AppDatabase db,
    $SealedVentTextsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SealedVentTextsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SealedVentTextsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SealedVentTextsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> thoughtId = const Value.absent(),
                Value<String> sealedContent = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<DateTime> sealedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SealedVentTextsCompanion(
                thoughtId: thoughtId,
                sealedContent: sealedContent,
                contentHash: contentHash,
                sealedAt: sealedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String thoughtId,
                required String sealedContent,
                required String contentHash,
                required DateTime sealedAt,
                Value<int> rowid = const Value.absent(),
              }) => SealedVentTextsCompanion.insert(
                thoughtId: thoughtId,
                sealedContent: sealedContent,
                contentHash: contentHash,
                sealedAt: sealedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SealedVentTextsTable, SealedVentTextRow>(table),
                  $$SealedVentTextsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({thoughtId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (thoughtId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.thoughtId,
                        referencedTable: $$SealedVentTextsTableReferences
                            ._thoughtIdTable(db),
                        referencedColumn: $$SealedVentTextsTableReferences
                            ._thoughtIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SealedVentTextsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SealedVentTextsTable,
      SealedVentTextRow,
      $$SealedVentTextsTableFilterComposer,
      $$SealedVentTextsTableOrderingComposer,
      $$SealedVentTextsTableAnnotationComposer,
      $$SealedVentTextsTableCreateCompanionBuilder,
      $$SealedVentTextsTableUpdateCompanionBuilder,
      (SealedVentTextRow, $$SealedVentTextsTableReferences),
      SealedVentTextRow,
      PrefetchHooks Function({bool thoughtId})
    >;
typedef $$ThoughtDerivedTableCreateCompanionBuilder =
    ThoughtDerivedCompanion Function({
      required String thoughtId,
      required String state,
      required String stateOrigin,
      Value<double?> stateConfidence,
      Value<double?> inferredTemperature,
      required String inferenceVersion,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ThoughtDerivedTableUpdateCompanionBuilder =
    ThoughtDerivedCompanion Function({
      Value<String> thoughtId,
      Value<String> state,
      Value<String> stateOrigin,
      Value<double?> stateConfidence,
      Value<double?> inferredTemperature,
      Value<String> inferenceVersion,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ThoughtDerivedTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ThoughtDerivedTable,
          ThoughtDerivedData
        > {
  $$ThoughtDerivedTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ThoughtsTable _thoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('thought_derived__thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get thoughtId {
    final $_column = $_itemColumn<String>('thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_thoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ThoughtDerivedTableFilterComposer
    extends Composer<_$AppDatabase, $ThoughtDerivedTable> {
  $$ThoughtDerivedTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stateOrigin => $composableBuilder(
    column: $table.stateOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stateConfidence => $composableBuilder(
    column: $table.stateConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get inferredTemperature => $composableBuilder(
    column: $table.inferredTemperature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ThoughtsTableFilterComposer get thoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtDerivedTableOrderingComposer
    extends Composer<_$AppDatabase, $ThoughtDerivedTable> {
  $$ThoughtDerivedTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stateOrigin => $composableBuilder(
    column: $table.stateOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stateConfidence => $composableBuilder(
    column: $table.stateConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get inferredTemperature => $composableBuilder(
    column: $table.inferredTemperature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ThoughtsTableOrderingComposer get thoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtDerivedTableAnnotationComposer
    extends Composer<_$AppDatabase, $ThoughtDerivedTable> {
  $$ThoughtDerivedTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get stateOrigin => $composableBuilder(
    column: $table.stateOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<double> get stateConfidence => $composableBuilder(
    column: $table.stateConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<double> get inferredTemperature => $composableBuilder(
    column: $table.inferredTemperature,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ThoughtsTableAnnotationComposer get thoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtDerivedTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ThoughtDerivedTable,
          ThoughtDerivedData,
          $$ThoughtDerivedTableFilterComposer,
          $$ThoughtDerivedTableOrderingComposer,
          $$ThoughtDerivedTableAnnotationComposer,
          $$ThoughtDerivedTableCreateCompanionBuilder,
          $$ThoughtDerivedTableUpdateCompanionBuilder,
          (ThoughtDerivedData, $$ThoughtDerivedTableReferences),
          ThoughtDerivedData,
          PrefetchHooks Function({bool thoughtId})
        > {
  $$ThoughtDerivedTableTableManager(
    _$AppDatabase db,
    $ThoughtDerivedTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThoughtDerivedTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThoughtDerivedTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThoughtDerivedTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> thoughtId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> stateOrigin = const Value.absent(),
                Value<double?> stateConfidence = const Value.absent(),
                Value<double?> inferredTemperature = const Value.absent(),
                Value<String> inferenceVersion = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThoughtDerivedCompanion(
                thoughtId: thoughtId,
                state: state,
                stateOrigin: stateOrigin,
                stateConfidence: stateConfidence,
                inferredTemperature: inferredTemperature,
                inferenceVersion: inferenceVersion,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String thoughtId,
                required String state,
                required String stateOrigin,
                Value<double?> stateConfidence = const Value.absent(),
                Value<double?> inferredTemperature = const Value.absent(),
                required String inferenceVersion,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ThoughtDerivedCompanion.insert(
                thoughtId: thoughtId,
                state: state,
                stateOrigin: stateOrigin,
                stateConfidence: stateConfidence,
                inferredTemperature: inferredTemperature,
                inferenceVersion: inferenceVersion,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThoughtDerivedTable, ThoughtDerivedData>(table),
                  $$ThoughtDerivedTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({thoughtId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (thoughtId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.thoughtId,
                        referencedTable: $$ThoughtDerivedTableReferences
                            ._thoughtIdTable(db),
                        referencedColumn: $$ThoughtDerivedTableReferences
                            ._thoughtIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ThoughtDerivedTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ThoughtDerivedTable,
      ThoughtDerivedData,
      $$ThoughtDerivedTableFilterComposer,
      $$ThoughtDerivedTableOrderingComposer,
      $$ThoughtDerivedTableAnnotationComposer,
      $$ThoughtDerivedTableCreateCompanionBuilder,
      $$ThoughtDerivedTableUpdateCompanionBuilder,
      (ThoughtDerivedData, $$ThoughtDerivedTableReferences),
      ThoughtDerivedData,
      PrefetchHooks Function({bool thoughtId})
    >;
typedef $$ThoughtEmbeddingsTableCreateCompanionBuilder =
    ThoughtEmbeddingsCompanion Function({
      required String thoughtId,
      required String modelName,
      required String embeddingVersion,
      required int dimensions,
      required Uint8List vector,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$ThoughtEmbeddingsTableUpdateCompanionBuilder =
    ThoughtEmbeddingsCompanion Function({
      Value<String> thoughtId,
      Value<String> modelName,
      Value<String> embeddingVersion,
      Value<int> dimensions,
      Value<Uint8List> vector,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$ThoughtEmbeddingsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ThoughtEmbeddingsTable,
          ThoughtEmbeddingRow
        > {
  $$ThoughtEmbeddingsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ThoughtsTable _thoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('thought_embeddings__thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get thoughtId {
    final $_column = $_itemColumn<String>('thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_thoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ThoughtEmbeddingsTableFilterComposer
    extends Composer<_$AppDatabase, $ThoughtEmbeddingsTable> {
  $$ThoughtEmbeddingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get embeddingVersion => $composableBuilder(
    column: $table.embeddingVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dimensions => $composableBuilder(
    column: $table.dimensions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ThoughtsTableFilterComposer get thoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtEmbeddingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ThoughtEmbeddingsTable> {
  $$ThoughtEmbeddingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get embeddingVersion => $composableBuilder(
    column: $table.embeddingVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dimensions => $composableBuilder(
    column: $table.dimensions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ThoughtsTableOrderingComposer get thoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtEmbeddingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ThoughtEmbeddingsTable> {
  $$ThoughtEmbeddingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get modelName =>
      $composableBuilder(column: $table.modelName, builder: (column) => column);

  GeneratedColumn<String> get embeddingVersion => $composableBuilder(
    column: $table.embeddingVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dimensions => $composableBuilder(
    column: $table.dimensions,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get vector =>
      $composableBuilder(column: $table.vector, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ThoughtsTableAnnotationComposer get thoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.thoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThoughtEmbeddingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ThoughtEmbeddingsTable,
          ThoughtEmbeddingRow,
          $$ThoughtEmbeddingsTableFilterComposer,
          $$ThoughtEmbeddingsTableOrderingComposer,
          $$ThoughtEmbeddingsTableAnnotationComposer,
          $$ThoughtEmbeddingsTableCreateCompanionBuilder,
          $$ThoughtEmbeddingsTableUpdateCompanionBuilder,
          (ThoughtEmbeddingRow, $$ThoughtEmbeddingsTableReferences),
          ThoughtEmbeddingRow,
          PrefetchHooks Function({bool thoughtId})
        > {
  $$ThoughtEmbeddingsTableTableManager(
    _$AppDatabase db,
    $ThoughtEmbeddingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ThoughtEmbeddingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ThoughtEmbeddingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThoughtEmbeddingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> thoughtId = const Value.absent(),
                Value<String> modelName = const Value.absent(),
                Value<String> embeddingVersion = const Value.absent(),
                Value<int> dimensions = const Value.absent(),
                Value<Uint8List> vector = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThoughtEmbeddingsCompanion(
                thoughtId: thoughtId,
                modelName: modelName,
                embeddingVersion: embeddingVersion,
                dimensions: dimensions,
                vector: vector,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String thoughtId,
                required String modelName,
                required String embeddingVersion,
                required int dimensions,
                required Uint8List vector,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ThoughtEmbeddingsCompanion.insert(
                thoughtId: thoughtId,
                modelName: modelName,
                embeddingVersion: embeddingVersion,
                dimensions: dimensions,
                vector: vector,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThoughtEmbeddingsTable, ThoughtEmbeddingRow>(
                    table,
                  ),
                  $$ThoughtEmbeddingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({thoughtId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (thoughtId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.thoughtId,
                        referencedTable: $$ThoughtEmbeddingsTableReferences
                            ._thoughtIdTable(db),
                        referencedColumn: $$ThoughtEmbeddingsTableReferences
                            ._thoughtIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ThoughtEmbeddingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ThoughtEmbeddingsTable,
      ThoughtEmbeddingRow,
      $$ThoughtEmbeddingsTableFilterComposer,
      $$ThoughtEmbeddingsTableOrderingComposer,
      $$ThoughtEmbeddingsTableAnnotationComposer,
      $$ThoughtEmbeddingsTableCreateCompanionBuilder,
      $$ThoughtEmbeddingsTableUpdateCompanionBuilder,
      (ThoughtEmbeddingRow, $$ThoughtEmbeddingsTableReferences),
      ThoughtEmbeddingRow,
      PrefetchHooks Function({bool thoughtId})
    >;
typedef $$EdgesTableCreateCompanionBuilder = EdgesCompanion Function({
  required String id,
  required String fromThoughtId,
  required String toThoughtId,
  required String kind,
  required String status,
  required String method,
  required double confidence,
  required String inferenceVersion,
  required String reason,
  required String evidenceJson,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<DateTime?> decidedAt,
  Value<bool> isDeleted,
  Value<int> rowid,
});
typedef $$EdgesTableUpdateCompanionBuilder = EdgesCompanion Function({
  Value<String> id,
  Value<String> fromThoughtId,
  Value<String> toThoughtId,
  Value<String> kind,
  Value<String> status,
  Value<String> method,
  Value<double> confidence,
  Value<String> inferenceVersion,
  Value<String> reason,
  Value<String> evidenceJson,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<DateTime?> decidedAt,
  Value<bool> isDeleted,
  Value<int> rowid,
});

final class $$EdgesTableReferences
    extends BaseReferences<_$AppDatabase, $EdgesTable, EdgeRow> {
  $$EdgesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ThoughtsTable _fromThoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('edges__from_thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get fromThoughtId {
    final $_column = $_itemColumn<String>('from_thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fromThoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ThoughtsTable _toThoughtIdTable(_$AppDatabase db) =>
      db.thoughts.createAlias('edges__to_thought_id__thoughts__id');

  $$ThoughtsTableProcessedTableManager get toThoughtId {
    final $_column = $_itemColumn<String>('to_thought_id')!;

    final manager = $$ThoughtsTableTableManager(
      $_db,
      $_db.thoughts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_toThoughtIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$EdgesTableFilterComposer extends Composer<_$AppDatabase, $EdgesTable> {
  $$EdgesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  $$ThoughtsTableFilterComposer get fromThoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ThoughtsTableFilterComposer get toThoughtId {
    final $$ThoughtsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableFilterComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EdgesTableOrderingComposer
    extends Composer<_$AppDatabase, $EdgesTable> {
  $$EdgesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get decidedAt => $composableBuilder(
    column: $table.decidedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  $$ThoughtsTableOrderingComposer get fromThoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ThoughtsTableOrderingComposer get toThoughtId {
    final $$ThoughtsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableOrderingComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EdgesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EdgesTable> {
  $$EdgesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inferenceVersion => $composableBuilder(
    column: $table.inferenceVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get decidedAt =>
      $composableBuilder(column: $table.decidedAt, builder: (column) => column);

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  $$ThoughtsTableAnnotationComposer get fromThoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fromThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ThoughtsTableAnnotationComposer get toThoughtId {
    final $$ThoughtsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.toThoughtId,
      referencedTable: $db.thoughts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ThoughtsTableAnnotationComposer(
            $db: $db,
            $table: $db.thoughts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EdgesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EdgesTable,
          EdgeRow,
          $$EdgesTableFilterComposer,
          $$EdgesTableOrderingComposer,
          $$EdgesTableAnnotationComposer,
          $$EdgesTableCreateCompanionBuilder,
          $$EdgesTableUpdateCompanionBuilder,
          (EdgeRow, $$EdgesTableReferences),
          EdgeRow,
          PrefetchHooks Function({bool fromThoughtId, bool toThoughtId})
        > {
  $$EdgesTableTableManager(_$AppDatabase db, $EdgesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EdgesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EdgesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EdgesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fromThoughtId = const Value.absent(),
                Value<String> toThoughtId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String> inferenceVersion = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> evidenceJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> decidedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EdgesCompanion(
                id: id,
                fromThoughtId: fromThoughtId,
                toThoughtId: toThoughtId,
                kind: kind,
                status: status,
                method: method,
                confidence: confidence,
                inferenceVersion: inferenceVersion,
                reason: reason,
                evidenceJson: evidenceJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                decidedAt: decidedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fromThoughtId,
                required String toThoughtId,
                required String kind,
                required String status,
                required String method,
                required double confidence,
                required String inferenceVersion,
                required String reason,
                required String evidenceJson,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> decidedAt = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EdgesCompanion.insert(
                id: id,
                fromThoughtId: fromThoughtId,
                toThoughtId: toThoughtId,
                kind: kind,
                status: status,
                method: method,
                confidence: confidence,
                inferenceVersion: inferenceVersion,
                reason: reason,
                evidenceJson: evidenceJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                decidedAt: decidedAt,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EdgesTable, EdgeRow>(table),
                  $$EdgesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({fromThoughtId = false, toThoughtId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (fromThoughtId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fromThoughtId,
                            referencedTable: $$EdgesTableReferences
                                ._fromThoughtIdTable(db),
                            referencedColumn: $$EdgesTableReferences
                                ._fromThoughtIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (toThoughtId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.toThoughtId,
                            referencedTable: $$EdgesTableReferences
                                ._toThoughtIdTable(db),
                            referencedColumn: $$EdgesTableReferences
                                ._toThoughtIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$EdgesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EdgesTable,
      EdgeRow,
      $$EdgesTableFilterComposer,
      $$EdgesTableOrderingComposer,
      $$EdgesTableAnnotationComposer,
      $$EdgesTableCreateCompanionBuilder,
      $$EdgesTableUpdateCompanionBuilder,
      (EdgeRow, $$EdgesTableReferences),
      EdgeRow,
      PrefetchHooks Function({bool fromThoughtId, bool toThoughtId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSettingRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
          ),
          AppSettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTable,
                    AppSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSettingRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
      ),
      AppSettingRow,
      PrefetchHooks Function()
    >;
typedef $$ClusterLabelsTableCreateCompanionBuilder =
    ClusterLabelsCompanion Function({
      required String clusterId,
      required String label,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ClusterLabelsTableUpdateCompanionBuilder =
    ClusterLabelsCompanion Function({
      Value<String> clusterId,
      Value<String> label,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ClusterLabelsTableFilterComposer
    extends Composer<_$AppDatabase, $ClusterLabelsTable> {
  $$ClusterLabelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClusterLabelsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClusterLabelsTable> {
  $$ClusterLabelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clusterId => $composableBuilder(
    column: $table.clusterId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClusterLabelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClusterLabelsTable> {
  $$ClusterLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clusterId =>
      $composableBuilder(column: $table.clusterId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ClusterLabelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClusterLabelsTable,
          ClusterLabelRow,
          $$ClusterLabelsTableFilterComposer,
          $$ClusterLabelsTableOrderingComposer,
          $$ClusterLabelsTableAnnotationComposer,
          $$ClusterLabelsTableCreateCompanionBuilder,
          $$ClusterLabelsTableUpdateCompanionBuilder,
          (
            ClusterLabelRow,
            BaseReferences<_$AppDatabase, $ClusterLabelsTable, ClusterLabelRow>,
          ),
          ClusterLabelRow,
          PrefetchHooks Function()
        > {
  $$ClusterLabelsTableTableManager(_$AppDatabase db, $ClusterLabelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClusterLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClusterLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClusterLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clusterId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClusterLabelsCompanion(
                clusterId: clusterId,
                label: label,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clusterId,
                required String label,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ClusterLabelsCompanion.insert(
                clusterId: clusterId,
                label: label,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClusterLabelsTable, ClusterLabelRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ClusterLabelsTable,
                    ClusterLabelRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClusterLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClusterLabelsTable,
      ClusterLabelRow,
      $$ClusterLabelsTableFilterComposer,
      $$ClusterLabelsTableOrderingComposer,
      $$ClusterLabelsTableAnnotationComposer,
      $$ClusterLabelsTableCreateCompanionBuilder,
      $$ClusterLabelsTableUpdateCompanionBuilder,
      (
        ClusterLabelRow,
        BaseReferences<_$AppDatabase, $ClusterLabelsTable, ClusterLabelRow>,
      ),
      ClusterLabelRow,
      PrefetchHooks Function()
    >;
typedef $$LoopSnoozesTableCreateCompanionBuilder =
    LoopSnoozesCompanion Function({
      required String clusterKey,
      required DateTime snoozedUntil,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LoopSnoozesTableUpdateCompanionBuilder =
    LoopSnoozesCompanion Function({
      Value<String> clusterKey,
      Value<DateTime> snoozedUntil,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LoopSnoozesTableFilterComposer
    extends Composer<_$AppDatabase, $LoopSnoozesTable> {
  $$LoopSnoozesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clusterKey => $composableBuilder(
    column: $table.clusterKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LoopSnoozesTableOrderingComposer
    extends Composer<_$AppDatabase, $LoopSnoozesTable> {
  $$LoopSnoozesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clusterKey => $composableBuilder(
    column: $table.clusterKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LoopSnoozesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LoopSnoozesTable> {
  $$LoopSnoozesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clusterKey => $composableBuilder(
    column: $table.clusterKey,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LoopSnoozesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoopSnoozesTable,
          LoopSnoozeRow,
          $$LoopSnoozesTableFilterComposer,
          $$LoopSnoozesTableOrderingComposer,
          $$LoopSnoozesTableAnnotationComposer,
          $$LoopSnoozesTableCreateCompanionBuilder,
          $$LoopSnoozesTableUpdateCompanionBuilder,
          (
            LoopSnoozeRow,
            BaseReferences<_$AppDatabase, $LoopSnoozesTable, LoopSnoozeRow>,
          ),
          LoopSnoozeRow,
          PrefetchHooks Function()
        > {
  $$LoopSnoozesTableTableManager(_$AppDatabase db, $LoopSnoozesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoopSnoozesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoopSnoozesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoopSnoozesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clusterKey = const Value.absent(),
                Value<DateTime> snoozedUntil = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoopSnoozesCompanion(
                clusterKey: clusterKey,
                snoozedUntil: snoozedUntil,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clusterKey,
                required DateTime snoozedUntil,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LoopSnoozesCompanion.insert(
                clusterKey: clusterKey,
                snoozedUntil: snoozedUntil,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LoopSnoozesTable, LoopSnoozeRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LoopSnoozesTable,
                    LoopSnoozeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LoopSnoozesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoopSnoozesTable,
      LoopSnoozeRow,
      $$LoopSnoozesTableFilterComposer,
      $$LoopSnoozesTableOrderingComposer,
      $$LoopSnoozesTableAnnotationComposer,
      $$LoopSnoozesTableCreateCompanionBuilder,
      $$LoopSnoozesTableUpdateCompanionBuilder,
      (
        LoopSnoozeRow,
        BaseReferences<_$AppDatabase, $LoopSnoozesTable, LoopSnoozeRow>,
      ),
      LoopSnoozeRow,
      PrefetchHooks Function()
    >;
typedef $$LookbackCheckInsTableCreateCompanionBuilder =
    LookbackCheckInsCompanion Function({
      required String id,
      required String targetId,
      required String outcome,
      required DateTime checkedAt,
      Value<int> rowid,
    });
typedef $$LookbackCheckInsTableUpdateCompanionBuilder =
    LookbackCheckInsCompanion Function({
      Value<String> id,
      Value<String> targetId,
      Value<String> outcome,
      Value<DateTime> checkedAt,
      Value<int> rowid,
    });

class $$LookbackCheckInsTableFilterComposer
    extends Composer<_$AppDatabase, $LookbackCheckInsTable> {
  $$LookbackCheckInsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LookbackCheckInsTableOrderingComposer
    extends Composer<_$AppDatabase, $LookbackCheckInsTable> {
  $$LookbackCheckInsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LookbackCheckInsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LookbackCheckInsTable> {
  $$LookbackCheckInsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<DateTime> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);
}

class $$LookbackCheckInsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LookbackCheckInsTable,
          LookbackCheckInRow,
          $$LookbackCheckInsTableFilterComposer,
          $$LookbackCheckInsTableOrderingComposer,
          $$LookbackCheckInsTableAnnotationComposer,
          $$LookbackCheckInsTableCreateCompanionBuilder,
          $$LookbackCheckInsTableUpdateCompanionBuilder,
          (
            LookbackCheckInRow,
            BaseReferences<
              _$AppDatabase,
              $LookbackCheckInsTable,
              LookbackCheckInRow
            >,
          ),
          LookbackCheckInRow,
          PrefetchHooks Function()
        > {
  $$LookbackCheckInsTableTableManager(
    _$AppDatabase db,
    $LookbackCheckInsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LookbackCheckInsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LookbackCheckInsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LookbackCheckInsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> outcome = const Value.absent(),
                Value<DateTime> checkedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LookbackCheckInsCompanion(
                id: id,
                targetId: targetId,
                outcome: outcome,
                checkedAt: checkedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String targetId,
                required String outcome,
                required DateTime checkedAt,
                Value<int> rowid = const Value.absent(),
              }) => LookbackCheckInsCompanion.insert(
                id: id,
                targetId: targetId,
                outcome: outcome,
                checkedAt: checkedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LookbackCheckInsTable, LookbackCheckInRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $LookbackCheckInsTable,
                    LookbackCheckInRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LookbackCheckInsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LookbackCheckInsTable,
      LookbackCheckInRow,
      $$LookbackCheckInsTableFilterComposer,
      $$LookbackCheckInsTableOrderingComposer,
      $$LookbackCheckInsTableAnnotationComposer,
      $$LookbackCheckInsTableCreateCompanionBuilder,
      $$LookbackCheckInsTableUpdateCompanionBuilder,
      (
        LookbackCheckInRow,
        BaseReferences<
          _$AppDatabase,
          $LookbackCheckInsTable,
          LookbackCheckInRow
        >,
      ),
      LookbackCheckInRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ThoughtsTableTableManager get thoughts =>
      $$ThoughtsTableTableManager(_db, _db.thoughts);
  $$VentPulsesTableTableManager get ventPulses =>
      $$VentPulsesTableTableManager(_db, _db.ventPulses);
  $$SealedVentTextsTableTableManager get sealedVentTexts =>
      $$SealedVentTextsTableTableManager(_db, _db.sealedVentTexts);
  $$ThoughtDerivedTableTableManager get thoughtDerived =>
      $$ThoughtDerivedTableTableManager(_db, _db.thoughtDerived);
  $$ThoughtEmbeddingsTableTableManager get thoughtEmbeddings =>
      $$ThoughtEmbeddingsTableTableManager(_db, _db.thoughtEmbeddings);
  $$EdgesTableTableManager get edges =>
      $$EdgesTableTableManager(_db, _db.edges);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$ClusterLabelsTableTableManager get clusterLabels =>
      $$ClusterLabelsTableTableManager(_db, _db.clusterLabels);
  $$LoopSnoozesTableTableManager get loopSnoozes =>
      $$LoopSnoozesTableTableManager(_db, _db.loopSnoozes);
  $$LookbackCheckInsTableTableManager get lookbackCheckIns =>
      $$LookbackCheckInsTableTableManager(_db, _db.lookbackCheckIns);
}
