// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $TracksTable extends Tracks with TableInfo<$TracksTable, Track> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _gunungIdMeta = const VerificationMeta('gunungId');
  @override
  late final GeneratedColumn<String> gunungId = GeneratedColumn<String>(
    'gunung_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jalurNaikIdMeta = const VerificationMeta('jalurNaikId');
  @override
  late final GeneratedColumn<String> jalurNaikId = GeneratedColumn<String>(
    'jalur_naik_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jalurTurunIdMeta = const VerificationMeta('jalurTurunId');
  @override
  late final GeneratedColumn<String> jalurTurunId = GeneratedColumn<String>(
    'jalur_turun_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mulaiMeta = const VerificationMeta('mulai');
  @override
  late final GeneratedColumn<DateTime> mulai = GeneratedColumn<DateTime>(
    'mulai',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _selesaiMeta = const VerificationMeta('selesai');
  @override
  late final GeneratedColumn<DateTime> selesai = GeneratedColumn<DateTime>(
    'selesai',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jedaDetikMeta = const VerificationMeta('jedaDetik');
  @override
  late final GeneratedColumn<int> jedaDetik = GeneratedColumn<int>(
    'jeda_detik',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _jarakMMeta = const VerificationMeta('jarakM');
  @override
  late final GeneratedColumn<double> jarakM = GeneratedColumn<double>(
    'jarak_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _naikMMeta = const VerificationMeta('naikM');
  @override
  late final GeneratedColumn<double> naikM = GeneratedColumn<double>(
    'naik_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _turunMMeta = const VerificationMeta('turunM');
  @override
  late final GeneratedColumn<double> turunM = GeneratedColumn<double>(
    'turun_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _elevasiMaksMeta = const VerificationMeta('elevasiMaks');
  @override
  late final GeneratedColumn<double> elevasiMaks = GeneratedColumn<double>(
    'elevasi_maks',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jumlahPeringatanMeta = const VerificationMeta('jumlahPeringatan');
  @override
  late final GeneratedColumn<int> jumlahPeringatan = GeneratedColumn<int>(
    'jumlah_peringatan',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusSinkronMeta = const VerificationMeta('statusSinkron');
  @override
  late final GeneratedColumn<String> statusSinkron = GeneratedColumn<String>(
    'status_sinkron',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(StatusSinkron.pending),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gunungId,
    jalurNaikId,
    jalurTurunId,
    mulai,
    selesai,
    jedaDetik,
    jarakM,
    naikM,
    turunM,
    elevasiMaks,
    jumlahPeringatan,
    statusSinkron,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracks';
  @override
  VerificationContext validateIntegrity(Insertable<Track> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('gunung_id')) {
      context.handle(_gunungIdMeta, gunungId.isAcceptableOrUnknown(data['gunung_id']!, _gunungIdMeta));
    }
    if (data.containsKey('jalur_naik_id')) {
      context.handle(_jalurNaikIdMeta, jalurNaikId.isAcceptableOrUnknown(data['jalur_naik_id']!, _jalurNaikIdMeta));
    }
    if (data.containsKey('jalur_turun_id')) {
      context.handle(_jalurTurunIdMeta, jalurTurunId.isAcceptableOrUnknown(data['jalur_turun_id']!, _jalurTurunIdMeta));
    }
    if (data.containsKey('mulai')) {
      context.handle(_mulaiMeta, mulai.isAcceptableOrUnknown(data['mulai']!, _mulaiMeta));
    } else if (isInserting) {
      context.missing(_mulaiMeta);
    }
    if (data.containsKey('selesai')) {
      context.handle(_selesaiMeta, selesai.isAcceptableOrUnknown(data['selesai']!, _selesaiMeta));
    }
    if (data.containsKey('jeda_detik')) {
      context.handle(_jedaDetikMeta, jedaDetik.isAcceptableOrUnknown(data['jeda_detik']!, _jedaDetikMeta));
    }
    if (data.containsKey('jarak_m')) {
      context.handle(_jarakMMeta, jarakM.isAcceptableOrUnknown(data['jarak_m']!, _jarakMMeta));
    }
    if (data.containsKey('naik_m')) {
      context.handle(_naikMMeta, naikM.isAcceptableOrUnknown(data['naik_m']!, _naikMMeta));
    }
    if (data.containsKey('turun_m')) {
      context.handle(_turunMMeta, turunM.isAcceptableOrUnknown(data['turun_m']!, _turunMMeta));
    }
    if (data.containsKey('elevasi_maks')) {
      context.handle(_elevasiMaksMeta, elevasiMaks.isAcceptableOrUnknown(data['elevasi_maks']!, _elevasiMaksMeta));
    }
    if (data.containsKey('jumlah_peringatan')) {
      context.handle(
        _jumlahPeringatanMeta,
        jumlahPeringatan.isAcceptableOrUnknown(data['jumlah_peringatan']!, _jumlahPeringatanMeta),
      );
    }
    if (data.containsKey('status_sinkron')) {
      context.handle(
        _statusSinkronMeta,
        statusSinkron.isAcceptableOrUnknown(data['status_sinkron']!, _statusSinkronMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Track map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Track(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      gunungId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gunung_id']),
      jalurNaikId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}jalur_naik_id']),
      jalurTurunId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}jalur_turun_id']),
      mulai: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}mulai'])!,
      selesai: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}selesai']),
      jedaDetik: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}jeda_detik'])!,
      jarakM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}jarak_m'])!,
      naikM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}naik_m'])!,
      turunM: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}turun_m'])!,
      elevasiMaks: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}elevasi_maks']),
      jumlahPeringatan: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jumlah_peringatan'],
      )!,
      statusSinkron: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status_sinkron'])!,
    );
  }

  @override
  $TracksTable createAlias(String alias) {
    return $TracksTable(attachedDatabase, alias);
  }
}

class Track extends DataClass implements Insertable<Track> {
  final int id;
  final String? gunungId;
  final String? jalurNaikId;
  final String? jalurTurunId;
  final DateTime mulai;
  final DateTime? selesai;

  /// Total waktu dijeda (detik), untuk menghitung waktu bergerak.
  final int jedaDetik;
  final double jarakM;
  final double naikM;
  final double turunM;
  final double? elevasiMaks;
  final int jumlahPeringatan;
  final String statusSinkron;
  const Track({
    required this.id,
    this.gunungId,
    this.jalurNaikId,
    this.jalurTurunId,
    required this.mulai,
    this.selesai,
    required this.jedaDetik,
    required this.jarakM,
    required this.naikM,
    required this.turunM,
    this.elevasiMaks,
    required this.jumlahPeringatan,
    required this.statusSinkron,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || gunungId != null) {
      map['gunung_id'] = Variable<String>(gunungId);
    }
    if (!nullToAbsent || jalurNaikId != null) {
      map['jalur_naik_id'] = Variable<String>(jalurNaikId);
    }
    if (!nullToAbsent || jalurTurunId != null) {
      map['jalur_turun_id'] = Variable<String>(jalurTurunId);
    }
    map['mulai'] = Variable<DateTime>(mulai);
    if (!nullToAbsent || selesai != null) {
      map['selesai'] = Variable<DateTime>(selesai);
    }
    map['jeda_detik'] = Variable<int>(jedaDetik);
    map['jarak_m'] = Variable<double>(jarakM);
    map['naik_m'] = Variable<double>(naikM);
    map['turun_m'] = Variable<double>(turunM);
    if (!nullToAbsent || elevasiMaks != null) {
      map['elevasi_maks'] = Variable<double>(elevasiMaks);
    }
    map['jumlah_peringatan'] = Variable<int>(jumlahPeringatan);
    map['status_sinkron'] = Variable<String>(statusSinkron);
    return map;
  }

  TracksCompanion toCompanion(bool nullToAbsent) {
    return TracksCompanion(
      id: Value(id),
      gunungId: gunungId == null && nullToAbsent ? const Value.absent() : Value(gunungId),
      jalurNaikId: jalurNaikId == null && nullToAbsent ? const Value.absent() : Value(jalurNaikId),
      jalurTurunId: jalurTurunId == null && nullToAbsent ? const Value.absent() : Value(jalurTurunId),
      mulai: Value(mulai),
      selesai: selesai == null && nullToAbsent ? const Value.absent() : Value(selesai),
      jedaDetik: Value(jedaDetik),
      jarakM: Value(jarakM),
      naikM: Value(naikM),
      turunM: Value(turunM),
      elevasiMaks: elevasiMaks == null && nullToAbsent ? const Value.absent() : Value(elevasiMaks),
      jumlahPeringatan: Value(jumlahPeringatan),
      statusSinkron: Value(statusSinkron),
    );
  }

  factory Track.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Track(
      id: serializer.fromJson<int>(json['id']),
      gunungId: serializer.fromJson<String?>(json['gunungId']),
      jalurNaikId: serializer.fromJson<String?>(json['jalurNaikId']),
      jalurTurunId: serializer.fromJson<String?>(json['jalurTurunId']),
      mulai: serializer.fromJson<DateTime>(json['mulai']),
      selesai: serializer.fromJson<DateTime?>(json['selesai']),
      jedaDetik: serializer.fromJson<int>(json['jedaDetik']),
      jarakM: serializer.fromJson<double>(json['jarakM']),
      naikM: serializer.fromJson<double>(json['naikM']),
      turunM: serializer.fromJson<double>(json['turunM']),
      elevasiMaks: serializer.fromJson<double?>(json['elevasiMaks']),
      jumlahPeringatan: serializer.fromJson<int>(json['jumlahPeringatan']),
      statusSinkron: serializer.fromJson<String>(json['statusSinkron']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gunungId': serializer.toJson<String?>(gunungId),
      'jalurNaikId': serializer.toJson<String?>(jalurNaikId),
      'jalurTurunId': serializer.toJson<String?>(jalurTurunId),
      'mulai': serializer.toJson<DateTime>(mulai),
      'selesai': serializer.toJson<DateTime?>(selesai),
      'jedaDetik': serializer.toJson<int>(jedaDetik),
      'jarakM': serializer.toJson<double>(jarakM),
      'naikM': serializer.toJson<double>(naikM),
      'turunM': serializer.toJson<double>(turunM),
      'elevasiMaks': serializer.toJson<double?>(elevasiMaks),
      'jumlahPeringatan': serializer.toJson<int>(jumlahPeringatan),
      'statusSinkron': serializer.toJson<String>(statusSinkron),
    };
  }

  Track copyWith({
    int? id,
    Value<String?> gunungId = const Value.absent(),
    Value<String?> jalurNaikId = const Value.absent(),
    Value<String?> jalurTurunId = const Value.absent(),
    DateTime? mulai,
    Value<DateTime?> selesai = const Value.absent(),
    int? jedaDetik,
    double? jarakM,
    double? naikM,
    double? turunM,
    Value<double?> elevasiMaks = const Value.absent(),
    int? jumlahPeringatan,
    String? statusSinkron,
  }) => Track(
    id: id ?? this.id,
    gunungId: gunungId.present ? gunungId.value : this.gunungId,
    jalurNaikId: jalurNaikId.present ? jalurNaikId.value : this.jalurNaikId,
    jalurTurunId: jalurTurunId.present ? jalurTurunId.value : this.jalurTurunId,
    mulai: mulai ?? this.mulai,
    selesai: selesai.present ? selesai.value : this.selesai,
    jedaDetik: jedaDetik ?? this.jedaDetik,
    jarakM: jarakM ?? this.jarakM,
    naikM: naikM ?? this.naikM,
    turunM: turunM ?? this.turunM,
    elevasiMaks: elevasiMaks.present ? elevasiMaks.value : this.elevasiMaks,
    jumlahPeringatan: jumlahPeringatan ?? this.jumlahPeringatan,
    statusSinkron: statusSinkron ?? this.statusSinkron,
  );
  Track copyWithCompanion(TracksCompanion data) {
    return Track(
      id: data.id.present ? data.id.value : this.id,
      gunungId: data.gunungId.present ? data.gunungId.value : this.gunungId,
      jalurNaikId: data.jalurNaikId.present ? data.jalurNaikId.value : this.jalurNaikId,
      jalurTurunId: data.jalurTurunId.present ? data.jalurTurunId.value : this.jalurTurunId,
      mulai: data.mulai.present ? data.mulai.value : this.mulai,
      selesai: data.selesai.present ? data.selesai.value : this.selesai,
      jedaDetik: data.jedaDetik.present ? data.jedaDetik.value : this.jedaDetik,
      jarakM: data.jarakM.present ? data.jarakM.value : this.jarakM,
      naikM: data.naikM.present ? data.naikM.value : this.naikM,
      turunM: data.turunM.present ? data.turunM.value : this.turunM,
      elevasiMaks: data.elevasiMaks.present ? data.elevasiMaks.value : this.elevasiMaks,
      jumlahPeringatan: data.jumlahPeringatan.present ? data.jumlahPeringatan.value : this.jumlahPeringatan,
      statusSinkron: data.statusSinkron.present ? data.statusSinkron.value : this.statusSinkron,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Track(')
          ..write('id: $id, ')
          ..write('gunungId: $gunungId, ')
          ..write('jalurNaikId: $jalurNaikId, ')
          ..write('jalurTurunId: $jalurTurunId, ')
          ..write('mulai: $mulai, ')
          ..write('selesai: $selesai, ')
          ..write('jedaDetik: $jedaDetik, ')
          ..write('jarakM: $jarakM, ')
          ..write('naikM: $naikM, ')
          ..write('turunM: $turunM, ')
          ..write('elevasiMaks: $elevasiMaks, ')
          ..write('jumlahPeringatan: $jumlahPeringatan, ')
          ..write('statusSinkron: $statusSinkron')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    gunungId,
    jalurNaikId,
    jalurTurunId,
    mulai,
    selesai,
    jedaDetik,
    jarakM,
    naikM,
    turunM,
    elevasiMaks,
    jumlahPeringatan,
    statusSinkron,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Track &&
          other.id == this.id &&
          other.gunungId == this.gunungId &&
          other.jalurNaikId == this.jalurNaikId &&
          other.jalurTurunId == this.jalurTurunId &&
          other.mulai == this.mulai &&
          other.selesai == this.selesai &&
          other.jedaDetik == this.jedaDetik &&
          other.jarakM == this.jarakM &&
          other.naikM == this.naikM &&
          other.turunM == this.turunM &&
          other.elevasiMaks == this.elevasiMaks &&
          other.jumlahPeringatan == this.jumlahPeringatan &&
          other.statusSinkron == this.statusSinkron);
}

class TracksCompanion extends UpdateCompanion<Track> {
  final Value<int> id;
  final Value<String?> gunungId;
  final Value<String?> jalurNaikId;
  final Value<String?> jalurTurunId;
  final Value<DateTime> mulai;
  final Value<DateTime?> selesai;
  final Value<int> jedaDetik;
  final Value<double> jarakM;
  final Value<double> naikM;
  final Value<double> turunM;
  final Value<double?> elevasiMaks;
  final Value<int> jumlahPeringatan;
  final Value<String> statusSinkron;
  const TracksCompanion({
    this.id = const Value.absent(),
    this.gunungId = const Value.absent(),
    this.jalurNaikId = const Value.absent(),
    this.jalurTurunId = const Value.absent(),
    this.mulai = const Value.absent(),
    this.selesai = const Value.absent(),
    this.jedaDetik = const Value.absent(),
    this.jarakM = const Value.absent(),
    this.naikM = const Value.absent(),
    this.turunM = const Value.absent(),
    this.elevasiMaks = const Value.absent(),
    this.jumlahPeringatan = const Value.absent(),
    this.statusSinkron = const Value.absent(),
  });
  TracksCompanion.insert({
    this.id = const Value.absent(),
    this.gunungId = const Value.absent(),
    this.jalurNaikId = const Value.absent(),
    this.jalurTurunId = const Value.absent(),
    required DateTime mulai,
    this.selesai = const Value.absent(),
    this.jedaDetik = const Value.absent(),
    this.jarakM = const Value.absent(),
    this.naikM = const Value.absent(),
    this.turunM = const Value.absent(),
    this.elevasiMaks = const Value.absent(),
    this.jumlahPeringatan = const Value.absent(),
    this.statusSinkron = const Value.absent(),
  }) : mulai = Value(mulai);
  static Insertable<Track> custom({
    Expression<int>? id,
    Expression<String>? gunungId,
    Expression<String>? jalurNaikId,
    Expression<String>? jalurTurunId,
    Expression<DateTime>? mulai,
    Expression<DateTime>? selesai,
    Expression<int>? jedaDetik,
    Expression<double>? jarakM,
    Expression<double>? naikM,
    Expression<double>? turunM,
    Expression<double>? elevasiMaks,
    Expression<int>? jumlahPeringatan,
    Expression<String>? statusSinkron,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gunungId != null) 'gunung_id': gunungId,
      if (jalurNaikId != null) 'jalur_naik_id': jalurNaikId,
      if (jalurTurunId != null) 'jalur_turun_id': jalurTurunId,
      if (mulai != null) 'mulai': mulai,
      if (selesai != null) 'selesai': selesai,
      if (jedaDetik != null) 'jeda_detik': jedaDetik,
      if (jarakM != null) 'jarak_m': jarakM,
      if (naikM != null) 'naik_m': naikM,
      if (turunM != null) 'turun_m': turunM,
      if (elevasiMaks != null) 'elevasi_maks': elevasiMaks,
      if (jumlahPeringatan != null) 'jumlah_peringatan': jumlahPeringatan,
      if (statusSinkron != null) 'status_sinkron': statusSinkron,
    });
  }

  TracksCompanion copyWith({
    Value<int>? id,
    Value<String?>? gunungId,
    Value<String?>? jalurNaikId,
    Value<String?>? jalurTurunId,
    Value<DateTime>? mulai,
    Value<DateTime?>? selesai,
    Value<int>? jedaDetik,
    Value<double>? jarakM,
    Value<double>? naikM,
    Value<double>? turunM,
    Value<double?>? elevasiMaks,
    Value<int>? jumlahPeringatan,
    Value<String>? statusSinkron,
  }) {
    return TracksCompanion(
      id: id ?? this.id,
      gunungId: gunungId ?? this.gunungId,
      jalurNaikId: jalurNaikId ?? this.jalurNaikId,
      jalurTurunId: jalurTurunId ?? this.jalurTurunId,
      mulai: mulai ?? this.mulai,
      selesai: selesai ?? this.selesai,
      jedaDetik: jedaDetik ?? this.jedaDetik,
      jarakM: jarakM ?? this.jarakM,
      naikM: naikM ?? this.naikM,
      turunM: turunM ?? this.turunM,
      elevasiMaks: elevasiMaks ?? this.elevasiMaks,
      jumlahPeringatan: jumlahPeringatan ?? this.jumlahPeringatan,
      statusSinkron: statusSinkron ?? this.statusSinkron,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gunungId.present) {
      map['gunung_id'] = Variable<String>(gunungId.value);
    }
    if (jalurNaikId.present) {
      map['jalur_naik_id'] = Variable<String>(jalurNaikId.value);
    }
    if (jalurTurunId.present) {
      map['jalur_turun_id'] = Variable<String>(jalurTurunId.value);
    }
    if (mulai.present) {
      map['mulai'] = Variable<DateTime>(mulai.value);
    }
    if (selesai.present) {
      map['selesai'] = Variable<DateTime>(selesai.value);
    }
    if (jedaDetik.present) {
      map['jeda_detik'] = Variable<int>(jedaDetik.value);
    }
    if (jarakM.present) {
      map['jarak_m'] = Variable<double>(jarakM.value);
    }
    if (naikM.present) {
      map['naik_m'] = Variable<double>(naikM.value);
    }
    if (turunM.present) {
      map['turun_m'] = Variable<double>(turunM.value);
    }
    if (elevasiMaks.present) {
      map['elevasi_maks'] = Variable<double>(elevasiMaks.value);
    }
    if (jumlahPeringatan.present) {
      map['jumlah_peringatan'] = Variable<int>(jumlahPeringatan.value);
    }
    if (statusSinkron.present) {
      map['status_sinkron'] = Variable<String>(statusSinkron.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TracksCompanion(')
          ..write('id: $id, ')
          ..write('gunungId: $gunungId, ')
          ..write('jalurNaikId: $jalurNaikId, ')
          ..write('jalurTurunId: $jalurTurunId, ')
          ..write('mulai: $mulai, ')
          ..write('selesai: $selesai, ')
          ..write('jedaDetik: $jedaDetik, ')
          ..write('jarakM: $jarakM, ')
          ..write('naikM: $naikM, ')
          ..write('turunM: $turunM, ')
          ..write('elevasiMaks: $elevasiMaks, ')
          ..write('jumlahPeringatan: $jumlahPeringatan, ')
          ..write('statusSinkron: $statusSinkron')
          ..write(')'))
        .toString();
  }
}

class $TitikTracksTable extends TitikTracks with TableInfo<$TitikTracksTable, TitikTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TitikTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<int> trackId = GeneratedColumn<int>(
    'track_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elevasiMeta = const VerificationMeta('elevasi');
  @override
  late final GeneratedColumn<double> elevasi = GeneratedColumn<double>(
    'elevasi',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _akurasiMeta = const VerificationMeta('akurasi');
  @override
  late final GeneratedColumn<double> akurasi = GeneratedColumn<double>(
    'akurasi',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waktuMeta = const VerificationMeta('waktu');
  @override
  late final GeneratedColumn<DateTime> waktu = GeneratedColumn<DateTime>(
    'waktu',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, trackId, lat, lon, elevasi, akurasi, waktu];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'titik_tracks';
  @override
  VerificationContext validateIntegrity(Insertable<TitikTrack> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    } else if (isInserting) {
      context.missing(_trackIdMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(_latMeta, lat.isAcceptableOrUnknown(data['lat']!, _latMeta));
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(_lonMeta, lon.isAcceptableOrUnknown(data['lon']!, _lonMeta));
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('elevasi')) {
      context.handle(_elevasiMeta, elevasi.isAcceptableOrUnknown(data['elevasi']!, _elevasiMeta));
    }
    if (data.containsKey('akurasi')) {
      context.handle(_akurasiMeta, akurasi.isAcceptableOrUnknown(data['akurasi']!, _akurasiMeta));
    } else if (isInserting) {
      context.missing(_akurasiMeta);
    }
    if (data.containsKey('waktu')) {
      context.handle(_waktuMeta, waktu.isAcceptableOrUnknown(data['waktu']!, _waktuMeta));
    } else if (isInserting) {
      context.missing(_waktuMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TitikTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TitikTrack(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      trackId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}track_id'])!,
      lat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lat'])!,
      lon: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lon'])!,
      elevasi: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}elevasi']),
      akurasi: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}akurasi'])!,
      waktu: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}waktu'])!,
    );
  }

  @override
  $TitikTracksTable createAlias(String alias) {
    return $TitikTracksTable(attachedDatabase, alias);
  }
}

class TitikTrack extends DataClass implements Insertable<TitikTrack> {
  final int id;
  final int trackId;
  final double lat;
  final double lon;
  final double? elevasi;
  final double akurasi;
  final DateTime waktu;
  const TitikTrack({
    required this.id,
    required this.trackId,
    required this.lat,
    required this.lon,
    this.elevasi,
    required this.akurasi,
    required this.waktu,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['track_id'] = Variable<int>(trackId);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    if (!nullToAbsent || elevasi != null) {
      map['elevasi'] = Variable<double>(elevasi);
    }
    map['akurasi'] = Variable<double>(akurasi);
    map['waktu'] = Variable<DateTime>(waktu);
    return map;
  }

  TitikTracksCompanion toCompanion(bool nullToAbsent) {
    return TitikTracksCompanion(
      id: Value(id),
      trackId: Value(trackId),
      lat: Value(lat),
      lon: Value(lon),
      elevasi: elevasi == null && nullToAbsent ? const Value.absent() : Value(elevasi),
      akurasi: Value(akurasi),
      waktu: Value(waktu),
    );
  }

  factory TitikTrack.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TitikTrack(
      id: serializer.fromJson<int>(json['id']),
      trackId: serializer.fromJson<int>(json['trackId']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      elevasi: serializer.fromJson<double?>(json['elevasi']),
      akurasi: serializer.fromJson<double>(json['akurasi']),
      waktu: serializer.fromJson<DateTime>(json['waktu']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trackId': serializer.toJson<int>(trackId),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'elevasi': serializer.toJson<double?>(elevasi),
      'akurasi': serializer.toJson<double>(akurasi),
      'waktu': serializer.toJson<DateTime>(waktu),
    };
  }

  TitikTrack copyWith({
    int? id,
    int? trackId,
    double? lat,
    double? lon,
    Value<double?> elevasi = const Value.absent(),
    double? akurasi,
    DateTime? waktu,
  }) => TitikTrack(
    id: id ?? this.id,
    trackId: trackId ?? this.trackId,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    elevasi: elevasi.present ? elevasi.value : this.elevasi,
    akurasi: akurasi ?? this.akurasi,
    waktu: waktu ?? this.waktu,
  );
  TitikTrack copyWithCompanion(TitikTracksCompanion data) {
    return TitikTrack(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      elevasi: data.elevasi.present ? data.elevasi.value : this.elevasi,
      akurasi: data.akurasi.present ? data.akurasi.value : this.akurasi,
      waktu: data.waktu.present ? data.waktu.value : this.waktu,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TitikTrack(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('elevasi: $elevasi, ')
          ..write('akurasi: $akurasi, ')
          ..write('waktu: $waktu')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, trackId, lat, lon, elevasi, akurasi, waktu);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TitikTrack &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.elevasi == this.elevasi &&
          other.akurasi == this.akurasi &&
          other.waktu == this.waktu);
}

class TitikTracksCompanion extends UpdateCompanion<TitikTrack> {
  final Value<int> id;
  final Value<int> trackId;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double?> elevasi;
  final Value<double> akurasi;
  final Value<DateTime> waktu;
  const TitikTracksCompanion({
    this.id = const Value.absent(),
    this.trackId = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.elevasi = const Value.absent(),
    this.akurasi = const Value.absent(),
    this.waktu = const Value.absent(),
  });
  TitikTracksCompanion.insert({
    this.id = const Value.absent(),
    required int trackId,
    required double lat,
    required double lon,
    this.elevasi = const Value.absent(),
    required double akurasi,
    required DateTime waktu,
  }) : trackId = Value(trackId),
       lat = Value(lat),
       lon = Value(lon),
       akurasi = Value(akurasi),
       waktu = Value(waktu);
  static Insertable<TitikTrack> custom({
    Expression<int>? id,
    Expression<int>? trackId,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? elevasi,
    Expression<double>? akurasi,
    Expression<DateTime>? waktu,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackId != null) 'track_id': trackId,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (elevasi != null) 'elevasi': elevasi,
      if (akurasi != null) 'akurasi': akurasi,
      if (waktu != null) 'waktu': waktu,
    });
  }

  TitikTracksCompanion copyWith({
    Value<int>? id,
    Value<int>? trackId,
    Value<double>? lat,
    Value<double>? lon,
    Value<double?>? elevasi,
    Value<double>? akurasi,
    Value<DateTime>? waktu,
  }) {
    return TitikTracksCompanion(
      id: id ?? this.id,
      trackId: trackId ?? this.trackId,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      elevasi: elevasi ?? this.elevasi,
      akurasi: akurasi ?? this.akurasi,
      waktu: waktu ?? this.waktu,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trackId.present) {
      map['track_id'] = Variable<int>(trackId.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (elevasi.present) {
      map['elevasi'] = Variable<double>(elevasi.value);
    }
    if (akurasi.present) {
      map['akurasi'] = Variable<double>(akurasi.value);
    }
    if (waktu.present) {
      map['waktu'] = Variable<DateTime>(waktu.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TitikTracksCompanion(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('elevasi: $elevasi, ')
          ..write('akurasi: $akurasi, ')
          ..write('waktu: $waktu')
          ..write(')'))
        .toString();
  }
}

class $WaypointsTable extends Waypoints with TableInfo<$WaypointsTable, Waypoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaypointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _trackIdMeta = const VerificationMeta('trackId');
  @override
  late final GeneratedColumn<int> trackId = GeneratedColumn<int>(
    'track_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES tracks (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _gunungIdMeta = const VerificationMeta('gunungId');
  @override
  late final GeneratedColumn<String> gunungId = GeneratedColumn<String>(
    'gunung_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
    'nama',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kategoriMeta = const VerificationMeta('kategori');
  @override
  late final GeneratedColumn<String> kategori = GeneratedColumn<String>(
    'kategori',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catatanMeta = const VerificationMeta('catatan');
  @override
  late final GeneratedColumn<String> catatan = GeneratedColumn<String>(
    'catatan',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lonMeta = const VerificationMeta('lon');
  @override
  late final GeneratedColumn<double> lon = GeneratedColumn<double>(
    'lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elevasiMeta = const VerificationMeta('elevasi');
  @override
  late final GeneratedColumn<double> elevasi = GeneratedColumn<double>(
    'elevasi',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fotoPathMeta = const VerificationMeta('fotoPath');
  @override
  late final GeneratedColumn<String> fotoPath = GeneratedColumn<String>(
    'foto_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dibuatMeta = const VerificationMeta('dibuat');
  @override
  late final GeneratedColumn<DateTime> dibuat = GeneratedColumn<DateTime>(
    'dibuat',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusSinkronMeta = const VerificationMeta('statusSinkron');
  @override
  late final GeneratedColumn<String> statusSinkron = GeneratedColumn<String>(
    'status_sinkron',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(StatusSinkron.pending),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackId,
    gunungId,
    nama,
    kategori,
    catatan,
    lat,
    lon,
    elevasi,
    fotoPath,
    dibuat,
    statusSinkron,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'waypoints';
  @override
  VerificationContext validateIntegrity(Insertable<Waypoint> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('track_id')) {
      context.handle(_trackIdMeta, trackId.isAcceptableOrUnknown(data['track_id']!, _trackIdMeta));
    }
    if (data.containsKey('gunung_id')) {
      context.handle(_gunungIdMeta, gunungId.isAcceptableOrUnknown(data['gunung_id']!, _gunungIdMeta));
    }
    if (data.containsKey('nama')) {
      context.handle(_namaMeta, nama.isAcceptableOrUnknown(data['nama']!, _namaMeta));
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('kategori')) {
      context.handle(_kategoriMeta, kategori.isAcceptableOrUnknown(data['kategori']!, _kategoriMeta));
    } else if (isInserting) {
      context.missing(_kategoriMeta);
    }
    if (data.containsKey('catatan')) {
      context.handle(_catatanMeta, catatan.isAcceptableOrUnknown(data['catatan']!, _catatanMeta));
    }
    if (data.containsKey('lat')) {
      context.handle(_latMeta, lat.isAcceptableOrUnknown(data['lat']!, _latMeta));
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lon')) {
      context.handle(_lonMeta, lon.isAcceptableOrUnknown(data['lon']!, _lonMeta));
    } else if (isInserting) {
      context.missing(_lonMeta);
    }
    if (data.containsKey('elevasi')) {
      context.handle(_elevasiMeta, elevasi.isAcceptableOrUnknown(data['elevasi']!, _elevasiMeta));
    }
    if (data.containsKey('foto_path')) {
      context.handle(_fotoPathMeta, fotoPath.isAcceptableOrUnknown(data['foto_path']!, _fotoPathMeta));
    }
    if (data.containsKey('dibuat')) {
      context.handle(_dibuatMeta, dibuat.isAcceptableOrUnknown(data['dibuat']!, _dibuatMeta));
    } else if (isInserting) {
      context.missing(_dibuatMeta);
    }
    if (data.containsKey('status_sinkron')) {
      context.handle(
        _statusSinkronMeta,
        statusSinkron.isAcceptableOrUnknown(data['status_sinkron']!, _statusSinkronMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Waypoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Waypoint(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      trackId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}track_id']),
      gunungId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gunung_id']),
      nama: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}nama'])!,
      kategori: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kategori'])!,
      catatan: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}catatan'])!,
      lat: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lat'])!,
      lon: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}lon'])!,
      elevasi: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}elevasi']),
      fotoPath: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}foto_path']),
      dibuat: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}dibuat'])!,
      statusSinkron: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status_sinkron'])!,
    );
  }

  @override
  $WaypointsTable createAlias(String alias) {
    return $WaypointsTable(attachedDatabase, alias);
  }
}

class Waypoint extends DataClass implements Insertable<Waypoint> {
  final int id;
  final int? trackId;

  /// Gunung tempat titik ditandai; titik hanya tampil di peta gunung ini. Null = data lama (versi ≤ 2).
  final String? gunungId;
  final String nama;
  final String kategori;
  final String catatan;
  final double lat;
  final double lon;
  final double? elevasi;
  final String? fotoPath;
  final DateTime dibuat;
  final String statusSinkron;
  const Waypoint({
    required this.id,
    this.trackId,
    this.gunungId,
    required this.nama,
    required this.kategori,
    required this.catatan,
    required this.lat,
    required this.lon,
    this.elevasi,
    this.fotoPath,
    required this.dibuat,
    required this.statusSinkron,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || trackId != null) {
      map['track_id'] = Variable<int>(trackId);
    }
    if (!nullToAbsent || gunungId != null) {
      map['gunung_id'] = Variable<String>(gunungId);
    }
    map['nama'] = Variable<String>(nama);
    map['kategori'] = Variable<String>(kategori);
    map['catatan'] = Variable<String>(catatan);
    map['lat'] = Variable<double>(lat);
    map['lon'] = Variable<double>(lon);
    if (!nullToAbsent || elevasi != null) {
      map['elevasi'] = Variable<double>(elevasi);
    }
    if (!nullToAbsent || fotoPath != null) {
      map['foto_path'] = Variable<String>(fotoPath);
    }
    map['dibuat'] = Variable<DateTime>(dibuat);
    map['status_sinkron'] = Variable<String>(statusSinkron);
    return map;
  }

  WaypointsCompanion toCompanion(bool nullToAbsent) {
    return WaypointsCompanion(
      id: Value(id),
      trackId: trackId == null && nullToAbsent ? const Value.absent() : Value(trackId),
      gunungId: gunungId == null && nullToAbsent ? const Value.absent() : Value(gunungId),
      nama: Value(nama),
      kategori: Value(kategori),
      catatan: Value(catatan),
      lat: Value(lat),
      lon: Value(lon),
      elevasi: elevasi == null && nullToAbsent ? const Value.absent() : Value(elevasi),
      fotoPath: fotoPath == null && nullToAbsent ? const Value.absent() : Value(fotoPath),
      dibuat: Value(dibuat),
      statusSinkron: Value(statusSinkron),
    );
  }

  factory Waypoint.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Waypoint(
      id: serializer.fromJson<int>(json['id']),
      trackId: serializer.fromJson<int?>(json['trackId']),
      gunungId: serializer.fromJson<String?>(json['gunungId']),
      nama: serializer.fromJson<String>(json['nama']),
      kategori: serializer.fromJson<String>(json['kategori']),
      catatan: serializer.fromJson<String>(json['catatan']),
      lat: serializer.fromJson<double>(json['lat']),
      lon: serializer.fromJson<double>(json['lon']),
      elevasi: serializer.fromJson<double?>(json['elevasi']),
      fotoPath: serializer.fromJson<String?>(json['fotoPath']),
      dibuat: serializer.fromJson<DateTime>(json['dibuat']),
      statusSinkron: serializer.fromJson<String>(json['statusSinkron']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'trackId': serializer.toJson<int?>(trackId),
      'gunungId': serializer.toJson<String?>(gunungId),
      'nama': serializer.toJson<String>(nama),
      'kategori': serializer.toJson<String>(kategori),
      'catatan': serializer.toJson<String>(catatan),
      'lat': serializer.toJson<double>(lat),
      'lon': serializer.toJson<double>(lon),
      'elevasi': serializer.toJson<double?>(elevasi),
      'fotoPath': serializer.toJson<String?>(fotoPath),
      'dibuat': serializer.toJson<DateTime>(dibuat),
      'statusSinkron': serializer.toJson<String>(statusSinkron),
    };
  }

  Waypoint copyWith({
    int? id,
    Value<int?> trackId = const Value.absent(),
    Value<String?> gunungId = const Value.absent(),
    String? nama,
    String? kategori,
    String? catatan,
    double? lat,
    double? lon,
    Value<double?> elevasi = const Value.absent(),
    Value<String?> fotoPath = const Value.absent(),
    DateTime? dibuat,
    String? statusSinkron,
  }) => Waypoint(
    id: id ?? this.id,
    trackId: trackId.present ? trackId.value : this.trackId,
    gunungId: gunungId.present ? gunungId.value : this.gunungId,
    nama: nama ?? this.nama,
    kategori: kategori ?? this.kategori,
    catatan: catatan ?? this.catatan,
    lat: lat ?? this.lat,
    lon: lon ?? this.lon,
    elevasi: elevasi.present ? elevasi.value : this.elevasi,
    fotoPath: fotoPath.present ? fotoPath.value : this.fotoPath,
    dibuat: dibuat ?? this.dibuat,
    statusSinkron: statusSinkron ?? this.statusSinkron,
  );
  Waypoint copyWithCompanion(WaypointsCompanion data) {
    return Waypoint(
      id: data.id.present ? data.id.value : this.id,
      trackId: data.trackId.present ? data.trackId.value : this.trackId,
      gunungId: data.gunungId.present ? data.gunungId.value : this.gunungId,
      nama: data.nama.present ? data.nama.value : this.nama,
      kategori: data.kategori.present ? data.kategori.value : this.kategori,
      catatan: data.catatan.present ? data.catatan.value : this.catatan,
      lat: data.lat.present ? data.lat.value : this.lat,
      lon: data.lon.present ? data.lon.value : this.lon,
      elevasi: data.elevasi.present ? data.elevasi.value : this.elevasi,
      fotoPath: data.fotoPath.present ? data.fotoPath.value : this.fotoPath,
      dibuat: data.dibuat.present ? data.dibuat.value : this.dibuat,
      statusSinkron: data.statusSinkron.present ? data.statusSinkron.value : this.statusSinkron,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Waypoint(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('gunungId: $gunungId, ')
          ..write('nama: $nama, ')
          ..write('kategori: $kategori, ')
          ..write('catatan: $catatan, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('elevasi: $elevasi, ')
          ..write('fotoPath: $fotoPath, ')
          ..write('dibuat: $dibuat, ')
          ..write('statusSinkron: $statusSinkron')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, trackId, gunungId, nama, kategori, catatan, lat, lon, elevasi, fotoPath, dibuat, statusSinkron);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Waypoint &&
          other.id == this.id &&
          other.trackId == this.trackId &&
          other.gunungId == this.gunungId &&
          other.nama == this.nama &&
          other.kategori == this.kategori &&
          other.catatan == this.catatan &&
          other.lat == this.lat &&
          other.lon == this.lon &&
          other.elevasi == this.elevasi &&
          other.fotoPath == this.fotoPath &&
          other.dibuat == this.dibuat &&
          other.statusSinkron == this.statusSinkron);
}

class WaypointsCompanion extends UpdateCompanion<Waypoint> {
  final Value<int> id;
  final Value<int?> trackId;
  final Value<String?> gunungId;
  final Value<String> nama;
  final Value<String> kategori;
  final Value<String> catatan;
  final Value<double> lat;
  final Value<double> lon;
  final Value<double?> elevasi;
  final Value<String?> fotoPath;
  final Value<DateTime> dibuat;
  final Value<String> statusSinkron;
  const WaypointsCompanion({
    this.id = const Value.absent(),
    this.trackId = const Value.absent(),
    this.gunungId = const Value.absent(),
    this.nama = const Value.absent(),
    this.kategori = const Value.absent(),
    this.catatan = const Value.absent(),
    this.lat = const Value.absent(),
    this.lon = const Value.absent(),
    this.elevasi = const Value.absent(),
    this.fotoPath = const Value.absent(),
    this.dibuat = const Value.absent(),
    this.statusSinkron = const Value.absent(),
  });
  WaypointsCompanion.insert({
    this.id = const Value.absent(),
    this.trackId = const Value.absent(),
    this.gunungId = const Value.absent(),
    required String nama,
    required String kategori,
    this.catatan = const Value.absent(),
    required double lat,
    required double lon,
    this.elevasi = const Value.absent(),
    this.fotoPath = const Value.absent(),
    required DateTime dibuat,
    this.statusSinkron = const Value.absent(),
  }) : nama = Value(nama),
       kategori = Value(kategori),
       lat = Value(lat),
       lon = Value(lon),
       dibuat = Value(dibuat);
  static Insertable<Waypoint> custom({
    Expression<int>? id,
    Expression<int>? trackId,
    Expression<String>? gunungId,
    Expression<String>? nama,
    Expression<String>? kategori,
    Expression<String>? catatan,
    Expression<double>? lat,
    Expression<double>? lon,
    Expression<double>? elevasi,
    Expression<String>? fotoPath,
    Expression<DateTime>? dibuat,
    Expression<String>? statusSinkron,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackId != null) 'track_id': trackId,
      if (gunungId != null) 'gunung_id': gunungId,
      if (nama != null) 'nama': nama,
      if (kategori != null) 'kategori': kategori,
      if (catatan != null) 'catatan': catatan,
      if (lat != null) 'lat': lat,
      if (lon != null) 'lon': lon,
      if (elevasi != null) 'elevasi': elevasi,
      if (fotoPath != null) 'foto_path': fotoPath,
      if (dibuat != null) 'dibuat': dibuat,
      if (statusSinkron != null) 'status_sinkron': statusSinkron,
    });
  }

  WaypointsCompanion copyWith({
    Value<int>? id,
    Value<int?>? trackId,
    Value<String?>? gunungId,
    Value<String>? nama,
    Value<String>? kategori,
    Value<String>? catatan,
    Value<double>? lat,
    Value<double>? lon,
    Value<double?>? elevasi,
    Value<String?>? fotoPath,
    Value<DateTime>? dibuat,
    Value<String>? statusSinkron,
  }) {
    return WaypointsCompanion(
      id: id ?? this.id,
      trackId: trackId ?? this.trackId,
      gunungId: gunungId ?? this.gunungId,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      catatan: catatan ?? this.catatan,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      elevasi: elevasi ?? this.elevasi,
      fotoPath: fotoPath ?? this.fotoPath,
      dibuat: dibuat ?? this.dibuat,
      statusSinkron: statusSinkron ?? this.statusSinkron,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (trackId.present) {
      map['track_id'] = Variable<int>(trackId.value);
    }
    if (gunungId.present) {
      map['gunung_id'] = Variable<String>(gunungId.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (kategori.present) {
      map['kategori'] = Variable<String>(kategori.value);
    }
    if (catatan.present) {
      map['catatan'] = Variable<String>(catatan.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lon.present) {
      map['lon'] = Variable<double>(lon.value);
    }
    if (elevasi.present) {
      map['elevasi'] = Variable<double>(elevasi.value);
    }
    if (fotoPath.present) {
      map['foto_path'] = Variable<String>(fotoPath.value);
    }
    if (dibuat.present) {
      map['dibuat'] = Variable<DateTime>(dibuat.value);
    }
    if (statusSinkron.present) {
      map['status_sinkron'] = Variable<String>(statusSinkron.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaypointsCompanion(')
          ..write('id: $id, ')
          ..write('trackId: $trackId, ')
          ..write('gunungId: $gunungId, ')
          ..write('nama: $nama, ')
          ..write('kategori: $kategori, ')
          ..write('catatan: $catatan, ')
          ..write('lat: $lat, ')
          ..write('lon: $lon, ')
          ..write('elevasi: $elevasi, ')
          ..write('fotoPath: $fotoPath, ')
          ..write('dibuat: $dibuat, ')
          ..write('statusSinkron: $statusSinkron')
          ..write(')'))
        .toString();
  }
}

class $JalurImporTable extends JalurImpor with TableInfo<$JalurImporTable, JalurImporData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JalurImporTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _jalurIdMeta = const VerificationMeta('jalurId');
  @override
  late final GeneratedColumn<String> jalurId = GeneratedColumn<String>(
    'jalur_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
    'nama',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titikMeta = const VerificationMeta('titik');
  @override
  late final GeneratedColumn<String> titik = GeneratedColumn<String>(
    'titik',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dibuatMeta = const VerificationMeta('dibuat');
  @override
  late final GeneratedColumn<DateTime> dibuat = GeneratedColumn<DateTime>(
    'dibuat',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, jalurId, nama, titik, dibuat];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jalur_impor';
  @override
  VerificationContext validateIntegrity(Insertable<JalurImporData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('jalur_id')) {
      context.handle(_jalurIdMeta, jalurId.isAcceptableOrUnknown(data['jalur_id']!, _jalurIdMeta));
    } else if (isInserting) {
      context.missing(_jalurIdMeta);
    }
    if (data.containsKey('nama')) {
      context.handle(_namaMeta, nama.isAcceptableOrUnknown(data['nama']!, _namaMeta));
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('titik')) {
      context.handle(_titikMeta, titik.isAcceptableOrUnknown(data['titik']!, _titikMeta));
    } else if (isInserting) {
      context.missing(_titikMeta);
    }
    if (data.containsKey('dibuat')) {
      context.handle(_dibuatMeta, dibuat.isAcceptableOrUnknown(data['dibuat']!, _dibuatMeta));
    } else if (isInserting) {
      context.missing(_dibuatMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JalurImporData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JalurImporData(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jalurId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}jalur_id'])!,
      nama: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}nama'])!,
      titik: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}titik'])!,
      dibuat: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}dibuat'])!,
    );
  }

  @override
  $JalurImporTable createAlias(String alias) {
    return $JalurImporTable(attachedDatabase, alias);
  }
}

class JalurImporData extends DataClass implements Insertable<JalurImporData> {
  final int id;

  /// Jalur bawaan yang geometrinya digantikan GPX ini (mis. "lembanna").
  final String jalurId;
  final String nama;

  /// Koordinat "lat,lon,ele;lat,lon,ele;..." (ele boleh kosong).
  final String titik;
  final DateTime dibuat;
  const JalurImporData({
    required this.id,
    required this.jalurId,
    required this.nama,
    required this.titik,
    required this.dibuat,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['jalur_id'] = Variable<String>(jalurId);
    map['nama'] = Variable<String>(nama);
    map['titik'] = Variable<String>(titik);
    map['dibuat'] = Variable<DateTime>(dibuat);
    return map;
  }

  JalurImporCompanion toCompanion(bool nullToAbsent) {
    return JalurImporCompanion(
      id: Value(id),
      jalurId: Value(jalurId),
      nama: Value(nama),
      titik: Value(titik),
      dibuat: Value(dibuat),
    );
  }

  factory JalurImporData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JalurImporData(
      id: serializer.fromJson<int>(json['id']),
      jalurId: serializer.fromJson<String>(json['jalurId']),
      nama: serializer.fromJson<String>(json['nama']),
      titik: serializer.fromJson<String>(json['titik']),
      dibuat: serializer.fromJson<DateTime>(json['dibuat']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jalurId': serializer.toJson<String>(jalurId),
      'nama': serializer.toJson<String>(nama),
      'titik': serializer.toJson<String>(titik),
      'dibuat': serializer.toJson<DateTime>(dibuat),
    };
  }

  JalurImporData copyWith({int? id, String? jalurId, String? nama, String? titik, DateTime? dibuat}) => JalurImporData(
    id: id ?? this.id,
    jalurId: jalurId ?? this.jalurId,
    nama: nama ?? this.nama,
    titik: titik ?? this.titik,
    dibuat: dibuat ?? this.dibuat,
  );
  JalurImporData copyWithCompanion(JalurImporCompanion data) {
    return JalurImporData(
      id: data.id.present ? data.id.value : this.id,
      jalurId: data.jalurId.present ? data.jalurId.value : this.jalurId,
      nama: data.nama.present ? data.nama.value : this.nama,
      titik: data.titik.present ? data.titik.value : this.titik,
      dibuat: data.dibuat.present ? data.dibuat.value : this.dibuat,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JalurImporData(')
          ..write('id: $id, ')
          ..write('jalurId: $jalurId, ')
          ..write('nama: $nama, ')
          ..write('titik: $titik, ')
          ..write('dibuat: $dibuat')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, jalurId, nama, titik, dibuat);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JalurImporData &&
          other.id == this.id &&
          other.jalurId == this.jalurId &&
          other.nama == this.nama &&
          other.titik == this.titik &&
          other.dibuat == this.dibuat);
}

class JalurImporCompanion extends UpdateCompanion<JalurImporData> {
  final Value<int> id;
  final Value<String> jalurId;
  final Value<String> nama;
  final Value<String> titik;
  final Value<DateTime> dibuat;
  const JalurImporCompanion({
    this.id = const Value.absent(),
    this.jalurId = const Value.absent(),
    this.nama = const Value.absent(),
    this.titik = const Value.absent(),
    this.dibuat = const Value.absent(),
  });
  JalurImporCompanion.insert({
    this.id = const Value.absent(),
    required String jalurId,
    required String nama,
    required String titik,
    required DateTime dibuat,
  }) : jalurId = Value(jalurId),
       nama = Value(nama),
       titik = Value(titik),
       dibuat = Value(dibuat);
  static Insertable<JalurImporData> custom({
    Expression<int>? id,
    Expression<String>? jalurId,
    Expression<String>? nama,
    Expression<String>? titik,
    Expression<DateTime>? dibuat,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jalurId != null) 'jalur_id': jalurId,
      if (nama != null) 'nama': nama,
      if (titik != null) 'titik': titik,
      if (dibuat != null) 'dibuat': dibuat,
    });
  }

  JalurImporCompanion copyWith({
    Value<int>? id,
    Value<String>? jalurId,
    Value<String>? nama,
    Value<String>? titik,
    Value<DateTime>? dibuat,
  }) {
    return JalurImporCompanion(
      id: id ?? this.id,
      jalurId: jalurId ?? this.jalurId,
      nama: nama ?? this.nama,
      titik: titik ?? this.titik,
      dibuat: dibuat ?? this.dibuat,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jalurId.present) {
      map['jalur_id'] = Variable<String>(jalurId.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (titik.present) {
      map['titik'] = Variable<String>(titik.value);
    }
    if (dibuat.present) {
      map['dibuat'] = Variable<DateTime>(dibuat.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JalurImporCompanion(')
          ..write('id: $id, ')
          ..write('jalurId: $jalurId, ')
          ..write('nama: $nama, ')
          ..write('titik: $titik, ')
          ..write('dibuat: $dibuat')
          ..write(')'))
        .toString();
  }
}

class $JalurPenggunaTable extends JalurPengguna with TableInfo<$JalurPenggunaTable, JalurPenggunaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JalurPenggunaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _gunungIdMeta = const VerificationMeta('gunungId');
  @override
  late final GeneratedColumn<String> gunungId = GeneratedColumn<String>(
    'gunung_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _namaMeta = const VerificationMeta('nama');
  @override
  late final GeneratedColumn<String> nama = GeneratedColumn<String>(
    'nama',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titikMeta = const VerificationMeta('titik');
  @override
  late final GeneratedColumn<String> titik = GeneratedColumn<String>(
    'titik',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posMeta = const VerificationMeta('pos');
  @override
  late final GeneratedColumn<String> pos = GeneratedColumn<String>(
    'pos',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _sumberMeta = const VerificationMeta('sumber');
  @override
  late final GeneratedColumn<String> sumber = GeneratedColumn<String>(
    'sumber',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dibuatMeta = const VerificationMeta('dibuat');
  @override
  late final GeneratedColumn<DateTime> dibuat = GeneratedColumn<DateTime>(
    'dibuat',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, gunungId, nama, titik, pos, sumber, dibuat];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jalur_pengguna';
  @override
  VerificationContext validateIntegrity(Insertable<JalurPenggunaData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('gunung_id')) {
      context.handle(_gunungIdMeta, gunungId.isAcceptableOrUnknown(data['gunung_id']!, _gunungIdMeta));
    } else if (isInserting) {
      context.missing(_gunungIdMeta);
    }
    if (data.containsKey('nama')) {
      context.handle(_namaMeta, nama.isAcceptableOrUnknown(data['nama']!, _namaMeta));
    } else if (isInserting) {
      context.missing(_namaMeta);
    }
    if (data.containsKey('titik')) {
      context.handle(_titikMeta, titik.isAcceptableOrUnknown(data['titik']!, _titikMeta));
    } else if (isInserting) {
      context.missing(_titikMeta);
    }
    if (data.containsKey('pos')) {
      context.handle(_posMeta, pos.isAcceptableOrUnknown(data['pos']!, _posMeta));
    }
    if (data.containsKey('sumber')) {
      context.handle(_sumberMeta, sumber.isAcceptableOrUnknown(data['sumber']!, _sumberMeta));
    } else if (isInserting) {
      context.missing(_sumberMeta);
    }
    if (data.containsKey('dibuat')) {
      context.handle(_dibuatMeta, dibuat.isAcceptableOrUnknown(data['dibuat']!, _dibuatMeta));
    } else if (isInserting) {
      context.missing(_dibuatMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JalurPenggunaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JalurPenggunaData(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      gunungId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}gunung_id'])!,
      nama: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}nama'])!,
      titik: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}titik'])!,
      pos: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}pos'])!,
      sumber: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sumber'])!,
      dibuat: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}dibuat'])!,
    );
  }

  @override
  $JalurPenggunaTable createAlias(String alias) {
    return $JalurPenggunaTable(attachedDatabase, alias);
  }
}

class JalurPenggunaData extends DataClass implements Insertable<JalurPenggunaData> {
  final int id;
  final String gunungId;
  final String nama;

  /// Garis basecamp → puncak: "lat,lon,ele;lat,lon,ele;..." (ele boleh kosong).
  final String titik;

  /// Titik penting (pos, sumber air, ...) sebagai JSON: [{"nama","jenis","lat","lon","ele"}].
  final String pos;

  /// Asal data, mis. "GPX: merbabu_selo.gpx" atau "Rekaman 12 Nov 2026".
  final String sumber;
  final DateTime dibuat;
  const JalurPenggunaData({
    required this.id,
    required this.gunungId,
    required this.nama,
    required this.titik,
    required this.pos,
    required this.sumber,
    required this.dibuat,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['gunung_id'] = Variable<String>(gunungId);
    map['nama'] = Variable<String>(nama);
    map['titik'] = Variable<String>(titik);
    map['pos'] = Variable<String>(pos);
    map['sumber'] = Variable<String>(sumber);
    map['dibuat'] = Variable<DateTime>(dibuat);
    return map;
  }

  JalurPenggunaCompanion toCompanion(bool nullToAbsent) {
    return JalurPenggunaCompanion(
      id: Value(id),
      gunungId: Value(gunungId),
      nama: Value(nama),
      titik: Value(titik),
      pos: Value(pos),
      sumber: Value(sumber),
      dibuat: Value(dibuat),
    );
  }

  factory JalurPenggunaData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JalurPenggunaData(
      id: serializer.fromJson<int>(json['id']),
      gunungId: serializer.fromJson<String>(json['gunungId']),
      nama: serializer.fromJson<String>(json['nama']),
      titik: serializer.fromJson<String>(json['titik']),
      pos: serializer.fromJson<String>(json['pos']),
      sumber: serializer.fromJson<String>(json['sumber']),
      dibuat: serializer.fromJson<DateTime>(json['dibuat']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'gunungId': serializer.toJson<String>(gunungId),
      'nama': serializer.toJson<String>(nama),
      'titik': serializer.toJson<String>(titik),
      'pos': serializer.toJson<String>(pos),
      'sumber': serializer.toJson<String>(sumber),
      'dibuat': serializer.toJson<DateTime>(dibuat),
    };
  }

  JalurPenggunaData copyWith({
    int? id,
    String? gunungId,
    String? nama,
    String? titik,
    String? pos,
    String? sumber,
    DateTime? dibuat,
  }) => JalurPenggunaData(
    id: id ?? this.id,
    gunungId: gunungId ?? this.gunungId,
    nama: nama ?? this.nama,
    titik: titik ?? this.titik,
    pos: pos ?? this.pos,
    sumber: sumber ?? this.sumber,
    dibuat: dibuat ?? this.dibuat,
  );
  JalurPenggunaData copyWithCompanion(JalurPenggunaCompanion data) {
    return JalurPenggunaData(
      id: data.id.present ? data.id.value : this.id,
      gunungId: data.gunungId.present ? data.gunungId.value : this.gunungId,
      nama: data.nama.present ? data.nama.value : this.nama,
      titik: data.titik.present ? data.titik.value : this.titik,
      pos: data.pos.present ? data.pos.value : this.pos,
      sumber: data.sumber.present ? data.sumber.value : this.sumber,
      dibuat: data.dibuat.present ? data.dibuat.value : this.dibuat,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JalurPenggunaData(')
          ..write('id: $id, ')
          ..write('gunungId: $gunungId, ')
          ..write('nama: $nama, ')
          ..write('titik: $titik, ')
          ..write('pos: $pos, ')
          ..write('sumber: $sumber, ')
          ..write('dibuat: $dibuat')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, gunungId, nama, titik, pos, sumber, dibuat);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JalurPenggunaData &&
          other.id == this.id &&
          other.gunungId == this.gunungId &&
          other.nama == this.nama &&
          other.titik == this.titik &&
          other.pos == this.pos &&
          other.sumber == this.sumber &&
          other.dibuat == this.dibuat);
}

class JalurPenggunaCompanion extends UpdateCompanion<JalurPenggunaData> {
  final Value<int> id;
  final Value<String> gunungId;
  final Value<String> nama;
  final Value<String> titik;
  final Value<String> pos;
  final Value<String> sumber;
  final Value<DateTime> dibuat;
  const JalurPenggunaCompanion({
    this.id = const Value.absent(),
    this.gunungId = const Value.absent(),
    this.nama = const Value.absent(),
    this.titik = const Value.absent(),
    this.pos = const Value.absent(),
    this.sumber = const Value.absent(),
    this.dibuat = const Value.absent(),
  });
  JalurPenggunaCompanion.insert({
    this.id = const Value.absent(),
    required String gunungId,
    required String nama,
    required String titik,
    this.pos = const Value.absent(),
    required String sumber,
    required DateTime dibuat,
  }) : gunungId = Value(gunungId),
       nama = Value(nama),
       titik = Value(titik),
       sumber = Value(sumber),
       dibuat = Value(dibuat);
  static Insertable<JalurPenggunaData> custom({
    Expression<int>? id,
    Expression<String>? gunungId,
    Expression<String>? nama,
    Expression<String>? titik,
    Expression<String>? pos,
    Expression<String>? sumber,
    Expression<DateTime>? dibuat,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gunungId != null) 'gunung_id': gunungId,
      if (nama != null) 'nama': nama,
      if (titik != null) 'titik': titik,
      if (pos != null) 'pos': pos,
      if (sumber != null) 'sumber': sumber,
      if (dibuat != null) 'dibuat': dibuat,
    });
  }

  JalurPenggunaCompanion copyWith({
    Value<int>? id,
    Value<String>? gunungId,
    Value<String>? nama,
    Value<String>? titik,
    Value<String>? pos,
    Value<String>? sumber,
    Value<DateTime>? dibuat,
  }) {
    return JalurPenggunaCompanion(
      id: id ?? this.id,
      gunungId: gunungId ?? this.gunungId,
      nama: nama ?? this.nama,
      titik: titik ?? this.titik,
      pos: pos ?? this.pos,
      sumber: sumber ?? this.sumber,
      dibuat: dibuat ?? this.dibuat,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (gunungId.present) {
      map['gunung_id'] = Variable<String>(gunungId.value);
    }
    if (nama.present) {
      map['nama'] = Variable<String>(nama.value);
    }
    if (titik.present) {
      map['titik'] = Variable<String>(titik.value);
    }
    if (pos.present) {
      map['pos'] = Variable<String>(pos.value);
    }
    if (sumber.present) {
      map['sumber'] = Variable<String>(sumber.value);
    }
    if (dibuat.present) {
      map['dibuat'] = Variable<DateTime>(dibuat.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JalurPenggunaCompanion(')
          ..write('id: $id, ')
          ..write('gunungId: $gunungId, ')
          ..write('nama: $nama, ')
          ..write('titik: $titik, ')
          ..write('pos: $pos, ')
          ..write('sumber: $sumber, ')
          ..write('dibuat: $dibuat')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TracksTable tracks = $TracksTable(this);
  late final $TitikTracksTable titikTracks = $TitikTracksTable(this);
  late final $WaypointsTable waypoints = $WaypointsTable(this);
  late final $JalurImporTable jalurImpor = $JalurImporTable(this);
  late final $JalurPenggunaTable jalurPengguna = $JalurPenggunaTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [tracks, titikTracks, waypoints, jalurImpor, jalurPengguna];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('tracks', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('titik_tracks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('tracks', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('waypoints', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$TracksTableCreateCompanionBuilder =
    TracksCompanion Function({
      Value<int> id,
      Value<String?> gunungId,
      Value<String?> jalurNaikId,
      Value<String?> jalurTurunId,
      required DateTime mulai,
      Value<DateTime?> selesai,
      Value<int> jedaDetik,
      Value<double> jarakM,
      Value<double> naikM,
      Value<double> turunM,
      Value<double?> elevasiMaks,
      Value<int> jumlahPeringatan,
      Value<String> statusSinkron,
    });
typedef $$TracksTableUpdateCompanionBuilder =
    TracksCompanion Function({
      Value<int> id,
      Value<String?> gunungId,
      Value<String?> jalurNaikId,
      Value<String?> jalurTurunId,
      Value<DateTime> mulai,
      Value<DateTime?> selesai,
      Value<int> jedaDetik,
      Value<double> jarakM,
      Value<double> naikM,
      Value<double> turunM,
      Value<double?> elevasiMaks,
      Value<int> jumlahPeringatan,
      Value<String> statusSinkron,
    });

final class $$TracksTableReferences extends BaseReferences<_$AppDatabase, $TracksTable, Track> {
  $$TracksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TitikTracksTable, List<TitikTrack>> _titikTracksRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.titikTracks, aliasName: 'tracks__id__titik_tracks__track_id');

  $$TitikTracksTableProcessedTableManager get titikTracksRefs {
    final manager = $$TitikTracksTableTableManager(
      $_db,
      $_db.titikTracks,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_titikTracksRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$WaypointsTable, List<Waypoint>> _waypointsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.waypoints, aliasName: 'tracks__id__waypoints__track_id');

  $$WaypointsTableProcessedTableManager get waypointsRefs {
    final manager = $$WaypointsTableTableManager(
      $_db,
      $_db.waypoints,
    ).filter((f) => f.trackId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_waypointsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TracksTableFilterComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jalurNaikId =>
      $composableBuilder(column: $table.jalurNaikId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jalurTurunId =>
      $composableBuilder(column: $table.jalurTurunId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get mulai =>
      $composableBuilder(column: $table.mulai, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get selesai =>
      $composableBuilder(column: $table.selesai, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get jedaDetik =>
      $composableBuilder(column: $table.jedaDetik, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get jarakM =>
      $composableBuilder(column: $table.jarakM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get naikM =>
      $composableBuilder(column: $table.naikM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get turunM =>
      $composableBuilder(column: $table.turunM, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get elevasiMaks =>
      $composableBuilder(column: $table.elevasiMaks, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get jumlahPeringatan =>
      $composableBuilder(column: $table.jumlahPeringatan, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => ColumnFilters(column));

  Expression<bool> titikTracksRefs(Expression<bool> Function($$TitikTracksTableFilterComposer f) f) {
    final $$TitikTracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.titikTracks,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TitikTracksTableFilterComposer(
            $db: $db,
            $table: $db.titikTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> waypointsRefs(Expression<bool> Function($$WaypointsTableFilterComposer f) f) {
    final $$WaypointsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.waypoints,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WaypointsTableFilterComposer(
            $db: $db,
            $table: $db.waypoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TracksTableOrderingComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jalurNaikId =>
      $composableBuilder(column: $table.jalurNaikId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jalurTurunId =>
      $composableBuilder(column: $table.jalurTurunId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get mulai =>
      $composableBuilder(column: $table.mulai, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get selesai =>
      $composableBuilder(column: $table.selesai, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get jedaDetik =>
      $composableBuilder(column: $table.jedaDetik, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get jarakM =>
      $composableBuilder(column: $table.jarakM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get naikM =>
      $composableBuilder(column: $table.naikM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get turunM =>
      $composableBuilder(column: $table.turunM, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get elevasiMaks =>
      $composableBuilder(column: $table.elevasiMaks, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get jumlahPeringatan =>
      $composableBuilder(column: $table.jumlahPeringatan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => ColumnOrderings(column));
}

class $$TracksTableAnnotationComposer extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gunungId => $composableBuilder(column: $table.gunungId, builder: (column) => column);

  GeneratedColumn<String> get jalurNaikId =>
      $composableBuilder(column: $table.jalurNaikId, builder: (column) => column);

  GeneratedColumn<String> get jalurTurunId =>
      $composableBuilder(column: $table.jalurTurunId, builder: (column) => column);

  GeneratedColumn<DateTime> get mulai => $composableBuilder(column: $table.mulai, builder: (column) => column);

  GeneratedColumn<DateTime> get selesai => $composableBuilder(column: $table.selesai, builder: (column) => column);

  GeneratedColumn<int> get jedaDetik => $composableBuilder(column: $table.jedaDetik, builder: (column) => column);

  GeneratedColumn<double> get jarakM => $composableBuilder(column: $table.jarakM, builder: (column) => column);

  GeneratedColumn<double> get naikM => $composableBuilder(column: $table.naikM, builder: (column) => column);

  GeneratedColumn<double> get turunM => $composableBuilder(column: $table.turunM, builder: (column) => column);

  GeneratedColumn<double> get elevasiMaks =>
      $composableBuilder(column: $table.elevasiMaks, builder: (column) => column);

  GeneratedColumn<int> get jumlahPeringatan =>
      $composableBuilder(column: $table.jumlahPeringatan, builder: (column) => column);

  GeneratedColumn<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => column);

  Expression<T> titikTracksRefs<T extends Object>(Expression<T> Function($$TitikTracksTableAnnotationComposer a) f) {
    final $$TitikTracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.titikTracks,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TitikTracksTableAnnotationComposer(
            $db: $db,
            $table: $db.titikTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> waypointsRefs<T extends Object>(Expression<T> Function($$WaypointsTableAnnotationComposer a) f) {
    final $$WaypointsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.waypoints,
      getReferencedColumn: (t) => t.trackId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WaypointsTableAnnotationComposer(
            $db: $db,
            $table: $db.waypoints,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TracksTable,
          Track,
          $$TracksTableFilterComposer,
          $$TracksTableOrderingComposer,
          $$TracksTableAnnotationComposer,
          $$TracksTableCreateCompanionBuilder,
          $$TracksTableUpdateCompanionBuilder,
          (Track, $$TracksTableReferences),
          Track,
          PrefetchHooks Function({bool titikTracksRefs, bool waypointsRefs})
        > {
  $$TracksTableTableManager(_$AppDatabase db, $TracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> gunungId = const Value.absent(),
                Value<String?> jalurNaikId = const Value.absent(),
                Value<String?> jalurTurunId = const Value.absent(),
                Value<DateTime> mulai = const Value.absent(),
                Value<DateTime?> selesai = const Value.absent(),
                Value<int> jedaDetik = const Value.absent(),
                Value<double> jarakM = const Value.absent(),
                Value<double> naikM = const Value.absent(),
                Value<double> turunM = const Value.absent(),
                Value<double?> elevasiMaks = const Value.absent(),
                Value<int> jumlahPeringatan = const Value.absent(),
                Value<String> statusSinkron = const Value.absent(),
              }) => TracksCompanion(
                id: id,
                gunungId: gunungId,
                jalurNaikId: jalurNaikId,
                jalurTurunId: jalurTurunId,
                mulai: mulai,
                selesai: selesai,
                jedaDetik: jedaDetik,
                jarakM: jarakM,
                naikM: naikM,
                turunM: turunM,
                elevasiMaks: elevasiMaks,
                jumlahPeringatan: jumlahPeringatan,
                statusSinkron: statusSinkron,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> gunungId = const Value.absent(),
                Value<String?> jalurNaikId = const Value.absent(),
                Value<String?> jalurTurunId = const Value.absent(),
                required DateTime mulai,
                Value<DateTime?> selesai = const Value.absent(),
                Value<int> jedaDetik = const Value.absent(),
                Value<double> jarakM = const Value.absent(),
                Value<double> naikM = const Value.absent(),
                Value<double> turunM = const Value.absent(),
                Value<double?> elevasiMaks = const Value.absent(),
                Value<int> jumlahPeringatan = const Value.absent(),
                Value<String> statusSinkron = const Value.absent(),
              }) => TracksCompanion.insert(
                id: id,
                gunungId: gunungId,
                jalurNaikId: jalurNaikId,
                jalurTurunId: jalurTurunId,
                mulai: mulai,
                selesai: selesai,
                jedaDetik: jedaDetik,
                jarakM: jarakM,
                naikM: naikM,
                turunM: turunM,
                elevasiMaks: elevasiMaks,
                jumlahPeringatan: jumlahPeringatan,
                statusSinkron: statusSinkron,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$TracksTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({titikTracksRefs = false, waypointsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (titikTracksRefs) db.titikTracks, if (waypointsRefs) db.waypoints],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (titikTracksRefs)
                    await $_getPrefetchedData<Track, $TracksTable, TitikTrack>(
                      currentTable: table,
                      referencedTable: $$TracksTableReferences._titikTracksRefsTable(db),
                      managerFromTypedResult: (p0) => $$TracksTableReferences(db, table, p0).titikTracksRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.trackId == item.id),
                      typedResults: items,
                    ),
                  if (waypointsRefs)
                    await $_getPrefetchedData<Track, $TracksTable, Waypoint>(
                      currentTable: table,
                      referencedTable: $$TracksTableReferences._waypointsRefsTable(db),
                      managerFromTypedResult: (p0) => $$TracksTableReferences(db, table, p0).waypointsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.trackId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TracksTable,
      Track,
      $$TracksTableFilterComposer,
      $$TracksTableOrderingComposer,
      $$TracksTableAnnotationComposer,
      $$TracksTableCreateCompanionBuilder,
      $$TracksTableUpdateCompanionBuilder,
      (Track, $$TracksTableReferences),
      Track,
      PrefetchHooks Function({bool titikTracksRefs, bool waypointsRefs})
    >;
typedef $$TitikTracksTableCreateCompanionBuilder =
    TitikTracksCompanion Function({
      Value<int> id,
      required int trackId,
      required double lat,
      required double lon,
      Value<double?> elevasi,
      required double akurasi,
      required DateTime waktu,
    });
typedef $$TitikTracksTableUpdateCompanionBuilder =
    TitikTracksCompanion Function({
      Value<int> id,
      Value<int> trackId,
      Value<double> lat,
      Value<double> lon,
      Value<double?> elevasi,
      Value<double> akurasi,
      Value<DateTime> waktu,
    });

final class $$TitikTracksTableReferences extends BaseReferences<_$AppDatabase, $TitikTracksTable, TitikTrack> {
  $$TitikTracksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) => db.tracks.createAlias('titik_tracks__track_id__tracks__id');

  $$TracksTableProcessedTableManager get trackId {
    final $_column = $_itemColumn<int>('track_id')!;

    final manager = $$TracksTableTableManager($_db, $_db.tracks).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$TitikTracksTableFilterComposer extends Composer<_$AppDatabase, $TitikTracksTable> {
  $$TitikTracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get elevasi =>
      $composableBuilder(column: $table.elevasi, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get akurasi =>
      $composableBuilder(column: $table.akurasi, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get waktu =>
      $composableBuilder(column: $table.waktu, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TitikTracksTableOrderingComposer extends Composer<_$AppDatabase, $TitikTracksTable> {
  $$TitikTracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get elevasi =>
      $composableBuilder(column: $table.elevasi, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get akurasi =>
      $composableBuilder(column: $table.akurasi, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get waktu =>
      $composableBuilder(column: $table.waktu, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TitikTracksTableAnnotationComposer extends Composer<_$AppDatabase, $TitikTracksTable> {
  $$TitikTracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get elevasi => $composableBuilder(column: $table.elevasi, builder: (column) => column);

  GeneratedColumn<double> get akurasi => $composableBuilder(column: $table.akurasi, builder: (column) => column);

  GeneratedColumn<DateTime> get waktu => $composableBuilder(column: $table.waktu, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TitikTracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TitikTracksTable,
          TitikTrack,
          $$TitikTracksTableFilterComposer,
          $$TitikTracksTableOrderingComposer,
          $$TitikTracksTableAnnotationComposer,
          $$TitikTracksTableCreateCompanionBuilder,
          $$TitikTracksTableUpdateCompanionBuilder,
          (TitikTrack, $$TitikTracksTableReferences),
          TitikTrack,
          PrefetchHooks Function({bool trackId})
        > {
  $$TitikTracksTableTableManager(_$AppDatabase db, $TitikTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TitikTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TitikTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TitikTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> trackId = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double?> elevasi = const Value.absent(),
                Value<double> akurasi = const Value.absent(),
                Value<DateTime> waktu = const Value.absent(),
              }) => TitikTracksCompanion(
                id: id,
                trackId: trackId,
                lat: lat,
                lon: lon,
                elevasi: elevasi,
                akurasi: akurasi,
                waktu: waktu,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int trackId,
                required double lat,
                required double lon,
                Value<double?> elevasi = const Value.absent(),
                required double akurasi,
                required DateTime waktu,
              }) => TitikTracksCompanion.insert(
                id: id,
                trackId: trackId,
                lat: lat,
                lon: lon,
                elevasi: elevasi,
                akurasi: akurasi,
                waktu: waktu,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$TitikTracksTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({trackId = false}) {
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
                    if (trackId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackId,
                                referencedTable: $$TitikTracksTableReferences._trackIdTable(db),
                                referencedColumn: $$TitikTracksTableReferences._trackIdTable(db).id,
                              )
                              as T;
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

typedef $$TitikTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TitikTracksTable,
      TitikTrack,
      $$TitikTracksTableFilterComposer,
      $$TitikTracksTableOrderingComposer,
      $$TitikTracksTableAnnotationComposer,
      $$TitikTracksTableCreateCompanionBuilder,
      $$TitikTracksTableUpdateCompanionBuilder,
      (TitikTrack, $$TitikTracksTableReferences),
      TitikTrack,
      PrefetchHooks Function({bool trackId})
    >;
typedef $$WaypointsTableCreateCompanionBuilder =
    WaypointsCompanion Function({
      Value<int> id,
      Value<int?> trackId,
      Value<String?> gunungId,
      required String nama,
      required String kategori,
      Value<String> catatan,
      required double lat,
      required double lon,
      Value<double?> elevasi,
      Value<String?> fotoPath,
      required DateTime dibuat,
      Value<String> statusSinkron,
    });
typedef $$WaypointsTableUpdateCompanionBuilder =
    WaypointsCompanion Function({
      Value<int> id,
      Value<int?> trackId,
      Value<String?> gunungId,
      Value<String> nama,
      Value<String> kategori,
      Value<String> catatan,
      Value<double> lat,
      Value<double> lon,
      Value<double?> elevasi,
      Value<String?> fotoPath,
      Value<DateTime> dibuat,
      Value<String> statusSinkron,
    });

final class $$WaypointsTableReferences extends BaseReferences<_$AppDatabase, $WaypointsTable, Waypoint> {
  $$WaypointsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TracksTable _trackIdTable(_$AppDatabase db) => db.tracks.createAlias('waypoints__track_id__tracks__id');

  $$TracksTableProcessedTableManager? get trackId {
    final $_column = $_itemColumn<int>('track_id');
    if ($_column == null) return null;
    final manager = $$TracksTableTableManager($_db, $_db.tracks).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_trackIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WaypointsTableFilterComposer extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kategori =>
      $composableBuilder(column: $table.kategori, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get catatan =>
      $composableBuilder(column: $table.catatan, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get elevasi =>
      $composableBuilder(column: $table.elevasi, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fotoPath =>
      $composableBuilder(column: $table.fotoPath, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => ColumnFilters(column));

  $$TracksTableFilterComposer get trackId {
    final $$TracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableFilterComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaypointsTableOrderingComposer extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kategori =>
      $composableBuilder(column: $table.kategori, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get catatan =>
      $composableBuilder(column: $table.catatan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get lon =>
      $composableBuilder(column: $table.lon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get elevasi =>
      $composableBuilder(column: $table.elevasi, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fotoPath =>
      $composableBuilder(column: $table.fotoPath, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => ColumnOrderings(column));

  $$TracksTableOrderingComposer get trackId {
    final $$TracksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableOrderingComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaypointsTableAnnotationComposer extends Composer<_$AppDatabase, $WaypointsTable> {
  $$WaypointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gunungId => $composableBuilder(column: $table.gunungId, builder: (column) => column);

  GeneratedColumn<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get kategori => $composableBuilder(column: $table.kategori, builder: (column) => column);

  GeneratedColumn<String> get catatan => $composableBuilder(column: $table.catatan, builder: (column) => column);

  GeneratedColumn<double> get lat => $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lon => $composableBuilder(column: $table.lon, builder: (column) => column);

  GeneratedColumn<double> get elevasi => $composableBuilder(column: $table.elevasi, builder: (column) => column);

  GeneratedColumn<String> get fotoPath => $composableBuilder(column: $table.fotoPath, builder: (column) => column);

  GeneratedColumn<DateTime> get dibuat => $composableBuilder(column: $table.dibuat, builder: (column) => column);

  GeneratedColumn<String> get statusSinkron =>
      $composableBuilder(column: $table.statusSinkron, builder: (column) => column);

  $$TracksTableAnnotationComposer get trackId {
    final $$TracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.trackId,
      referencedTable: $db.tracks,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TracksTableAnnotationComposer(
            $db: $db,
            $table: $db.tracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaypointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WaypointsTable,
          Waypoint,
          $$WaypointsTableFilterComposer,
          $$WaypointsTableOrderingComposer,
          $$WaypointsTableAnnotationComposer,
          $$WaypointsTableCreateCompanionBuilder,
          $$WaypointsTableUpdateCompanionBuilder,
          (Waypoint, $$WaypointsTableReferences),
          Waypoint,
          PrefetchHooks Function({bool trackId})
        > {
  $$WaypointsTableTableManager(_$AppDatabase db, $WaypointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WaypointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WaypointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WaypointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> trackId = const Value.absent(),
                Value<String?> gunungId = const Value.absent(),
                Value<String> nama = const Value.absent(),
                Value<String> kategori = const Value.absent(),
                Value<String> catatan = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lon = const Value.absent(),
                Value<double?> elevasi = const Value.absent(),
                Value<String?> fotoPath = const Value.absent(),
                Value<DateTime> dibuat = const Value.absent(),
                Value<String> statusSinkron = const Value.absent(),
              }) => WaypointsCompanion(
                id: id,
                trackId: trackId,
                gunungId: gunungId,
                nama: nama,
                kategori: kategori,
                catatan: catatan,
                lat: lat,
                lon: lon,
                elevasi: elevasi,
                fotoPath: fotoPath,
                dibuat: dibuat,
                statusSinkron: statusSinkron,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> trackId = const Value.absent(),
                Value<String?> gunungId = const Value.absent(),
                required String nama,
                required String kategori,
                Value<String> catatan = const Value.absent(),
                required double lat,
                required double lon,
                Value<double?> elevasi = const Value.absent(),
                Value<String?> fotoPath = const Value.absent(),
                required DateTime dibuat,
                Value<String> statusSinkron = const Value.absent(),
              }) => WaypointsCompanion.insert(
                id: id,
                trackId: trackId,
                gunungId: gunungId,
                nama: nama,
                kategori: kategori,
                catatan: catatan,
                lat: lat,
                lon: lon,
                elevasi: elevasi,
                fotoPath: fotoPath,
                dibuat: dibuat,
                statusSinkron: statusSinkron,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$WaypointsTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({trackId = false}) {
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
                    if (trackId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.trackId,
                                referencedTable: $$WaypointsTableReferences._trackIdTable(db),
                                referencedColumn: $$WaypointsTableReferences._trackIdTable(db).id,
                              )
                              as T;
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

typedef $$WaypointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WaypointsTable,
      Waypoint,
      $$WaypointsTableFilterComposer,
      $$WaypointsTableOrderingComposer,
      $$WaypointsTableAnnotationComposer,
      $$WaypointsTableCreateCompanionBuilder,
      $$WaypointsTableUpdateCompanionBuilder,
      (Waypoint, $$WaypointsTableReferences),
      Waypoint,
      PrefetchHooks Function({bool trackId})
    >;
typedef $$JalurImporTableCreateCompanionBuilder =
    JalurImporCompanion Function({
      Value<int> id,
      required String jalurId,
      required String nama,
      required String titik,
      required DateTime dibuat,
    });
typedef $$JalurImporTableUpdateCompanionBuilder =
    JalurImporCompanion Function({
      Value<int> id,
      Value<String> jalurId,
      Value<String> nama,
      Value<String> titik,
      Value<DateTime> dibuat,
    });

class $$JalurImporTableFilterComposer extends Composer<_$AppDatabase, $JalurImporTable> {
  $$JalurImporTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jalurId =>
      $composableBuilder(column: $table.jalurId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titik =>
      $composableBuilder(column: $table.titik, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnFilters(column));
}

class $$JalurImporTableOrderingComposer extends Composer<_$AppDatabase, $JalurImporTable> {
  $$JalurImporTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jalurId =>
      $composableBuilder(column: $table.jalurId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titik =>
      $composableBuilder(column: $table.titik, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnOrderings(column));
}

class $$JalurImporTableAnnotationComposer extends Composer<_$AppDatabase, $JalurImporTable> {
  $$JalurImporTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jalurId => $composableBuilder(column: $table.jalurId, builder: (column) => column);

  GeneratedColumn<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get titik => $composableBuilder(column: $table.titik, builder: (column) => column);

  GeneratedColumn<DateTime> get dibuat => $composableBuilder(column: $table.dibuat, builder: (column) => column);
}

class $$JalurImporTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JalurImporTable,
          JalurImporData,
          $$JalurImporTableFilterComposer,
          $$JalurImporTableOrderingComposer,
          $$JalurImporTableAnnotationComposer,
          $$JalurImporTableCreateCompanionBuilder,
          $$JalurImporTableUpdateCompanionBuilder,
          (JalurImporData, BaseReferences<_$AppDatabase, $JalurImporTable, JalurImporData>),
          JalurImporData,
          PrefetchHooks Function()
        > {
  $$JalurImporTableTableManager(_$AppDatabase db, $JalurImporTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$JalurImporTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$JalurImporTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$JalurImporTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> jalurId = const Value.absent(),
                Value<String> nama = const Value.absent(),
                Value<String> titik = const Value.absent(),
                Value<DateTime> dibuat = const Value.absent(),
              }) => JalurImporCompanion(id: id, jalurId: jalurId, nama: nama, titik: titik, dibuat: dibuat),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String jalurId,
                required String nama,
                required String titik,
                required DateTime dibuat,
              }) => JalurImporCompanion.insert(id: id, jalurId: jalurId, nama: nama, titik: titik, dibuat: dibuat),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JalurImporTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JalurImporTable,
      JalurImporData,
      $$JalurImporTableFilterComposer,
      $$JalurImporTableOrderingComposer,
      $$JalurImporTableAnnotationComposer,
      $$JalurImporTableCreateCompanionBuilder,
      $$JalurImporTableUpdateCompanionBuilder,
      (JalurImporData, BaseReferences<_$AppDatabase, $JalurImporTable, JalurImporData>),
      JalurImporData,
      PrefetchHooks Function()
    >;
typedef $$JalurPenggunaTableCreateCompanionBuilder =
    JalurPenggunaCompanion Function({
      Value<int> id,
      required String gunungId,
      required String nama,
      required String titik,
      Value<String> pos,
      required String sumber,
      required DateTime dibuat,
    });
typedef $$JalurPenggunaTableUpdateCompanionBuilder =
    JalurPenggunaCompanion Function({
      Value<int> id,
      Value<String> gunungId,
      Value<String> nama,
      Value<String> titik,
      Value<String> pos,
      Value<String> sumber,
      Value<DateTime> dibuat,
    });

class $$JalurPenggunaTableFilterComposer extends Composer<_$AppDatabase, $JalurPenggunaTable> {
  $$JalurPenggunaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titik =>
      $composableBuilder(column: $table.titik, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pos => $composableBuilder(column: $table.pos, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sumber =>
      $composableBuilder(column: $table.sumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnFilters(column));
}

class $$JalurPenggunaTableOrderingComposer extends Composer<_$AppDatabase, $JalurPenggunaTable> {
  $$JalurPenggunaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gunungId =>
      $composableBuilder(column: $table.gunungId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nama =>
      $composableBuilder(column: $table.nama, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titik =>
      $composableBuilder(column: $table.titik, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pos =>
      $composableBuilder(column: $table.pos, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sumber =>
      $composableBuilder(column: $table.sumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dibuat =>
      $composableBuilder(column: $table.dibuat, builder: (column) => ColumnOrderings(column));
}

class $$JalurPenggunaTableAnnotationComposer extends Composer<_$AppDatabase, $JalurPenggunaTable> {
  $$JalurPenggunaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gunungId => $composableBuilder(column: $table.gunungId, builder: (column) => column);

  GeneratedColumn<String> get nama => $composableBuilder(column: $table.nama, builder: (column) => column);

  GeneratedColumn<String> get titik => $composableBuilder(column: $table.titik, builder: (column) => column);

  GeneratedColumn<String> get pos => $composableBuilder(column: $table.pos, builder: (column) => column);

  GeneratedColumn<String> get sumber => $composableBuilder(column: $table.sumber, builder: (column) => column);

  GeneratedColumn<DateTime> get dibuat => $composableBuilder(column: $table.dibuat, builder: (column) => column);
}

class $$JalurPenggunaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JalurPenggunaTable,
          JalurPenggunaData,
          $$JalurPenggunaTableFilterComposer,
          $$JalurPenggunaTableOrderingComposer,
          $$JalurPenggunaTableAnnotationComposer,
          $$JalurPenggunaTableCreateCompanionBuilder,
          $$JalurPenggunaTableUpdateCompanionBuilder,
          (JalurPenggunaData, BaseReferences<_$AppDatabase, $JalurPenggunaTable, JalurPenggunaData>),
          JalurPenggunaData,
          PrefetchHooks Function()
        > {
  $$JalurPenggunaTableTableManager(_$AppDatabase db, $JalurPenggunaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$JalurPenggunaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$JalurPenggunaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$JalurPenggunaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> gunungId = const Value.absent(),
                Value<String> nama = const Value.absent(),
                Value<String> titik = const Value.absent(),
                Value<String> pos = const Value.absent(),
                Value<String> sumber = const Value.absent(),
                Value<DateTime> dibuat = const Value.absent(),
              }) => JalurPenggunaCompanion(
                id: id,
                gunungId: gunungId,
                nama: nama,
                titik: titik,
                pos: pos,
                sumber: sumber,
                dibuat: dibuat,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String gunungId,
                required String nama,
                required String titik,
                Value<String> pos = const Value.absent(),
                required String sumber,
                required DateTime dibuat,
              }) => JalurPenggunaCompanion.insert(
                id: id,
                gunungId: gunungId,
                nama: nama,
                titik: titik,
                pos: pos,
                sumber: sumber,
                dibuat: dibuat,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JalurPenggunaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JalurPenggunaTable,
      JalurPenggunaData,
      $$JalurPenggunaTableFilterComposer,
      $$JalurPenggunaTableOrderingComposer,
      $$JalurPenggunaTableAnnotationComposer,
      $$JalurPenggunaTableCreateCompanionBuilder,
      $$JalurPenggunaTableUpdateCompanionBuilder,
      (JalurPenggunaData, BaseReferences<_$AppDatabase, $JalurPenggunaTable, JalurPenggunaData>),
      JalurPenggunaData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TracksTableTableManager get tracks => $$TracksTableTableManager(_db, _db.tracks);
  $$TitikTracksTableTableManager get titikTracks => $$TitikTracksTableTableManager(_db, _db.titikTracks);
  $$WaypointsTableTableManager get waypoints => $$WaypointsTableTableManager(_db, _db.waypoints);
  $$JalurImporTableTableManager get jalurImpor => $$JalurImporTableTableManager(_db, _db.jalurImpor);
  $$JalurPenggunaTableTableManager get jalurPengguna => $$JalurPenggunaTableTableManager(_db, _db.jalurPengguna);
}
