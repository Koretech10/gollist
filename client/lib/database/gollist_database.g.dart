// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gollist_database.dart';

// ignore_for_file: type=lint
class $ShoppingListTableTable extends ShoppingListTable
    with TableInfo<$ShoppingListTableTable, ShoppingList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShoppingListTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> nameHlc =
      GeneratedColumn<String>(
        'name_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ShoppingListTableTable.$converternameHlc);
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> isArchivedHlc =
      GeneratedColumn<String>(
        'is_archived_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ShoppingListTableTable.$converterisArchivedHlc);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<String> position = GeneratedColumn<String>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> positionHlc =
      GeneratedColumn<String>(
        'position_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ShoppingListTableTable.$converterpositionHlc);
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc?, String> deletedHlc =
      GeneratedColumn<String>(
        'deleted_hlc',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Hlc?>($ShoppingListTableTable.$converterdeletedHlcn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    nameHlc,
    isArchived,
    isArchivedHlc,
    position,
    positionHlc,
    deletedAt,
    deletedHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shopping_list';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShoppingList> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    } else if (isInserting) {
      context.missing(_isArchivedMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShoppingList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShoppingList(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameHlc: $ShoppingListTableTable.$converternameHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}name_hlc'],
        )!,
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      isArchivedHlc: $ShoppingListTableTable.$converterisArchivedHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}is_archived_hlc'],
        )!,
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}position'],
      )!,
      positionHlc: $ShoppingListTableTable.$converterpositionHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}position_hlc'],
        )!,
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      deletedHlc: $ShoppingListTableTable.$converterdeletedHlcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}deleted_hlc'],
        ),
      ),
    );
  }

  @override
  $ShoppingListTableTable createAlias(String alias) {
    return $ShoppingListTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Hlc, String> $converternameHlc = const HlcConverter();
  static TypeConverter<Hlc, String> $converterisArchivedHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterpositionHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterdeletedHlc = const HlcConverter();
  static TypeConverter<Hlc?, String?> $converterdeletedHlcn =
      NullAwareTypeConverter.wrap($converterdeletedHlc);
}

class ShoppingList extends DataClass implements Insertable<ShoppingList> {
  final String id;
  final String name;
  final Hlc nameHlc;
  final bool isArchived;
  final Hlc isArchivedHlc;

  /// Clé d’indexation fractionnaire. SQLite compare les textes dans l’ordre
  /// binaire, comme String.compareTo() et COLLATE "C" côté serveur.
  final String position;
  final Hlc positionHlc;
  final DateTime? deletedAt;
  final Hlc? deletedHlc;
  const ShoppingList({
    required this.id,
    required this.name,
    required this.nameHlc,
    required this.isArchived,
    required this.isArchivedHlc,
    required this.position,
    required this.positionHlc,
    this.deletedAt,
    this.deletedHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['name_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converternameHlc.toSql(nameHlc),
      );
    }
    map['is_archived'] = Variable<bool>(isArchived);
    {
      map['is_archived_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterisArchivedHlc.toSql(isArchivedHlc),
      );
    }
    map['position'] = Variable<String>(position);
    {
      map['position_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterpositionHlc.toSql(positionHlc),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || deletedHlc != null) {
      map['deleted_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterdeletedHlcn.toSql(deletedHlc),
      );
    }
    return map;
  }

  ShoppingListTableCompanion toCompanion(bool nullToAbsent) {
    return ShoppingListTableCompanion(
      id: Value(id),
      name: Value(name),
      nameHlc: Value(nameHlc),
      isArchived: Value(isArchived),
      isArchivedHlc: Value(isArchivedHlc),
      position: Value(position),
      positionHlc: Value(positionHlc),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deletedHlc: deletedHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedHlc),
    );
  }

  factory ShoppingList.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShoppingList(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameHlc: serializer.fromJson<Hlc>(json['nameHlc']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      isArchivedHlc: serializer.fromJson<Hlc>(json['isArchivedHlc']),
      position: serializer.fromJson<String>(json['position']),
      positionHlc: serializer.fromJson<Hlc>(json['positionHlc']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deletedHlc: serializer.fromJson<Hlc?>(json['deletedHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'nameHlc': serializer.toJson<Hlc>(nameHlc),
      'isArchived': serializer.toJson<bool>(isArchived),
      'isArchivedHlc': serializer.toJson<Hlc>(isArchivedHlc),
      'position': serializer.toJson<String>(position),
      'positionHlc': serializer.toJson<Hlc>(positionHlc),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deletedHlc': serializer.toJson<Hlc?>(deletedHlc),
    };
  }

  ShoppingList copyWith({
    String? id,
    String? name,
    Hlc? nameHlc,
    bool? isArchived,
    Hlc? isArchivedHlc,
    String? position,
    Hlc? positionHlc,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<Hlc?> deletedHlc = const Value.absent(),
  }) => ShoppingList(
    id: id ?? this.id,
    name: name ?? this.name,
    nameHlc: nameHlc ?? this.nameHlc,
    isArchived: isArchived ?? this.isArchived,
    isArchivedHlc: isArchivedHlc ?? this.isArchivedHlc,
    position: position ?? this.position,
    positionHlc: positionHlc ?? this.positionHlc,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deletedHlc: deletedHlc.present ? deletedHlc.value : this.deletedHlc,
  );
  ShoppingList copyWithCompanion(ShoppingListTableCompanion data) {
    return ShoppingList(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameHlc: data.nameHlc.present ? data.nameHlc.value : this.nameHlc,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      isArchivedHlc: data.isArchivedHlc.present
          ? data.isArchivedHlc.value
          : this.isArchivedHlc,
      position: data.position.present ? data.position.value : this.position,
      positionHlc: data.positionHlc.present
          ? data.positionHlc.value
          : this.positionHlc,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShoppingList(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('isArchived: $isArchived, ')
          ..write('isArchivedHlc: $isArchivedHlc, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    nameHlc,
    isArchived,
    isArchivedHlc,
    position,
    positionHlc,
    deletedAt,
    deletedHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShoppingList &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameHlc == this.nameHlc &&
          other.isArchived == this.isArchived &&
          other.isArchivedHlc == this.isArchivedHlc &&
          other.position == this.position &&
          other.positionHlc == this.positionHlc &&
          other.deletedAt == this.deletedAt &&
          other.deletedHlc == this.deletedHlc);
}

class ShoppingListTableCompanion extends UpdateCompanion<ShoppingList> {
  final Value<String> id;
  final Value<String> name;
  final Value<Hlc> nameHlc;
  final Value<bool> isArchived;
  final Value<Hlc> isArchivedHlc;
  final Value<String> position;
  final Value<Hlc> positionHlc;
  final Value<DateTime?> deletedAt;
  final Value<Hlc?> deletedHlc;
  final Value<int> rowid;
  const ShoppingListTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.isArchivedHlc = const Value.absent(),
    this.position = const Value.absent(),
    this.positionHlc = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShoppingListTableCompanion.insert({
    required String id,
    required String name,
    required Hlc nameHlc,
    required bool isArchived,
    required Hlc isArchivedHlc,
    required String position,
    required Hlc positionHlc,
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nameHlc = Value(nameHlc),
       isArchived = Value(isArchived),
       isArchivedHlc = Value(isArchivedHlc),
       position = Value(position),
       positionHlc = Value(positionHlc);
  static Insertable<ShoppingList> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? nameHlc,
    Expression<bool>? isArchived,
    Expression<String>? isArchivedHlc,
    Expression<String>? position,
    Expression<String>? positionHlc,
    Expression<DateTime>? deletedAt,
    Expression<String>? deletedHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameHlc != null) 'name_hlc': nameHlc,
      if (isArchived != null) 'is_archived': isArchived,
      if (isArchivedHlc != null) 'is_archived_hlc': isArchivedHlc,
      if (position != null) 'position': position,
      if (positionHlc != null) 'position_hlc': positionHlc,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShoppingListTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<Hlc>? nameHlc,
    Value<bool>? isArchived,
    Value<Hlc>? isArchivedHlc,
    Value<String>? position,
    Value<Hlc>? positionHlc,
    Value<DateTime?>? deletedAt,
    Value<Hlc?>? deletedHlc,
    Value<int>? rowid,
  }) {
    return ShoppingListTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameHlc: nameHlc ?? this.nameHlc,
      isArchived: isArchived ?? this.isArchived,
      isArchivedHlc: isArchivedHlc ?? this.isArchivedHlc,
      position: position ?? this.position,
      positionHlc: positionHlc ?? this.positionHlc,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameHlc.present) {
      map['name_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converternameHlc.toSql(nameHlc.value),
      );
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (isArchivedHlc.present) {
      map['is_archived_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterisArchivedHlc.toSql(
          isArchivedHlc.value,
        ),
      );
    }
    if (position.present) {
      map['position'] = Variable<String>(position.value);
    }
    if (positionHlc.present) {
      map['position_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterpositionHlc.toSql(positionHlc.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(
        $ShoppingListTableTable.$converterdeletedHlcn.toSql(deletedHlc.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShoppingListTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('isArchived: $isArchived, ')
          ..write('isArchivedHlc: $isArchivedHlc, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryTableTable extends CategoryTable
    with TableInfo<$CategoryTableTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shoppingListIdMeta = const VerificationMeta(
    'shoppingListId',
  );
  @override
  late final GeneratedColumn<String> shoppingListId = GeneratedColumn<String>(
    'shopping_list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> nameHlc =
      GeneratedColumn<String>(
        'name_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($CategoryTableTable.$converternameHlc);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<String> position = GeneratedColumn<String>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> positionHlc =
      GeneratedColumn<String>(
        'position_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($CategoryTableTable.$converterpositionHlc);
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc?, String> deletedHlc =
      GeneratedColumn<String>(
        'deleted_hlc',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Hlc?>($CategoryTableTable.$converterdeletedHlcn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shoppingListId,
    name,
    nameHlc,
    position,
    positionHlc,
    isDefault,
    deletedAt,
    deletedHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shopping_list_id')) {
      context.handle(
        _shoppingListIdMeta,
        shoppingListId.isAcceptableOrUnknown(
          data['shopping_list_id']!,
          _shoppingListIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shoppingListIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    } else if (isInserting) {
      context.missing(_isDefaultMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shoppingListId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shopping_list_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameHlc: $CategoryTableTable.$converternameHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}name_hlc'],
        )!,
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}position'],
      )!,
      positionHlc: $CategoryTableTable.$converterpositionHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}position_hlc'],
        )!,
      ),
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      deletedHlc: $CategoryTableTable.$converterdeletedHlcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}deleted_hlc'],
        ),
      ),
    );
  }

  @override
  $CategoryTableTable createAlias(String alias) {
    return $CategoryTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Hlc, String> $converternameHlc = const HlcConverter();
  static TypeConverter<Hlc, String> $converterpositionHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterdeletedHlc = const HlcConverter();
  static TypeConverter<Hlc?, String?> $converterdeletedHlcn =
      NullAwareTypeConverter.wrap($converterdeletedHlc);
}

class Category extends DataClass implements Insertable<Category> {
  final String id;

  /// Sans clé étrangère : l’instantané du serveur réduit une liste supprimée
  /// à sa pierre tombale (CLAUDE.md §7), sa ligne peut donc manquer.
  final String shoppingListId;
  final String name;
  final Hlc nameHlc;
  final String position;
  final Hlc positionHlc;

  /// Vrai pour « Sans catégorie ». Fixé à la création, donc sans HLC.
  final bool isDefault;
  final DateTime? deletedAt;
  final Hlc? deletedHlc;
  const Category({
    required this.id,
    required this.shoppingListId,
    required this.name,
    required this.nameHlc,
    required this.position,
    required this.positionHlc,
    required this.isDefault,
    this.deletedAt,
    this.deletedHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shopping_list_id'] = Variable<String>(shoppingListId);
    map['name'] = Variable<String>(name);
    {
      map['name_hlc'] = Variable<String>(
        $CategoryTableTable.$converternameHlc.toSql(nameHlc),
      );
    }
    map['position'] = Variable<String>(position);
    {
      map['position_hlc'] = Variable<String>(
        $CategoryTableTable.$converterpositionHlc.toSql(positionHlc),
      );
    }
    map['is_default'] = Variable<bool>(isDefault);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || deletedHlc != null) {
      map['deleted_hlc'] = Variable<String>(
        $CategoryTableTable.$converterdeletedHlcn.toSql(deletedHlc),
      );
    }
    return map;
  }

  CategoryTableCompanion toCompanion(bool nullToAbsent) {
    return CategoryTableCompanion(
      id: Value(id),
      shoppingListId: Value(shoppingListId),
      name: Value(name),
      nameHlc: Value(nameHlc),
      position: Value(position),
      positionHlc: Value(positionHlc),
      isDefault: Value(isDefault),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deletedHlc: deletedHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedHlc),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<String>(json['id']),
      shoppingListId: serializer.fromJson<String>(json['shoppingListId']),
      name: serializer.fromJson<String>(json['name']),
      nameHlc: serializer.fromJson<Hlc>(json['nameHlc']),
      position: serializer.fromJson<String>(json['position']),
      positionHlc: serializer.fromJson<Hlc>(json['positionHlc']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deletedHlc: serializer.fromJson<Hlc?>(json['deletedHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shoppingListId': serializer.toJson<String>(shoppingListId),
      'name': serializer.toJson<String>(name),
      'nameHlc': serializer.toJson<Hlc>(nameHlc),
      'position': serializer.toJson<String>(position),
      'positionHlc': serializer.toJson<Hlc>(positionHlc),
      'isDefault': serializer.toJson<bool>(isDefault),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deletedHlc': serializer.toJson<Hlc?>(deletedHlc),
    };
  }

  Category copyWith({
    String? id,
    String? shoppingListId,
    String? name,
    Hlc? nameHlc,
    String? position,
    Hlc? positionHlc,
    bool? isDefault,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<Hlc?> deletedHlc = const Value.absent(),
  }) => Category(
    id: id ?? this.id,
    shoppingListId: shoppingListId ?? this.shoppingListId,
    name: name ?? this.name,
    nameHlc: nameHlc ?? this.nameHlc,
    position: position ?? this.position,
    positionHlc: positionHlc ?? this.positionHlc,
    isDefault: isDefault ?? this.isDefault,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deletedHlc: deletedHlc.present ? deletedHlc.value : this.deletedHlc,
  );
  Category copyWithCompanion(CategoryTableCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      shoppingListId: data.shoppingListId.present
          ? data.shoppingListId.value
          : this.shoppingListId,
      name: data.name.present ? data.name.value : this.name,
      nameHlc: data.nameHlc.present ? data.nameHlc.value : this.nameHlc,
      position: data.position.present ? data.position.value : this.position,
      positionHlc: data.positionHlc.present
          ? data.positionHlc.value
          : this.positionHlc,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('shoppingListId: $shoppingListId, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('isDefault: $isDefault, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shoppingListId,
    name,
    nameHlc,
    position,
    positionHlc,
    isDefault,
    deletedAt,
    deletedHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.shoppingListId == this.shoppingListId &&
          other.name == this.name &&
          other.nameHlc == this.nameHlc &&
          other.position == this.position &&
          other.positionHlc == this.positionHlc &&
          other.isDefault == this.isDefault &&
          other.deletedAt == this.deletedAt &&
          other.deletedHlc == this.deletedHlc);
}

class CategoryTableCompanion extends UpdateCompanion<Category> {
  final Value<String> id;
  final Value<String> shoppingListId;
  final Value<String> name;
  final Value<Hlc> nameHlc;
  final Value<String> position;
  final Value<Hlc> positionHlc;
  final Value<bool> isDefault;
  final Value<DateTime?> deletedAt;
  final Value<Hlc?> deletedHlc;
  final Value<int> rowid;
  const CategoryTableCompanion({
    this.id = const Value.absent(),
    this.shoppingListId = const Value.absent(),
    this.name = const Value.absent(),
    this.nameHlc = const Value.absent(),
    this.position = const Value.absent(),
    this.positionHlc = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryTableCompanion.insert({
    required String id,
    required String shoppingListId,
    required String name,
    required Hlc nameHlc,
    required String position,
    required Hlc positionHlc,
    required bool isDefault,
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shoppingListId = Value(shoppingListId),
       name = Value(name),
       nameHlc = Value(nameHlc),
       position = Value(position),
       positionHlc = Value(positionHlc),
       isDefault = Value(isDefault);
  static Insertable<Category> custom({
    Expression<String>? id,
    Expression<String>? shoppingListId,
    Expression<String>? name,
    Expression<String>? nameHlc,
    Expression<String>? position,
    Expression<String>? positionHlc,
    Expression<bool>? isDefault,
    Expression<DateTime>? deletedAt,
    Expression<String>? deletedHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shoppingListId != null) 'shopping_list_id': shoppingListId,
      if (name != null) 'name': name,
      if (nameHlc != null) 'name_hlc': nameHlc,
      if (position != null) 'position': position,
      if (positionHlc != null) 'position_hlc': positionHlc,
      if (isDefault != null) 'is_default': isDefault,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shoppingListId,
    Value<String>? name,
    Value<Hlc>? nameHlc,
    Value<String>? position,
    Value<Hlc>? positionHlc,
    Value<bool>? isDefault,
    Value<DateTime?>? deletedAt,
    Value<Hlc?>? deletedHlc,
    Value<int>? rowid,
  }) {
    return CategoryTableCompanion(
      id: id ?? this.id,
      shoppingListId: shoppingListId ?? this.shoppingListId,
      name: name ?? this.name,
      nameHlc: nameHlc ?? this.nameHlc,
      position: position ?? this.position,
      positionHlc: positionHlc ?? this.positionHlc,
      isDefault: isDefault ?? this.isDefault,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shoppingListId.present) {
      map['shopping_list_id'] = Variable<String>(shoppingListId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameHlc.present) {
      map['name_hlc'] = Variable<String>(
        $CategoryTableTable.$converternameHlc.toSql(nameHlc.value),
      );
    }
    if (position.present) {
      map['position'] = Variable<String>(position.value);
    }
    if (positionHlc.present) {
      map['position_hlc'] = Variable<String>(
        $CategoryTableTable.$converterpositionHlc.toSql(positionHlc.value),
      );
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(
        $CategoryTableTable.$converterdeletedHlcn.toSql(deletedHlc.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryTableCompanion(')
          ..write('id: $id, ')
          ..write('shoppingListId: $shoppingListId, ')
          ..write('name: $name, ')
          ..write('nameHlc: $nameHlc, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('isDefault: $isDefault, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ItemTableTable extends ItemTable with TableInfo<$ItemTableTable, Item> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shoppingListIdMeta = const VerificationMeta(
    'shoppingListId',
  );
  @override
  late final GeneratedColumn<String> shoppingListId = GeneratedColumn<String>(
    'shopping_list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> categoryHlc =
      GeneratedColumn<String>(
        'category_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ItemTableTable.$convertercategoryHlc);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> labelHlc =
      GeneratedColumn<String>(
        'label_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ItemTableTable.$converterlabelHlc);
  static const VerificationMeta _isCheckedMeta = const VerificationMeta(
    'isChecked',
  );
  @override
  late final GeneratedColumn<bool> isChecked = GeneratedColumn<bool>(
    'is_checked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_checked" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> isCheckedHlc =
      GeneratedColumn<String>(
        'is_checked_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ItemTableTable.$converterisCheckedHlc);
  static const VerificationMeta _checkedByIdMeta = const VerificationMeta(
    'checkedById',
  );
  @override
  late final GeneratedColumn<String> checkedById = GeneratedColumn<String>(
    'checked_by_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkedAtMeta = const VerificationMeta(
    'checkedAt',
  );
  @override
  late final GeneratedColumn<DateTime> checkedAt = GeneratedColumn<DateTime>(
    'checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedByIdMeta = const VerificationMeta(
    'updatedById',
  );
  @override
  late final GeneratedColumn<String> updatedById = GeneratedColumn<String>(
    'updated_by_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<String> position = GeneratedColumn<String>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> positionHlc =
      GeneratedColumn<String>(
        'position_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($ItemTableTable.$converterpositionHlc);
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc?, String> deletedHlc =
      GeneratedColumn<String>(
        'deleted_hlc',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Hlc?>($ItemTableTable.$converterdeletedHlcn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shoppingListId,
    categoryId,
    categoryHlc,
    label,
    labelHlc,
    isChecked,
    isCheckedHlc,
    checkedById,
    checkedAt,
    updatedById,
    position,
    positionHlc,
    deletedAt,
    deletedHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'item';
  @override
  VerificationContext validateIntegrity(
    Insertable<Item> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shopping_list_id')) {
      context.handle(
        _shoppingListIdMeta,
        shoppingListId.isAcceptableOrUnknown(
          data['shopping_list_id']!,
          _shoppingListIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shoppingListIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('is_checked')) {
      context.handle(
        _isCheckedMeta,
        isChecked.isAcceptableOrUnknown(data['is_checked']!, _isCheckedMeta),
      );
    } else if (isInserting) {
      context.missing(_isCheckedMeta);
    }
    if (data.containsKey('checked_by_id')) {
      context.handle(
        _checkedByIdMeta,
        checkedById.isAcceptableOrUnknown(
          data['checked_by_id']!,
          _checkedByIdMeta,
        ),
      );
    }
    if (data.containsKey('checked_at')) {
      context.handle(
        _checkedAtMeta,
        checkedAt.isAcceptableOrUnknown(data['checked_at']!, _checkedAtMeta),
      );
    }
    if (data.containsKey('updated_by_id')) {
      context.handle(
        _updatedByIdMeta,
        updatedById.isAcceptableOrUnknown(
          data['updated_by_id']!,
          _updatedByIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedByIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Item map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Item(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shoppingListId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shopping_list_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      categoryHlc: $ItemTableTable.$convertercategoryHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}category_hlc'],
        )!,
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      labelHlc: $ItemTableTable.$converterlabelHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}label_hlc'],
        )!,
      ),
      isChecked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_checked'],
      )!,
      isCheckedHlc: $ItemTableTable.$converterisCheckedHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}is_checked_hlc'],
        )!,
      ),
      checkedById: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checked_by_id'],
      ),
      checkedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checked_at'],
      ),
      updatedById: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_by_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}position'],
      )!,
      positionHlc: $ItemTableTable.$converterpositionHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}position_hlc'],
        )!,
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      deletedHlc: $ItemTableTable.$converterdeletedHlcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}deleted_hlc'],
        ),
      ),
    );
  }

  @override
  $ItemTableTable createAlias(String alias) {
    return $ItemTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Hlc, String> $convertercategoryHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterlabelHlc = const HlcConverter();
  static TypeConverter<Hlc, String> $converterisCheckedHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterpositionHlc =
      const HlcConverter();
  static TypeConverter<Hlc, String> $converterdeletedHlc = const HlcConverter();
  static TypeConverter<Hlc?, String?> $converterdeletedHlcn =
      NullAwareTypeConverter.wrap($converterdeletedHlc);
}

class Item extends DataClass implements Insertable<Item> {
  final String id;

  /// Sans clé étrangère, comme la catégorie : l’instantané du serveur garde
  /// un article dont la liste ou la catégorie est supprimée, mais réduit
  /// celles-ci à leur pierre tombale (CLAUDE.md §7).
  final String shoppingListId;
  final String categoryId;
  final Hlc categoryHlc;
  final String label;
  final Hlc labelHlc;
  final bool isChecked;
  final Hlc isCheckedHlc;

  /// Déduits de l’auteur et du HLC de l’opération qui a coché l’article,
  /// vides s’il ne l’est pas.
  final String? checkedById;
  final DateTime? checkedAt;

  /// Auteur de la dernière modification, quel que soit le champ.
  final String updatedById;
  final String position;
  final Hlc positionHlc;
  final DateTime? deletedAt;
  final Hlc? deletedHlc;
  const Item({
    required this.id,
    required this.shoppingListId,
    required this.categoryId,
    required this.categoryHlc,
    required this.label,
    required this.labelHlc,
    required this.isChecked,
    required this.isCheckedHlc,
    this.checkedById,
    this.checkedAt,
    required this.updatedById,
    required this.position,
    required this.positionHlc,
    this.deletedAt,
    this.deletedHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shopping_list_id'] = Variable<String>(shoppingListId);
    map['category_id'] = Variable<String>(categoryId);
    {
      map['category_hlc'] = Variable<String>(
        $ItemTableTable.$convertercategoryHlc.toSql(categoryHlc),
      );
    }
    map['label'] = Variable<String>(label);
    {
      map['label_hlc'] = Variable<String>(
        $ItemTableTable.$converterlabelHlc.toSql(labelHlc),
      );
    }
    map['is_checked'] = Variable<bool>(isChecked);
    {
      map['is_checked_hlc'] = Variable<String>(
        $ItemTableTable.$converterisCheckedHlc.toSql(isCheckedHlc),
      );
    }
    if (!nullToAbsent || checkedById != null) {
      map['checked_by_id'] = Variable<String>(checkedById);
    }
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<DateTime>(checkedAt);
    }
    map['updated_by_id'] = Variable<String>(updatedById);
    map['position'] = Variable<String>(position);
    {
      map['position_hlc'] = Variable<String>(
        $ItemTableTable.$converterpositionHlc.toSql(positionHlc),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    if (!nullToAbsent || deletedHlc != null) {
      map['deleted_hlc'] = Variable<String>(
        $ItemTableTable.$converterdeletedHlcn.toSql(deletedHlc),
      );
    }
    return map;
  }

  ItemTableCompanion toCompanion(bool nullToAbsent) {
    return ItemTableCompanion(
      id: Value(id),
      shoppingListId: Value(shoppingListId),
      categoryId: Value(categoryId),
      categoryHlc: Value(categoryHlc),
      label: Value(label),
      labelHlc: Value(labelHlc),
      isChecked: Value(isChecked),
      isCheckedHlc: Value(isCheckedHlc),
      checkedById: checkedById == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedById),
      checkedAt: checkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedAt),
      updatedById: Value(updatedById),
      position: Value(position),
      positionHlc: Value(positionHlc),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deletedHlc: deletedHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedHlc),
    );
  }

  factory Item.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Item(
      id: serializer.fromJson<String>(json['id']),
      shoppingListId: serializer.fromJson<String>(json['shoppingListId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      categoryHlc: serializer.fromJson<Hlc>(json['categoryHlc']),
      label: serializer.fromJson<String>(json['label']),
      labelHlc: serializer.fromJson<Hlc>(json['labelHlc']),
      isChecked: serializer.fromJson<bool>(json['isChecked']),
      isCheckedHlc: serializer.fromJson<Hlc>(json['isCheckedHlc']),
      checkedById: serializer.fromJson<String?>(json['checkedById']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      updatedById: serializer.fromJson<String>(json['updatedById']),
      position: serializer.fromJson<String>(json['position']),
      positionHlc: serializer.fromJson<Hlc>(json['positionHlc']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deletedHlc: serializer.fromJson<Hlc?>(json['deletedHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shoppingListId': serializer.toJson<String>(shoppingListId),
      'categoryId': serializer.toJson<String>(categoryId),
      'categoryHlc': serializer.toJson<Hlc>(categoryHlc),
      'label': serializer.toJson<String>(label),
      'labelHlc': serializer.toJson<Hlc>(labelHlc),
      'isChecked': serializer.toJson<bool>(isChecked),
      'isCheckedHlc': serializer.toJson<Hlc>(isCheckedHlc),
      'checkedById': serializer.toJson<String?>(checkedById),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'updatedById': serializer.toJson<String>(updatedById),
      'position': serializer.toJson<String>(position),
      'positionHlc': serializer.toJson<Hlc>(positionHlc),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deletedHlc': serializer.toJson<Hlc?>(deletedHlc),
    };
  }

  Item copyWith({
    String? id,
    String? shoppingListId,
    String? categoryId,
    Hlc? categoryHlc,
    String? label,
    Hlc? labelHlc,
    bool? isChecked,
    Hlc? isCheckedHlc,
    Value<String?> checkedById = const Value.absent(),
    Value<DateTime?> checkedAt = const Value.absent(),
    String? updatedById,
    String? position,
    Hlc? positionHlc,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<Hlc?> deletedHlc = const Value.absent(),
  }) => Item(
    id: id ?? this.id,
    shoppingListId: shoppingListId ?? this.shoppingListId,
    categoryId: categoryId ?? this.categoryId,
    categoryHlc: categoryHlc ?? this.categoryHlc,
    label: label ?? this.label,
    labelHlc: labelHlc ?? this.labelHlc,
    isChecked: isChecked ?? this.isChecked,
    isCheckedHlc: isCheckedHlc ?? this.isCheckedHlc,
    checkedById: checkedById.present ? checkedById.value : this.checkedById,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    updatedById: updatedById ?? this.updatedById,
    position: position ?? this.position,
    positionHlc: positionHlc ?? this.positionHlc,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deletedHlc: deletedHlc.present ? deletedHlc.value : this.deletedHlc,
  );
  Item copyWithCompanion(ItemTableCompanion data) {
    return Item(
      id: data.id.present ? data.id.value : this.id,
      shoppingListId: data.shoppingListId.present
          ? data.shoppingListId.value
          : this.shoppingListId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      categoryHlc: data.categoryHlc.present
          ? data.categoryHlc.value
          : this.categoryHlc,
      label: data.label.present ? data.label.value : this.label,
      labelHlc: data.labelHlc.present ? data.labelHlc.value : this.labelHlc,
      isChecked: data.isChecked.present ? data.isChecked.value : this.isChecked,
      isCheckedHlc: data.isCheckedHlc.present
          ? data.isCheckedHlc.value
          : this.isCheckedHlc,
      checkedById: data.checkedById.present
          ? data.checkedById.value
          : this.checkedById,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      updatedById: data.updatedById.present
          ? data.updatedById.value
          : this.updatedById,
      position: data.position.present ? data.position.value : this.position,
      positionHlc: data.positionHlc.present
          ? data.positionHlc.value
          : this.positionHlc,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Item(')
          ..write('id: $id, ')
          ..write('shoppingListId: $shoppingListId, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryHlc: $categoryHlc, ')
          ..write('label: $label, ')
          ..write('labelHlc: $labelHlc, ')
          ..write('isChecked: $isChecked, ')
          ..write('isCheckedHlc: $isCheckedHlc, ')
          ..write('checkedById: $checkedById, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('updatedById: $updatedById, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shoppingListId,
    categoryId,
    categoryHlc,
    label,
    labelHlc,
    isChecked,
    isCheckedHlc,
    checkedById,
    checkedAt,
    updatedById,
    position,
    positionHlc,
    deletedAt,
    deletedHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Item &&
          other.id == this.id &&
          other.shoppingListId == this.shoppingListId &&
          other.categoryId == this.categoryId &&
          other.categoryHlc == this.categoryHlc &&
          other.label == this.label &&
          other.labelHlc == this.labelHlc &&
          other.isChecked == this.isChecked &&
          other.isCheckedHlc == this.isCheckedHlc &&
          other.checkedById == this.checkedById &&
          other.checkedAt == this.checkedAt &&
          other.updatedById == this.updatedById &&
          other.position == this.position &&
          other.positionHlc == this.positionHlc &&
          other.deletedAt == this.deletedAt &&
          other.deletedHlc == this.deletedHlc);
}

class ItemTableCompanion extends UpdateCompanion<Item> {
  final Value<String> id;
  final Value<String> shoppingListId;
  final Value<String> categoryId;
  final Value<Hlc> categoryHlc;
  final Value<String> label;
  final Value<Hlc> labelHlc;
  final Value<bool> isChecked;
  final Value<Hlc> isCheckedHlc;
  final Value<String?> checkedById;
  final Value<DateTime?> checkedAt;
  final Value<String> updatedById;
  final Value<String> position;
  final Value<Hlc> positionHlc;
  final Value<DateTime?> deletedAt;
  final Value<Hlc?> deletedHlc;
  final Value<int> rowid;
  const ItemTableCompanion({
    this.id = const Value.absent(),
    this.shoppingListId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.categoryHlc = const Value.absent(),
    this.label = const Value.absent(),
    this.labelHlc = const Value.absent(),
    this.isChecked = const Value.absent(),
    this.isCheckedHlc = const Value.absent(),
    this.checkedById = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.updatedById = const Value.absent(),
    this.position = const Value.absent(),
    this.positionHlc = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemTableCompanion.insert({
    required String id,
    required String shoppingListId,
    required String categoryId,
    required Hlc categoryHlc,
    required String label,
    required Hlc labelHlc,
    required bool isChecked,
    required Hlc isCheckedHlc,
    this.checkedById = const Value.absent(),
    this.checkedAt = const Value.absent(),
    required String updatedById,
    required String position,
    required Hlc positionHlc,
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shoppingListId = Value(shoppingListId),
       categoryId = Value(categoryId),
       categoryHlc = Value(categoryHlc),
       label = Value(label),
       labelHlc = Value(labelHlc),
       isChecked = Value(isChecked),
       isCheckedHlc = Value(isCheckedHlc),
       updatedById = Value(updatedById),
       position = Value(position),
       positionHlc = Value(positionHlc);
  static Insertable<Item> custom({
    Expression<String>? id,
    Expression<String>? shoppingListId,
    Expression<String>? categoryId,
    Expression<String>? categoryHlc,
    Expression<String>? label,
    Expression<String>? labelHlc,
    Expression<bool>? isChecked,
    Expression<String>? isCheckedHlc,
    Expression<String>? checkedById,
    Expression<DateTime>? checkedAt,
    Expression<String>? updatedById,
    Expression<String>? position,
    Expression<String>? positionHlc,
    Expression<DateTime>? deletedAt,
    Expression<String>? deletedHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shoppingListId != null) 'shopping_list_id': shoppingListId,
      if (categoryId != null) 'category_id': categoryId,
      if (categoryHlc != null) 'category_hlc': categoryHlc,
      if (label != null) 'label': label,
      if (labelHlc != null) 'label_hlc': labelHlc,
      if (isChecked != null) 'is_checked': isChecked,
      if (isCheckedHlc != null) 'is_checked_hlc': isCheckedHlc,
      if (checkedById != null) 'checked_by_id': checkedById,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (updatedById != null) 'updated_by_id': updatedById,
      if (position != null) 'position': position,
      if (positionHlc != null) 'position_hlc': positionHlc,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shoppingListId,
    Value<String>? categoryId,
    Value<Hlc>? categoryHlc,
    Value<String>? label,
    Value<Hlc>? labelHlc,
    Value<bool>? isChecked,
    Value<Hlc>? isCheckedHlc,
    Value<String?>? checkedById,
    Value<DateTime?>? checkedAt,
    Value<String>? updatedById,
    Value<String>? position,
    Value<Hlc>? positionHlc,
    Value<DateTime?>? deletedAt,
    Value<Hlc?>? deletedHlc,
    Value<int>? rowid,
  }) {
    return ItemTableCompanion(
      id: id ?? this.id,
      shoppingListId: shoppingListId ?? this.shoppingListId,
      categoryId: categoryId ?? this.categoryId,
      categoryHlc: categoryHlc ?? this.categoryHlc,
      label: label ?? this.label,
      labelHlc: labelHlc ?? this.labelHlc,
      isChecked: isChecked ?? this.isChecked,
      isCheckedHlc: isCheckedHlc ?? this.isCheckedHlc,
      checkedById: checkedById ?? this.checkedById,
      checkedAt: checkedAt ?? this.checkedAt,
      updatedById: updatedById ?? this.updatedById,
      position: position ?? this.position,
      positionHlc: positionHlc ?? this.positionHlc,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shoppingListId.present) {
      map['shopping_list_id'] = Variable<String>(shoppingListId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (categoryHlc.present) {
      map['category_hlc'] = Variable<String>(
        $ItemTableTable.$convertercategoryHlc.toSql(categoryHlc.value),
      );
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (labelHlc.present) {
      map['label_hlc'] = Variable<String>(
        $ItemTableTable.$converterlabelHlc.toSql(labelHlc.value),
      );
    }
    if (isChecked.present) {
      map['is_checked'] = Variable<bool>(isChecked.value);
    }
    if (isCheckedHlc.present) {
      map['is_checked_hlc'] = Variable<String>(
        $ItemTableTable.$converterisCheckedHlc.toSql(isCheckedHlc.value),
      );
    }
    if (checkedById.present) {
      map['checked_by_id'] = Variable<String>(checkedById.value);
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<DateTime>(checkedAt.value);
    }
    if (updatedById.present) {
      map['updated_by_id'] = Variable<String>(updatedById.value);
    }
    if (position.present) {
      map['position'] = Variable<String>(position.value);
    }
    if (positionHlc.present) {
      map['position_hlc'] = Variable<String>(
        $ItemTableTable.$converterpositionHlc.toSql(positionHlc.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(
        $ItemTableTable.$converterdeletedHlcn.toSql(deletedHlc.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemTableCompanion(')
          ..write('id: $id, ')
          ..write('shoppingListId: $shoppingListId, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryHlc: $categoryHlc, ')
          ..write('label: $label, ')
          ..write('labelHlc: $labelHlc, ')
          ..write('isChecked: $isChecked, ')
          ..write('isCheckedHlc: $isCheckedHlc, ')
          ..write('checkedById: $checkedById, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('updatedById: $updatedById, ')
          ..write('position: $position, ')
          ..write('positionHlc: $positionHlc, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperationQueueTableTable extends OperationQueueTable
    with TableInfo<$OperationQueueTableTable, QueuedOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperationQueueTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionIdMeta = const VerificationMeta(
    'actionId',
  );
  @override
  late final GeneratedColumn<String> actionId = GeneratedColumn<String>(
    'action_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OperationKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OperationKind>($OperationQueueTableTable.$converterkind);
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldMeta = const VerificationMeta('field');
  @override
  late final GeneratedColumn<String> field = GeneratedColumn<String>(
    'field',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> hlc =
      GeneratedColumn<String>(
        'hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
      ).withConverter<Hlc>($OperationQueueTableTable.$converterhlc);
  @override
  late final GeneratedColumnWithTypeConverter<Hlc?, String> previousHlc =
      GeneratedColumn<String>(
        'previous_hlc',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Hlc?>($OperationQueueTableTable.$converterpreviousHlcn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actionId,
    authorId,
    kind,
    entityType,
    entityId,
    field,
    value,
    hlc,
    previousHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operation_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<QueuedOperation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('action_id')) {
      context.handle(
        _actionIdMeta,
        actionId.isAcceptableOrUnknown(data['action_id']!, _actionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actionIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_authorIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _fieldMeta,
        field.isAcceptableOrUnknown(data['field']!, _fieldMeta),
      );
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QueuedOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueuedOperation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      actionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_id'],
      )!,
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      )!,
      kind: $OperationQueueTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      field: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field'],
      ),
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      hlc: $OperationQueueTableTable.$converterhlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}hlc'],
        )!,
      ),
      previousHlc: $OperationQueueTableTable.$converterpreviousHlcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}previous_hlc'],
        ),
      ),
    );
  }

  @override
  $OperationQueueTableTable createAlias(String alias) {
    return $OperationQueueTableTable(attachedDatabase, alias);
  }

  static TypeConverter<OperationKind, String> $converterkind =
      const OperationKindConverter();
  static TypeConverter<Hlc, String> $converterhlc = const HlcConverter();
  static TypeConverter<Hlc, String> $converterpreviousHlc =
      const HlcConverter();
  static TypeConverter<Hlc?, String?> $converterpreviousHlcn =
      NullAwareTypeConverter.wrap($converterpreviousHlc);
}

class QueuedOperation extends DataClass implements Insertable<QueuedOperation> {
  final String id;

  /// Commun aux opérations d’une même action de l’utilisateur (F13).
  final String actionId;
  final String authorId;
  final OperationKind kind;
  final String entityType;
  final String entityId;

  /// Renseigné pour une modification seulement.
  final String? field;

  /// Valeur encodée en JSON, vide pour une suppression.
  final String? value;
  final Hlc hlc;

  /// Vide pour une création.
  final Hlc? previousHlc;
  const QueuedOperation({
    required this.id,
    required this.actionId,
    required this.authorId,
    required this.kind,
    required this.entityType,
    required this.entityId,
    this.field,
    this.value,
    required this.hlc,
    this.previousHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['action_id'] = Variable<String>(actionId);
    map['author_id'] = Variable<String>(authorId);
    {
      map['kind'] = Variable<String>(
        $OperationQueueTableTable.$converterkind.toSql(kind),
      );
    }
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    if (!nullToAbsent || field != null) {
      map['field'] = Variable<String>(field);
    }
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    {
      map['hlc'] = Variable<String>(
        $OperationQueueTableTable.$converterhlc.toSql(hlc),
      );
    }
    if (!nullToAbsent || previousHlc != null) {
      map['previous_hlc'] = Variable<String>(
        $OperationQueueTableTable.$converterpreviousHlcn.toSql(previousHlc),
      );
    }
    return map;
  }

  OperationQueueTableCompanion toCompanion(bool nullToAbsent) {
    return OperationQueueTableCompanion(
      id: Value(id),
      actionId: Value(actionId),
      authorId: Value(authorId),
      kind: Value(kind),
      entityType: Value(entityType),
      entityId: Value(entityId),
      field: field == null && nullToAbsent
          ? const Value.absent()
          : Value(field),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      hlc: Value(hlc),
      previousHlc: previousHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(previousHlc),
    );
  }

  factory QueuedOperation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueuedOperation(
      id: serializer.fromJson<String>(json['id']),
      actionId: serializer.fromJson<String>(json['actionId']),
      authorId: serializer.fromJson<String>(json['authorId']),
      kind: serializer.fromJson<OperationKind>(json['kind']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      field: serializer.fromJson<String?>(json['field']),
      value: serializer.fromJson<String?>(json['value']),
      hlc: serializer.fromJson<Hlc>(json['hlc']),
      previousHlc: serializer.fromJson<Hlc?>(json['previousHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actionId': serializer.toJson<String>(actionId),
      'authorId': serializer.toJson<String>(authorId),
      'kind': serializer.toJson<OperationKind>(kind),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'field': serializer.toJson<String?>(field),
      'value': serializer.toJson<String?>(value),
      'hlc': serializer.toJson<Hlc>(hlc),
      'previousHlc': serializer.toJson<Hlc?>(previousHlc),
    };
  }

  QueuedOperation copyWith({
    String? id,
    String? actionId,
    String? authorId,
    OperationKind? kind,
    String? entityType,
    String? entityId,
    Value<String?> field = const Value.absent(),
    Value<String?> value = const Value.absent(),
    Hlc? hlc,
    Value<Hlc?> previousHlc = const Value.absent(),
  }) => QueuedOperation(
    id: id ?? this.id,
    actionId: actionId ?? this.actionId,
    authorId: authorId ?? this.authorId,
    kind: kind ?? this.kind,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    field: field.present ? field.value : this.field,
    value: value.present ? value.value : this.value,
    hlc: hlc ?? this.hlc,
    previousHlc: previousHlc.present ? previousHlc.value : this.previousHlc,
  );
  QueuedOperation copyWithCompanion(OperationQueueTableCompanion data) {
    return QueuedOperation(
      id: data.id.present ? data.id.value : this.id,
      actionId: data.actionId.present ? data.actionId.value : this.actionId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      kind: data.kind.present ? data.kind.value : this.kind,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      field: data.field.present ? data.field.value : this.field,
      value: data.value.present ? data.value.value : this.value,
      hlc: data.hlc.present ? data.hlc.value : this.hlc,
      previousHlc: data.previousHlc.present
          ? data.previousHlc.value
          : this.previousHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueuedOperation(')
          ..write('id: $id, ')
          ..write('actionId: $actionId, ')
          ..write('authorId: $authorId, ')
          ..write('kind: $kind, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('field: $field, ')
          ..write('value: $value, ')
          ..write('hlc: $hlc, ')
          ..write('previousHlc: $previousHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    actionId,
    authorId,
    kind,
    entityType,
    entityId,
    field,
    value,
    hlc,
    previousHlc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueuedOperation &&
          other.id == this.id &&
          other.actionId == this.actionId &&
          other.authorId == this.authorId &&
          other.kind == this.kind &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.field == this.field &&
          other.value == this.value &&
          other.hlc == this.hlc &&
          other.previousHlc == this.previousHlc);
}

class OperationQueueTableCompanion extends UpdateCompanion<QueuedOperation> {
  final Value<String> id;
  final Value<String> actionId;
  final Value<String> authorId;
  final Value<OperationKind> kind;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String?> field;
  final Value<String?> value;
  final Value<Hlc> hlc;
  final Value<Hlc?> previousHlc;
  final Value<int> rowid;
  const OperationQueueTableCompanion({
    this.id = const Value.absent(),
    this.actionId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.kind = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.field = const Value.absent(),
    this.value = const Value.absent(),
    this.hlc = const Value.absent(),
    this.previousHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OperationQueueTableCompanion.insert({
    required String id,
    required String actionId,
    required String authorId,
    required OperationKind kind,
    required String entityType,
    required String entityId,
    this.field = const Value.absent(),
    this.value = const Value.absent(),
    required Hlc hlc,
    this.previousHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       actionId = Value(actionId),
       authorId = Value(authorId),
       kind = Value(kind),
       entityType = Value(entityType),
       entityId = Value(entityId),
       hlc = Value(hlc);
  static Insertable<QueuedOperation> custom({
    Expression<String>? id,
    Expression<String>? actionId,
    Expression<String>? authorId,
    Expression<String>? kind,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? field,
    Expression<String>? value,
    Expression<String>? hlc,
    Expression<String>? previousHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actionId != null) 'action_id': actionId,
      if (authorId != null) 'author_id': authorId,
      if (kind != null) 'kind': kind,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (field != null) 'field': field,
      if (value != null) 'value': value,
      if (hlc != null) 'hlc': hlc,
      if (previousHlc != null) 'previous_hlc': previousHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OperationQueueTableCompanion copyWith({
    Value<String>? id,
    Value<String>? actionId,
    Value<String>? authorId,
    Value<OperationKind>? kind,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String?>? field,
    Value<String?>? value,
    Value<Hlc>? hlc,
    Value<Hlc?>? previousHlc,
    Value<int>? rowid,
  }) {
    return OperationQueueTableCompanion(
      id: id ?? this.id,
      actionId: actionId ?? this.actionId,
      authorId: authorId ?? this.authorId,
      kind: kind ?? this.kind,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      field: field ?? this.field,
      value: value ?? this.value,
      hlc: hlc ?? this.hlc,
      previousHlc: previousHlc ?? this.previousHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actionId.present) {
      map['action_id'] = Variable<String>(actionId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $OperationQueueTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (field.present) {
      map['field'] = Variable<String>(field.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (hlc.present) {
      map['hlc'] = Variable<String>(
        $OperationQueueTableTable.$converterhlc.toSql(hlc.value),
      );
    }
    if (previousHlc.present) {
      map['previous_hlc'] = Variable<String>(
        $OperationQueueTableTable.$converterpreviousHlcn.toSql(
          previousHlc.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperationQueueTableCompanion(')
          ..write('id: $id, ')
          ..write('actionId: $actionId, ')
          ..write('authorId: $authorId, ')
          ..write('kind: $kind, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('field: $field, ')
          ..write('value: $value, ')
          ..write('hlc: $hlc, ')
          ..write('previousHlc: $previousHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceStateTableTable extends DeviceStateTable
    with TableInfo<$DeviceStateTableTable, DeviceState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceStateTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => 1,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc?, String> lastHlc =
      GeneratedColumn<String>(
        'last_hlc',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Hlc?>($DeviceStateTableTable.$converterlastHlcn);
  static const VerificationMeta _lastServerSequenceMeta =
      const VerificationMeta('lastServerSequence');
  @override
  late final GeneratedColumn<int> lastServerSequence = GeneratedColumn<int>(
    'last_server_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  static const VerificationMeta _instanceUrlMeta = const VerificationMeta(
    'instanceUrl',
  );
  @override
  late final GeneratedColumn<String> instanceUrl = GeneratedColumn<String>(
    'instance_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deviceId,
    lastHlc,
    lastServerSequence,
    instanceUrl,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('last_server_sequence')) {
      context.handle(
        _lastServerSequenceMeta,
        lastServerSequence.isAcceptableOrUnknown(
          data['last_server_sequence']!,
          _lastServerSequenceMeta,
        ),
      );
    }
    if (data.containsKey('instance_url')) {
      context.handle(
        _instanceUrlMeta,
        instanceUrl.isAcceptableOrUnknown(
          data['instance_url']!,
          _instanceUrlMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeviceState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      lastHlc: $DeviceStateTableTable.$converterlastHlcn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_hlc'],
        ),
      ),
      lastServerSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_server_sequence'],
      )!,
      instanceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instance_url'],
      ),
    );
  }

  @override
  $DeviceStateTableTable createAlias(String alias) {
    return $DeviceStateTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Hlc, String> $converterlastHlc = const HlcConverter();
  static TypeConverter<Hlc?, String?> $converterlastHlcn =
      NullAwareTypeConverter.wrap($converterlastHlc);
}

class DeviceState extends DataClass implements Insertable<DeviceState> {
  /// Toujours 1 : la clé primaire interdit ainsi une seconde ligne. La valeur
  /// vient du code, car SQLite ignore le DEFAULT d’une clé primaire entière.
  final int id;

  /// ULID de l’appareil, qui ne change plus une fois créé (CLAUDE.md §7).
  final String deviceId;

  /// Dernier HLC créé ou reçu, vide tant qu’il n’y en a aucun.
  final Hlc? lastHlc;

  /// Numéro de séquence de la dernière opération du serveur appliquée à la
  /// base locale, 0 s’il n’y en a aucune.
  final int lastServerSequence;

  /// Instance d’où viennent les données de la base, vide avant la première
  /// connexion. La session ne suffit pas à le savoir : elle peut être perdue
  /// sans que la base le soit.
  final String? instanceUrl;
  const DeviceState({
    required this.id,
    required this.deviceId,
    this.lastHlc,
    required this.lastServerSequence,
    this.instanceUrl,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || lastHlc != null) {
      map['last_hlc'] = Variable<String>(
        $DeviceStateTableTable.$converterlastHlcn.toSql(lastHlc),
      );
    }
    map['last_server_sequence'] = Variable<int>(lastServerSequence);
    if (!nullToAbsent || instanceUrl != null) {
      map['instance_url'] = Variable<String>(instanceUrl);
    }
    return map;
  }

  DeviceStateTableCompanion toCompanion(bool nullToAbsent) {
    return DeviceStateTableCompanion(
      id: Value(id),
      deviceId: Value(deviceId),
      lastHlc: lastHlc == null && nullToAbsent
          ? const Value.absent()
          : Value(lastHlc),
      lastServerSequence: Value(lastServerSequence),
      instanceUrl: instanceUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(instanceUrl),
    );
  }

  factory DeviceState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceState(
      id: serializer.fromJson<int>(json['id']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      lastHlc: serializer.fromJson<Hlc?>(json['lastHlc']),
      lastServerSequence: serializer.fromJson<int>(json['lastServerSequence']),
      instanceUrl: serializer.fromJson<String?>(json['instanceUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deviceId': serializer.toJson<String>(deviceId),
      'lastHlc': serializer.toJson<Hlc?>(lastHlc),
      'lastServerSequence': serializer.toJson<int>(lastServerSequence),
      'instanceUrl': serializer.toJson<String?>(instanceUrl),
    };
  }

  DeviceState copyWith({
    int? id,
    String? deviceId,
    Value<Hlc?> lastHlc = const Value.absent(),
    int? lastServerSequence,
    Value<String?> instanceUrl = const Value.absent(),
  }) => DeviceState(
    id: id ?? this.id,
    deviceId: deviceId ?? this.deviceId,
    lastHlc: lastHlc.present ? lastHlc.value : this.lastHlc,
    lastServerSequence: lastServerSequence ?? this.lastServerSequence,
    instanceUrl: instanceUrl.present ? instanceUrl.value : this.instanceUrl,
  );
  DeviceState copyWithCompanion(DeviceStateTableCompanion data) {
    return DeviceState(
      id: data.id.present ? data.id.value : this.id,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      lastHlc: data.lastHlc.present ? data.lastHlc.value : this.lastHlc,
      lastServerSequence: data.lastServerSequence.present
          ? data.lastServerSequence.value
          : this.lastServerSequence,
      instanceUrl: data.instanceUrl.present
          ? data.instanceUrl.value
          : this.instanceUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceState(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('lastHlc: $lastHlc, ')
          ..write('lastServerSequence: $lastServerSequence, ')
          ..write('instanceUrl: $instanceUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deviceId, lastHlc, lastServerSequence, instanceUrl);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceState &&
          other.id == this.id &&
          other.deviceId == this.deviceId &&
          other.lastHlc == this.lastHlc &&
          other.lastServerSequence == this.lastServerSequence &&
          other.instanceUrl == this.instanceUrl);
}

class DeviceStateTableCompanion extends UpdateCompanion<DeviceState> {
  final Value<int> id;
  final Value<String> deviceId;
  final Value<Hlc?> lastHlc;
  final Value<int> lastServerSequence;
  final Value<String?> instanceUrl;
  const DeviceStateTableCompanion({
    this.id = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.lastHlc = const Value.absent(),
    this.lastServerSequence = const Value.absent(),
    this.instanceUrl = const Value.absent(),
  });
  DeviceStateTableCompanion.insert({
    this.id = const Value.absent(),
    required String deviceId,
    this.lastHlc = const Value.absent(),
    this.lastServerSequence = const Value.absent(),
    this.instanceUrl = const Value.absent(),
  }) : deviceId = Value(deviceId);
  static Insertable<DeviceState> custom({
    Expression<int>? id,
    Expression<String>? deviceId,
    Expression<String>? lastHlc,
    Expression<int>? lastServerSequence,
    Expression<String>? instanceUrl,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deviceId != null) 'device_id': deviceId,
      if (lastHlc != null) 'last_hlc': lastHlc,
      if (lastServerSequence != null)
        'last_server_sequence': lastServerSequence,
      if (instanceUrl != null) 'instance_url': instanceUrl,
    });
  }

  DeviceStateTableCompanion copyWith({
    Value<int>? id,
    Value<String>? deviceId,
    Value<Hlc?>? lastHlc,
    Value<int>? lastServerSequence,
    Value<String?>? instanceUrl,
  }) {
    return DeviceStateTableCompanion(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      lastHlc: lastHlc ?? this.lastHlc,
      lastServerSequence: lastServerSequence ?? this.lastServerSequence,
      instanceUrl: instanceUrl ?? this.instanceUrl,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (lastHlc.present) {
      map['last_hlc'] = Variable<String>(
        $DeviceStateTableTable.$converterlastHlcn.toSql(lastHlc.value),
      );
    }
    if (lastServerSequence.present) {
      map['last_server_sequence'] = Variable<int>(lastServerSequence.value);
    }
    if (instanceUrl.present) {
      map['instance_url'] = Variable<String>(instanceUrl.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceStateTableCompanion(')
          ..write('id: $id, ')
          ..write('deviceId: $deviceId, ')
          ..write('lastHlc: $lastHlc, ')
          ..write('lastServerSequence: $lastServerSequence, ')
          ..write('instanceUrl: $instanceUrl')
          ..write(')'))
        .toString();
  }
}

class $OrphanTombstoneTableTable extends OrphanTombstoneTable
    with TableInfo<$OrphanTombstoneTableTable, OrphanTombstone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrphanTombstoneTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Hlc, String> deletedHlc =
      GeneratedColumn<String>(
        'deleted_hlc',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Hlc>($OrphanTombstoneTableTable.$converterdeletedHlc);
  @override
  List<GeneratedColumn> get $columns => [
    entityId,
    entityType,
    deletedAt,
    deletedHlc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'orphan_tombstone';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrphanTombstone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entityId};
  @override
  OrphanTombstone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrphanTombstone(
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      )!,
      deletedHlc: $OrphanTombstoneTableTable.$converterdeletedHlc.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}deleted_hlc'],
        )!,
      ),
    );
  }

  @override
  $OrphanTombstoneTableTable createAlias(String alias) {
    return $OrphanTombstoneTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Hlc, String> $converterdeletedHlc = const HlcConverter();
}

class OrphanTombstone extends DataClass implements Insertable<OrphanTombstone> {
  final String entityId;

  /// Type de l’entité dans le protocole.
  final String entityType;
  final DateTime deletedAt;
  final Hlc deletedHlc;
  const OrphanTombstone({
    required this.entityId,
    required this.entityType,
    required this.deletedAt,
    required this.deletedHlc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity_id'] = Variable<String>(entityId);
    map['entity_type'] = Variable<String>(entityType);
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    {
      map['deleted_hlc'] = Variable<String>(
        $OrphanTombstoneTableTable.$converterdeletedHlc.toSql(deletedHlc),
      );
    }
    return map;
  }

  OrphanTombstoneTableCompanion toCompanion(bool nullToAbsent) {
    return OrphanTombstoneTableCompanion(
      entityId: Value(entityId),
      entityType: Value(entityType),
      deletedAt: Value(deletedAt),
      deletedHlc: Value(deletedHlc),
    );
  }

  factory OrphanTombstone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrphanTombstone(
      entityId: serializer.fromJson<String>(json['entityId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
      deletedHlc: serializer.fromJson<Hlc>(json['deletedHlc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entityId': serializer.toJson<String>(entityId),
      'entityType': serializer.toJson<String>(entityType),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
      'deletedHlc': serializer.toJson<Hlc>(deletedHlc),
    };
  }

  OrphanTombstone copyWith({
    String? entityId,
    String? entityType,
    DateTime? deletedAt,
    Hlc? deletedHlc,
  }) => OrphanTombstone(
    entityId: entityId ?? this.entityId,
    entityType: entityType ?? this.entityType,
    deletedAt: deletedAt ?? this.deletedAt,
    deletedHlc: deletedHlc ?? this.deletedHlc,
  );
  OrphanTombstone copyWithCompanion(OrphanTombstoneTableCompanion data) {
    return OrphanTombstone(
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deletedHlc: data.deletedHlc.present
          ? data.deletedHlc.value
          : this.deletedHlc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrphanTombstone(')
          ..write('entityId: $entityId, ')
          ..write('entityType: $entityType, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entityId, entityType, deletedAt, deletedHlc);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrphanTombstone &&
          other.entityId == this.entityId &&
          other.entityType == this.entityType &&
          other.deletedAt == this.deletedAt &&
          other.deletedHlc == this.deletedHlc);
}

class OrphanTombstoneTableCompanion extends UpdateCompanion<OrphanTombstone> {
  final Value<String> entityId;
  final Value<String> entityType;
  final Value<DateTime> deletedAt;
  final Value<Hlc> deletedHlc;
  final Value<int> rowid;
  const OrphanTombstoneTableCompanion({
    this.entityId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deletedHlc = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrphanTombstoneTableCompanion.insert({
    required String entityId,
    required String entityType,
    required DateTime deletedAt,
    required Hlc deletedHlc,
    this.rowid = const Value.absent(),
  }) : entityId = Value(entityId),
       entityType = Value(entityType),
       deletedAt = Value(deletedAt),
       deletedHlc = Value(deletedHlc);
  static Insertable<OrphanTombstone> custom({
    Expression<String>? entityId,
    Expression<String>? entityType,
    Expression<DateTime>? deletedAt,
    Expression<String>? deletedHlc,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entityId != null) 'entity_id': entityId,
      if (entityType != null) 'entity_type': entityType,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deletedHlc != null) 'deleted_hlc': deletedHlc,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrphanTombstoneTableCompanion copyWith({
    Value<String>? entityId,
    Value<String>? entityType,
    Value<DateTime>? deletedAt,
    Value<Hlc>? deletedHlc,
    Value<int>? rowid,
  }) {
    return OrphanTombstoneTableCompanion(
      entityId: entityId ?? this.entityId,
      entityType: entityType ?? this.entityType,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedHlc: deletedHlc ?? this.deletedHlc,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (deletedHlc.present) {
      map['deleted_hlc'] = Variable<String>(
        $OrphanTombstoneTableTable.$converterdeletedHlc.toSql(deletedHlc.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrphanTombstoneTableCompanion(')
          ..write('entityId: $entityId, ')
          ..write('entityType: $entityType, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deletedHlc: $deletedHlc, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HouseholdMemberTableTable extends HouseholdMemberTable
    with TableInfo<$HouseholdMemberTableTable, HouseholdMember> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HouseholdMemberTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'household_member';
  @override
  VerificationContext validateIntegrity(
    Insertable<HouseholdMember> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HouseholdMember map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HouseholdMember(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $HouseholdMemberTableTable createAlias(String alias) {
    return $HouseholdMemberTableTable(attachedDatabase, alias);
  }
}

class HouseholdMember extends DataClass implements Insertable<HouseholdMember> {
  final String id;
  final String name;
  const HouseholdMember({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  HouseholdMemberTableCompanion toCompanion(bool nullToAbsent) {
    return HouseholdMemberTableCompanion(id: Value(id), name: Value(name));
  }

  factory HouseholdMember.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HouseholdMember(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  HouseholdMember copyWith({String? id, String? name}) =>
      HouseholdMember(id: id ?? this.id, name: name ?? this.name);
  HouseholdMember copyWithCompanion(HouseholdMemberTableCompanion data) {
    return HouseholdMember(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdMember(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HouseholdMember &&
          other.id == this.id &&
          other.name == this.name);
}

class HouseholdMemberTableCompanion extends UpdateCompanion<HouseholdMember> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> rowid;
  const HouseholdMemberTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HouseholdMemberTableCompanion.insert({
    required String id,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<HouseholdMember> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HouseholdMemberTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return HouseholdMemberTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdMemberTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$GollistDatabase extends GeneratedDatabase {
  _$GollistDatabase(QueryExecutor e) : super(e);
  late final $ShoppingListTableTable shoppingListTable =
      $ShoppingListTableTable(this);
  late final $CategoryTableTable categoryTable = $CategoryTableTable(this);
  late final $ItemTableTable itemTable = $ItemTableTable(this);
  late final $OperationQueueTableTable operationQueueTable =
      $OperationQueueTableTable(this);
  late final $DeviceStateTableTable deviceStateTable = $DeviceStateTableTable(
    this,
  );
  late final $OrphanTombstoneTableTable orphanTombstoneTable =
      $OrphanTombstoneTableTable(this);
  late final $HouseholdMemberTableTable householdMemberTable =
      $HouseholdMemberTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    shoppingListTable,
    categoryTable,
    itemTable,
    operationQueueTable,
    deviceStateTable,
    orphanTombstoneTable,
    householdMemberTable,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}
