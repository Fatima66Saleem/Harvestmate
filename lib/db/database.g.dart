// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $FarmersTable extends Farmers with TableInfo<$FarmersTable, Farmer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FarmersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _whatsappMeta =
      const VerificationMeta('whatsapp');
  @override
  late final GeneratedColumn<String> whatsapp = GeneratedColumn<String>(
      'whatsapp', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _cnicMeta = const VerificationMeta('cnic');
  @override
  late final GeneratedColumn<String> cnic = GeneratedColumn<String>(
      'cnic', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _totalCreditMeta =
      const VerificationMeta('totalCredit');
  @override
  late final GeneratedColumn<double> totalCredit = GeneratedColumn<double>(
      'total_credit', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _totalDebitMeta =
      const VerificationMeta('totalDebit');
  @override
  late final GeneratedColumn<double> totalDebit = GeneratedColumn<double>(
      'total_debit', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userPhone,
        name,
        phone,
        whatsapp,
        address,
        cnic,
        photoPath,
        totalCredit,
        totalDebit,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'farmers';
  @override
  VerificationContext validateIntegrity(Insertable<Farmer> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('whatsapp')) {
      context.handle(_whatsappMeta,
          whatsapp.isAcceptableOrUnknown(data['whatsapp']!, _whatsappMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('cnic')) {
      context.handle(
          _cnicMeta, cnic.isAcceptableOrUnknown(data['cnic']!, _cnicMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('total_credit')) {
      context.handle(
          _totalCreditMeta,
          totalCredit.isAcceptableOrUnknown(
              data['total_credit']!, _totalCreditMeta));
    }
    if (data.containsKey('total_debit')) {
      context.handle(
          _totalDebitMeta,
          totalDebit.isAcceptableOrUnknown(
              data['total_debit']!, _totalDebitMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Farmer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Farmer(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      whatsapp: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}whatsapp']),
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      cnic: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cnic'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      totalCredit: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}total_credit'])!,
      totalDebit: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}total_debit'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FarmersTable createAlias(String alias) {
    return $FarmersTable(attachedDatabase, alias);
  }
}

class Farmer extends DataClass implements Insertable<Farmer> {
  final int id;
  final String userPhone;
  final String name;
  final String phone;
  final String? whatsapp;
  final String address;
  final String cnic;
  final String? photoPath;
  final double totalCredit;
  final double totalDebit;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Farmer(
      {required this.id,
      required this.userPhone,
      required this.name,
      required this.phone,
      this.whatsapp,
      required this.address,
      required this.cnic,
      this.photoPath,
      required this.totalCredit,
      required this.totalDebit,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || whatsapp != null) {
      map['whatsapp'] = Variable<String>(whatsapp);
    }
    map['address'] = Variable<String>(address);
    map['cnic'] = Variable<String>(cnic);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['total_credit'] = Variable<double>(totalCredit);
    map['total_debit'] = Variable<double>(totalDebit);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FarmersCompanion toCompanion(bool nullToAbsent) {
    return FarmersCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      name: Value(name),
      phone: Value(phone),
      whatsapp: whatsapp == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsapp),
      address: Value(address),
      cnic: Value(cnic),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      totalCredit: Value(totalCredit),
      totalDebit: Value(totalDebit),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Farmer.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Farmer(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      whatsapp: serializer.fromJson<String?>(json['whatsapp']),
      address: serializer.fromJson<String>(json['address']),
      cnic: serializer.fromJson<String>(json['cnic']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      totalCredit: serializer.fromJson<double>(json['totalCredit']),
      totalDebit: serializer.fromJson<double>(json['totalDebit']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'whatsapp': serializer.toJson<String?>(whatsapp),
      'address': serializer.toJson<String>(address),
      'cnic': serializer.toJson<String>(cnic),
      'photoPath': serializer.toJson<String?>(photoPath),
      'totalCredit': serializer.toJson<double>(totalCredit),
      'totalDebit': serializer.toJson<double>(totalDebit),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Farmer copyWith(
          {int? id,
          String? userPhone,
          String? name,
          String? phone,
          Value<String?> whatsapp = const Value.absent(),
          String? address,
          String? cnic,
          Value<String?> photoPath = const Value.absent(),
          double? totalCredit,
          double? totalDebit,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      Farmer(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        whatsapp: whatsapp.present ? whatsapp.value : this.whatsapp,
        address: address ?? this.address,
        cnic: cnic ?? this.cnic,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        totalCredit: totalCredit ?? this.totalCredit,
        totalDebit: totalDebit ?? this.totalDebit,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Farmer(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('whatsapp: $whatsapp, ')
          ..write('address: $address, ')
          ..write('cnic: $cnic, ')
          ..write('photoPath: $photoPath, ')
          ..write('totalCredit: $totalCredit, ')
          ..write('totalDebit: $totalDebit, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userPhone, name, phone, whatsapp, address,
      cnic, photoPath, totalCredit, totalDebit, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Farmer &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.whatsapp == this.whatsapp &&
          other.address == this.address &&
          other.cnic == this.cnic &&
          other.photoPath == this.photoPath &&
          other.totalCredit == this.totalCredit &&
          other.totalDebit == this.totalDebit &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FarmersCompanion extends UpdateCompanion<Farmer> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<String> name;
  final Value<String> phone;
  final Value<String?> whatsapp;
  final Value<String> address;
  final Value<String> cnic;
  final Value<String?> photoPath;
  final Value<double> totalCredit;
  final Value<double> totalDebit;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const FarmersCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.whatsapp = const Value.absent(),
    this.address = const Value.absent(),
    this.cnic = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.totalCredit = const Value.absent(),
    this.totalDebit = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  FarmersCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required String name,
    required String phone,
    this.whatsapp = const Value.absent(),
    this.address = const Value.absent(),
    this.cnic = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.totalCredit = const Value.absent(),
    this.totalDebit = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        name = Value(name),
        phone = Value(phone);
  static Insertable<Farmer> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? whatsapp,
    Expression<String>? address,
    Expression<String>? cnic,
    Expression<String>? photoPath,
    Expression<double>? totalCredit,
    Expression<double>? totalDebit,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (whatsapp != null) 'whatsapp': whatsapp,
      if (address != null) 'address': address,
      if (cnic != null) 'cnic': cnic,
      if (photoPath != null) 'photo_path': photoPath,
      if (totalCredit != null) 'total_credit': totalCredit,
      if (totalDebit != null) 'total_debit': totalDebit,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  FarmersCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<String>? name,
      Value<String>? phone,
      Value<String?>? whatsapp,
      Value<String>? address,
      Value<String>? cnic,
      Value<String?>? photoPath,
      Value<double>? totalCredit,
      Value<double>? totalDebit,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return FarmersCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      address: address ?? this.address,
      cnic: cnic ?? this.cnic,
      photoPath: photoPath ?? this.photoPath,
      totalCredit: totalCredit ?? this.totalCredit,
      totalDebit: totalDebit ?? this.totalDebit,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (whatsapp.present) {
      map['whatsapp'] = Variable<String>(whatsapp.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (cnic.present) {
      map['cnic'] = Variable<String>(cnic.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (totalCredit.present) {
      map['total_credit'] = Variable<double>(totalCredit.value);
    }
    if (totalDebit.present) {
      map['total_debit'] = Variable<double>(totalDebit.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FarmersCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('whatsapp: $whatsapp, ')
          ..write('address: $address, ')
          ..write('cnic: $cnic, ')
          ..write('photoPath: $photoPath, ')
          ..write('totalCredit: $totalCredit, ')
          ..write('totalDebit: $totalDebit, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $WorkersTable extends Workers with TableInfo<$WorkersTable, Worker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _whatsappMeta =
      const VerificationMeta('whatsapp');
  @override
  late final GeneratedColumn<String> whatsapp = GeneratedColumn<String>(
      'whatsapp', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _cnicMeta = const VerificationMeta('cnic');
  @override
  late final GeneratedColumn<String> cnic = GeneratedColumn<String>(
      'cnic', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
      'role', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('helper'));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _seasonalWageTotalMeta =
      const VerificationMeta('seasonalWageTotal');
  @override
  late final GeneratedColumn<double> seasonalWageTotal =
      GeneratedColumn<double>('seasonal_wage_total', aliasedName, false,
          type: DriftSqlType.double,
          requiredDuringInsert: false,
          defaultValue: const Constant(0.0));
  static const VerificationMeta _seasonalWagePaidMeta =
      const VerificationMeta('seasonalWagePaid');
  @override
  late final GeneratedColumn<double> seasonalWagePaid = GeneratedColumn<double>(
      'seasonal_wage_paid', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _seasonStartMeta =
      const VerificationMeta('seasonStart');
  @override
  late final GeneratedColumn<DateTime> seasonStart = GeneratedColumn<DateTime>(
      'season_start', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _seasonEndMeta =
      const VerificationMeta('seasonEnd');
  @override
  late final GeneratedColumn<DateTime> seasonEnd = GeneratedColumn<DateTime>(
      'season_end', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userPhone,
        name,
        phone,
        whatsapp,
        address,
        cnic,
        role,
        photoPath,
        seasonalWageTotal,
        seasonalWagePaid,
        seasonStart,
        seasonEnd,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workers';
  @override
  VerificationContext validateIntegrity(Insertable<Worker> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('whatsapp')) {
      context.handle(_whatsappMeta,
          whatsapp.isAcceptableOrUnknown(data['whatsapp']!, _whatsappMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('cnic')) {
      context.handle(
          _cnicMeta, cnic.isAcceptableOrUnknown(data['cnic']!, _cnicMeta));
    }
    if (data.containsKey('role')) {
      context.handle(
          _roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('seasonal_wage_total')) {
      context.handle(
          _seasonalWageTotalMeta,
          seasonalWageTotal.isAcceptableOrUnknown(
              data['seasonal_wage_total']!, _seasonalWageTotalMeta));
    }
    if (data.containsKey('seasonal_wage_paid')) {
      context.handle(
          _seasonalWagePaidMeta,
          seasonalWagePaid.isAcceptableOrUnknown(
              data['seasonal_wage_paid']!, _seasonalWagePaidMeta));
    }
    if (data.containsKey('season_start')) {
      context.handle(
          _seasonStartMeta,
          seasonStart.isAcceptableOrUnknown(
              data['season_start']!, _seasonStartMeta));
    }
    if (data.containsKey('season_end')) {
      context.handle(_seasonEndMeta,
          seasonEnd.isAcceptableOrUnknown(data['season_end']!, _seasonEndMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Worker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Worker(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      whatsapp: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}whatsapp']),
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      cnic: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cnic'])!,
      role: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      seasonalWageTotal: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}seasonal_wage_total'])!,
      seasonalWagePaid: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}seasonal_wage_paid'])!,
      seasonStart: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}season_start']),
      seasonEnd: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}season_end']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $WorkersTable createAlias(String alias) {
    return $WorkersTable(attachedDatabase, alias);
  }
}

class Worker extends DataClass implements Insertable<Worker> {
  final int id;
  final String userPhone;
  final String name;
  final String phone;
  final String? whatsapp;
  final String address;
  final String cnic;
  final String role;
  final String? photoPath;
  final double seasonalWageTotal;
  final double seasonalWagePaid;
  final DateTime? seasonStart;
  final DateTime? seasonEnd;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Worker(
      {required this.id,
      required this.userPhone,
      required this.name,
      required this.phone,
      this.whatsapp,
      required this.address,
      required this.cnic,
      required this.role,
      this.photoPath,
      required this.seasonalWageTotal,
      required this.seasonalWagePaid,
      this.seasonStart,
      this.seasonEnd,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || whatsapp != null) {
      map['whatsapp'] = Variable<String>(whatsapp);
    }
    map['address'] = Variable<String>(address);
    map['cnic'] = Variable<String>(cnic);
    map['role'] = Variable<String>(role);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['seasonal_wage_total'] = Variable<double>(seasonalWageTotal);
    map['seasonal_wage_paid'] = Variable<double>(seasonalWagePaid);
    if (!nullToAbsent || seasonStart != null) {
      map['season_start'] = Variable<DateTime>(seasonStart);
    }
    if (!nullToAbsent || seasonEnd != null) {
      map['season_end'] = Variable<DateTime>(seasonEnd);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  WorkersCompanion toCompanion(bool nullToAbsent) {
    return WorkersCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      name: Value(name),
      phone: Value(phone),
      whatsapp: whatsapp == null && nullToAbsent
          ? const Value.absent()
          : Value(whatsapp),
      address: Value(address),
      cnic: Value(cnic),
      role: Value(role),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      seasonalWageTotal: Value(seasonalWageTotal),
      seasonalWagePaid: Value(seasonalWagePaid),
      seasonStart: seasonStart == null && nullToAbsent
          ? const Value.absent()
          : Value(seasonStart),
      seasonEnd: seasonEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(seasonEnd),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Worker.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Worker(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      whatsapp: serializer.fromJson<String?>(json['whatsapp']),
      address: serializer.fromJson<String>(json['address']),
      cnic: serializer.fromJson<String>(json['cnic']),
      role: serializer.fromJson<String>(json['role']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      seasonalWageTotal: serializer.fromJson<double>(json['seasonalWageTotal']),
      seasonalWagePaid: serializer.fromJson<double>(json['seasonalWagePaid']),
      seasonStart: serializer.fromJson<DateTime?>(json['seasonStart']),
      seasonEnd: serializer.fromJson<DateTime?>(json['seasonEnd']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'whatsapp': serializer.toJson<String?>(whatsapp),
      'address': serializer.toJson<String>(address),
      'cnic': serializer.toJson<String>(cnic),
      'role': serializer.toJson<String>(role),
      'photoPath': serializer.toJson<String?>(photoPath),
      'seasonalWageTotal': serializer.toJson<double>(seasonalWageTotal),
      'seasonalWagePaid': serializer.toJson<double>(seasonalWagePaid),
      'seasonStart': serializer.toJson<DateTime?>(seasonStart),
      'seasonEnd': serializer.toJson<DateTime?>(seasonEnd),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Worker copyWith(
          {int? id,
          String? userPhone,
          String? name,
          String? phone,
          Value<String?> whatsapp = const Value.absent(),
          String? address,
          String? cnic,
          String? role,
          Value<String?> photoPath = const Value.absent(),
          double? seasonalWageTotal,
          double? seasonalWagePaid,
          Value<DateTime?> seasonStart = const Value.absent(),
          Value<DateTime?> seasonEnd = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      Worker(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        whatsapp: whatsapp.present ? whatsapp.value : this.whatsapp,
        address: address ?? this.address,
        cnic: cnic ?? this.cnic,
        role: role ?? this.role,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        seasonalWageTotal: seasonalWageTotal ?? this.seasonalWageTotal,
        seasonalWagePaid: seasonalWagePaid ?? this.seasonalWagePaid,
        seasonStart: seasonStart.present ? seasonStart.value : this.seasonStart,
        seasonEnd: seasonEnd.present ? seasonEnd.value : this.seasonEnd,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Worker(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('whatsapp: $whatsapp, ')
          ..write('address: $address, ')
          ..write('cnic: $cnic, ')
          ..write('role: $role, ')
          ..write('photoPath: $photoPath, ')
          ..write('seasonalWageTotal: $seasonalWageTotal, ')
          ..write('seasonalWagePaid: $seasonalWagePaid, ')
          ..write('seasonStart: $seasonStart, ')
          ..write('seasonEnd: $seasonEnd, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      userPhone,
      name,
      phone,
      whatsapp,
      address,
      cnic,
      role,
      photoPath,
      seasonalWageTotal,
      seasonalWagePaid,
      seasonStart,
      seasonEnd,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Worker &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.whatsapp == this.whatsapp &&
          other.address == this.address &&
          other.cnic == this.cnic &&
          other.role == this.role &&
          other.photoPath == this.photoPath &&
          other.seasonalWageTotal == this.seasonalWageTotal &&
          other.seasonalWagePaid == this.seasonalWagePaid &&
          other.seasonStart == this.seasonStart &&
          other.seasonEnd == this.seasonEnd &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class WorkersCompanion extends UpdateCompanion<Worker> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<String> name;
  final Value<String> phone;
  final Value<String?> whatsapp;
  final Value<String> address;
  final Value<String> cnic;
  final Value<String> role;
  final Value<String?> photoPath;
  final Value<double> seasonalWageTotal;
  final Value<double> seasonalWagePaid;
  final Value<DateTime?> seasonStart;
  final Value<DateTime?> seasonEnd;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const WorkersCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.whatsapp = const Value.absent(),
    this.address = const Value.absent(),
    this.cnic = const Value.absent(),
    this.role = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.seasonalWageTotal = const Value.absent(),
    this.seasonalWagePaid = const Value.absent(),
    this.seasonStart = const Value.absent(),
    this.seasonEnd = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  WorkersCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required String name,
    required String phone,
    this.whatsapp = const Value.absent(),
    this.address = const Value.absent(),
    this.cnic = const Value.absent(),
    this.role = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.seasonalWageTotal = const Value.absent(),
    this.seasonalWagePaid = const Value.absent(),
    this.seasonStart = const Value.absent(),
    this.seasonEnd = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        name = Value(name),
        phone = Value(phone);
  static Insertable<Worker> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? whatsapp,
    Expression<String>? address,
    Expression<String>? cnic,
    Expression<String>? role,
    Expression<String>? photoPath,
    Expression<double>? seasonalWageTotal,
    Expression<double>? seasonalWagePaid,
    Expression<DateTime>? seasonStart,
    Expression<DateTime>? seasonEnd,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (whatsapp != null) 'whatsapp': whatsapp,
      if (address != null) 'address': address,
      if (cnic != null) 'cnic': cnic,
      if (role != null) 'role': role,
      if (photoPath != null) 'photo_path': photoPath,
      if (seasonalWageTotal != null) 'seasonal_wage_total': seasonalWageTotal,
      if (seasonalWagePaid != null) 'seasonal_wage_paid': seasonalWagePaid,
      if (seasonStart != null) 'season_start': seasonStart,
      if (seasonEnd != null) 'season_end': seasonEnd,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  WorkersCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<String>? name,
      Value<String>? phone,
      Value<String?>? whatsapp,
      Value<String>? address,
      Value<String>? cnic,
      Value<String>? role,
      Value<String?>? photoPath,
      Value<double>? seasonalWageTotal,
      Value<double>? seasonalWagePaid,
      Value<DateTime?>? seasonStart,
      Value<DateTime?>? seasonEnd,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return WorkersCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      address: address ?? this.address,
      cnic: cnic ?? this.cnic,
      role: role ?? this.role,
      photoPath: photoPath ?? this.photoPath,
      seasonalWageTotal: seasonalWageTotal ?? this.seasonalWageTotal,
      seasonalWagePaid: seasonalWagePaid ?? this.seasonalWagePaid,
      seasonStart: seasonStart ?? this.seasonStart,
      seasonEnd: seasonEnd ?? this.seasonEnd,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (whatsapp.present) {
      map['whatsapp'] = Variable<String>(whatsapp.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (cnic.present) {
      map['cnic'] = Variable<String>(cnic.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (seasonalWageTotal.present) {
      map['seasonal_wage_total'] = Variable<double>(seasonalWageTotal.value);
    }
    if (seasonalWagePaid.present) {
      map['seasonal_wage_paid'] = Variable<double>(seasonalWagePaid.value);
    }
    if (seasonStart.present) {
      map['season_start'] = Variable<DateTime>(seasonStart.value);
    }
    if (seasonEnd.present) {
      map['season_end'] = Variable<DateTime>(seasonEnd.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkersCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('whatsapp: $whatsapp, ')
          ..write('address: $address, ')
          ..write('cnic: $cnic, ')
          ..write('role: $role, ')
          ..write('photoPath: $photoPath, ')
          ..write('seasonalWageTotal: $seasonalWageTotal, ')
          ..write('seasonalWagePaid: $seasonalWagePaid, ')
          ..write('seasonStart: $seasonStart, ')
          ..write('seasonEnd: $seasonEnd, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $FasalInfoTable extends FasalInfo
    with TableInfo<$FasalInfoTable, FasalInfoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FasalInfoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _farmerPhoneMeta =
      const VerificationMeta('farmerPhone');
  @override
  late final GeneratedColumn<String> farmerPhone = GeneratedColumn<String>(
      'farmer_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _farmerNameMeta =
      const VerificationMeta('farmerName');
  @override
  late final GeneratedColumn<String> farmerName = GeneratedColumn<String>(
      'farmer_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cropTypeMeta =
      const VerificationMeta('cropType');
  @override
  late final GeneratedColumn<String> cropType = GeneratedColumn<String>(
      'crop_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _acresMeta = const VerificationMeta('acres');
  @override
  late final GeneratedColumn<double> acres = GeneratedColumn<double>(
      'acres', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _readyPercentMeta =
      const VerificationMeta('readyPercent');
  @override
  late final GeneratedColumn<double> readyPercent = GeneratedColumn<double>(
      'ready_percent', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _isAvailableMeta =
      const VerificationMeta('isAvailable');
  @override
  late final GeneratedColumn<bool> isAvailable = GeneratedColumn<bool>(
      'is_available', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_available" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isDeletedMeta =
      const VerificationMeta('isDeleted');
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
      'is_deleted', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_deleted" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        farmerPhone,
        farmerName,
        cropType,
        acres,
        readyPercent,
        location,
        photoPath,
        notes,
        isAvailable,
        isDeleted,
        deletedAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fasal_info';
  @override
  VerificationContext validateIntegrity(Insertable<FasalInfoData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('farmer_phone')) {
      context.handle(
          _farmerPhoneMeta,
          farmerPhone.isAcceptableOrUnknown(
              data['farmer_phone']!, _farmerPhoneMeta));
    } else if (isInserting) {
      context.missing(_farmerPhoneMeta);
    }
    if (data.containsKey('farmer_name')) {
      context.handle(
          _farmerNameMeta,
          farmerName.isAcceptableOrUnknown(
              data['farmer_name']!, _farmerNameMeta));
    } else if (isInserting) {
      context.missing(_farmerNameMeta);
    }
    if (data.containsKey('crop_type')) {
      context.handle(_cropTypeMeta,
          cropType.isAcceptableOrUnknown(data['crop_type']!, _cropTypeMeta));
    } else if (isInserting) {
      context.missing(_cropTypeMeta);
    }
    if (data.containsKey('acres')) {
      context.handle(
          _acresMeta, acres.isAcceptableOrUnknown(data['acres']!, _acresMeta));
    }
    if (data.containsKey('ready_percent')) {
      context.handle(
          _readyPercentMeta,
          readyPercent.isAcceptableOrUnknown(
              data['ready_percent']!, _readyPercentMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('is_available')) {
      context.handle(
          _isAvailableMeta,
          isAvailable.isAcceptableOrUnknown(
              data['is_available']!, _isAvailableMeta));
    }
    if (data.containsKey('is_deleted')) {
      context.handle(_isDeletedMeta,
          isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FasalInfoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FasalInfoData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      farmerPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}farmer_phone'])!,
      farmerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}farmer_name'])!,
      cropType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}crop_type'])!,
      acres: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}acres'])!,
      readyPercent: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}ready_percent'])!,
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      isAvailable: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_available'])!,
      isDeleted: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_deleted'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FasalInfoTable createAlias(String alias) {
    return $FasalInfoTable(attachedDatabase, alias);
  }
}

class FasalInfoData extends DataClass implements Insertable<FasalInfoData> {
  final int id;
  final String farmerPhone;
  final String farmerName;
  final String cropType;
  final double acres;
  final double readyPercent;
  final String location;
  final String? photoPath;
  final String notes;
  final bool isAvailable;
  final bool isDeleted;
  final DateTime? deletedAt;
  final DateTime updatedAt;
  const FasalInfoData(
      {required this.id,
      required this.farmerPhone,
      required this.farmerName,
      required this.cropType,
      required this.acres,
      required this.readyPercent,
      required this.location,
      this.photoPath,
      required this.notes,
      required this.isAvailable,
      required this.isDeleted,
      this.deletedAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['farmer_phone'] = Variable<String>(farmerPhone);
    map['farmer_name'] = Variable<String>(farmerName);
    map['crop_type'] = Variable<String>(cropType);
    map['acres'] = Variable<double>(acres);
    map['ready_percent'] = Variable<double>(readyPercent);
    map['location'] = Variable<String>(location);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['notes'] = Variable<String>(notes);
    map['is_available'] = Variable<bool>(isAvailable);
    map['is_deleted'] = Variable<bool>(isDeleted);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FasalInfoCompanion toCompanion(bool nullToAbsent) {
    return FasalInfoCompanion(
      id: Value(id),
      farmerPhone: Value(farmerPhone),
      farmerName: Value(farmerName),
      cropType: Value(cropType),
      acres: Value(acres),
      readyPercent: Value(readyPercent),
      location: Value(location),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      notes: Value(notes),
      isAvailable: Value(isAvailable),
      isDeleted: Value(isDeleted),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FasalInfoData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FasalInfoData(
      id: serializer.fromJson<int>(json['id']),
      farmerPhone: serializer.fromJson<String>(json['farmerPhone']),
      farmerName: serializer.fromJson<String>(json['farmerName']),
      cropType: serializer.fromJson<String>(json['cropType']),
      acres: serializer.fromJson<double>(json['acres']),
      readyPercent: serializer.fromJson<double>(json['readyPercent']),
      location: serializer.fromJson<String>(json['location']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      notes: serializer.fromJson<String>(json['notes']),
      isAvailable: serializer.fromJson<bool>(json['isAvailable']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'farmerPhone': serializer.toJson<String>(farmerPhone),
      'farmerName': serializer.toJson<String>(farmerName),
      'cropType': serializer.toJson<String>(cropType),
      'acres': serializer.toJson<double>(acres),
      'readyPercent': serializer.toJson<double>(readyPercent),
      'location': serializer.toJson<String>(location),
      'photoPath': serializer.toJson<String?>(photoPath),
      'notes': serializer.toJson<String>(notes),
      'isAvailable': serializer.toJson<bool>(isAvailable),
      'isDeleted': serializer.toJson<bool>(isDeleted),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FasalInfoData copyWith(
          {int? id,
          String? farmerPhone,
          String? farmerName,
          String? cropType,
          double? acres,
          double? readyPercent,
          String? location,
          Value<String?> photoPath = const Value.absent(),
          String? notes,
          bool? isAvailable,
          bool? isDeleted,
          Value<DateTime?> deletedAt = const Value.absent(),
          DateTime? updatedAt}) =>
      FasalInfoData(
        id: id ?? this.id,
        farmerPhone: farmerPhone ?? this.farmerPhone,
        farmerName: farmerName ?? this.farmerName,
        cropType: cropType ?? this.cropType,
        acres: acres ?? this.acres,
        readyPercent: readyPercent ?? this.readyPercent,
        location: location ?? this.location,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        notes: notes ?? this.notes,
        isAvailable: isAvailable ?? this.isAvailable,
        isDeleted: isDeleted ?? this.isDeleted,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('FasalInfoData(')
          ..write('id: $id, ')
          ..write('farmerPhone: $farmerPhone, ')
          ..write('farmerName: $farmerName, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('readyPercent: $readyPercent, ')
          ..write('location: $location, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes, ')
          ..write('isAvailable: $isAvailable, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      farmerPhone,
      farmerName,
      cropType,
      acres,
      readyPercent,
      location,
      photoPath,
      notes,
      isAvailable,
      isDeleted,
      deletedAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FasalInfoData &&
          other.id == this.id &&
          other.farmerPhone == this.farmerPhone &&
          other.farmerName == this.farmerName &&
          other.cropType == this.cropType &&
          other.acres == this.acres &&
          other.readyPercent == this.readyPercent &&
          other.location == this.location &&
          other.photoPath == this.photoPath &&
          other.notes == this.notes &&
          other.isAvailable == this.isAvailable &&
          other.isDeleted == this.isDeleted &&
          other.deletedAt == this.deletedAt &&
          other.updatedAt == this.updatedAt);
}

class FasalInfoCompanion extends UpdateCompanion<FasalInfoData> {
  final Value<int> id;
  final Value<String> farmerPhone;
  final Value<String> farmerName;
  final Value<String> cropType;
  final Value<double> acres;
  final Value<double> readyPercent;
  final Value<String> location;
  final Value<String?> photoPath;
  final Value<String> notes;
  final Value<bool> isAvailable;
  final Value<bool> isDeleted;
  final Value<DateTime?> deletedAt;
  final Value<DateTime> updatedAt;
  const FasalInfoCompanion({
    this.id = const Value.absent(),
    this.farmerPhone = const Value.absent(),
    this.farmerName = const Value.absent(),
    this.cropType = const Value.absent(),
    this.acres = const Value.absent(),
    this.readyPercent = const Value.absent(),
    this.location = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  FasalInfoCompanion.insert({
    this.id = const Value.absent(),
    required String farmerPhone,
    required String farmerName,
    required String cropType,
    this.acres = const Value.absent(),
    this.readyPercent = const Value.absent(),
    this.location = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
    this.isAvailable = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : farmerPhone = Value(farmerPhone),
        farmerName = Value(farmerName),
        cropType = Value(cropType);
  static Insertable<FasalInfoData> custom({
    Expression<int>? id,
    Expression<String>? farmerPhone,
    Expression<String>? farmerName,
    Expression<String>? cropType,
    Expression<double>? acres,
    Expression<double>? readyPercent,
    Expression<String>? location,
    Expression<String>? photoPath,
    Expression<String>? notes,
    Expression<bool>? isAvailable,
    Expression<bool>? isDeleted,
    Expression<DateTime>? deletedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (farmerPhone != null) 'farmer_phone': farmerPhone,
      if (farmerName != null) 'farmer_name': farmerName,
      if (cropType != null) 'crop_type': cropType,
      if (acres != null) 'acres': acres,
      if (readyPercent != null) 'ready_percent': readyPercent,
      if (location != null) 'location': location,
      if (photoPath != null) 'photo_path': photoPath,
      if (notes != null) 'notes': notes,
      if (isAvailable != null) 'is_available': isAvailable,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  FasalInfoCompanion copyWith(
      {Value<int>? id,
      Value<String>? farmerPhone,
      Value<String>? farmerName,
      Value<String>? cropType,
      Value<double>? acres,
      Value<double>? readyPercent,
      Value<String>? location,
      Value<String?>? photoPath,
      Value<String>? notes,
      Value<bool>? isAvailable,
      Value<bool>? isDeleted,
      Value<DateTime?>? deletedAt,
      Value<DateTime>? updatedAt}) {
    return FasalInfoCompanion(
      id: id ?? this.id,
      farmerPhone: farmerPhone ?? this.farmerPhone,
      farmerName: farmerName ?? this.farmerName,
      cropType: cropType ?? this.cropType,
      acres: acres ?? this.acres,
      readyPercent: readyPercent ?? this.readyPercent,
      location: location ?? this.location,
      photoPath: photoPath ?? this.photoPath,
      notes: notes ?? this.notes,
      isAvailable: isAvailable ?? this.isAvailable,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (farmerPhone.present) {
      map['farmer_phone'] = Variable<String>(farmerPhone.value);
    }
    if (farmerName.present) {
      map['farmer_name'] = Variable<String>(farmerName.value);
    }
    if (cropType.present) {
      map['crop_type'] = Variable<String>(cropType.value);
    }
    if (acres.present) {
      map['acres'] = Variable<double>(acres.value);
    }
    if (readyPercent.present) {
      map['ready_percent'] = Variable<double>(readyPercent.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (isAvailable.present) {
      map['is_available'] = Variable<bool>(isAvailable.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FasalInfoCompanion(')
          ..write('id: $id, ')
          ..write('farmerPhone: $farmerPhone, ')
          ..write('farmerName: $farmerName, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('readyPercent: $readyPercent, ')
          ..write('location: $location, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes, ')
          ..write('isAvailable: $isAvailable, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DealsTable extends Deals with TableInfo<$DealsTable, Deal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DealsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _operatorPhoneMeta =
      const VerificationMeta('operatorPhone');
  @override
  late final GeneratedColumn<String> operatorPhone = GeneratedColumn<String>(
      'operator_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _farmerPhoneMeta =
      const VerificationMeta('farmerPhone');
  @override
  late final GeneratedColumn<String> farmerPhone = GeneratedColumn<String>(
      'farmer_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _fasalInfoIdMeta =
      const VerificationMeta('fasalInfoId');
  @override
  late final GeneratedColumn<int> fasalInfoId = GeneratedColumn<int>(
      'fasal_info_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES fasal_info (id) ON DELETE SET NULL'));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _cropTypeMeta =
      const VerificationMeta('cropType');
  @override
  late final GeneratedColumn<String> cropType = GeneratedColumn<String>(
      'crop_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _acresMeta = const VerificationMeta('acres');
  @override
  late final GeneratedColumn<double> acres = GeneratedColumn<double>(
      'acres', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _readyPercentMeta =
      const VerificationMeta('readyPercent');
  @override
  late final GeneratedColumn<double> readyPercent = GeneratedColumn<double>(
      'ready_percent', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _offerPriceMeta =
      const VerificationMeta('offerPrice');
  @override
  late final GeneratedColumn<double> offerPrice = GeneratedColumn<double>(
      'offer_price', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _farmerNameMeta =
      const VerificationMeta('farmerName');
  @override
  late final GeneratedColumn<String> farmerName = GeneratedColumn<String>(
      'farmer_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _messageMeta =
      const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
      'message', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _voiceNotePathMeta =
      const VerificationMeta('voiceNotePath');
  @override
  late final GeneratedColumn<String> voiceNotePath = GeneratedColumn<String>(
      'voice_note_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        operatorPhone,
        farmerPhone,
        fasalInfoId,
        status,
        notes,
        cropType,
        acres,
        location,
        readyPercent,
        offerPrice,
        farmerName,
        message,
        voiceNotePath,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'deals';
  @override
  VerificationContext validateIntegrity(Insertable<Deal> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('operator_phone')) {
      context.handle(
          _operatorPhoneMeta,
          operatorPhone.isAcceptableOrUnknown(
              data['operator_phone']!, _operatorPhoneMeta));
    } else if (isInserting) {
      context.missing(_operatorPhoneMeta);
    }
    if (data.containsKey('farmer_phone')) {
      context.handle(
          _farmerPhoneMeta,
          farmerPhone.isAcceptableOrUnknown(
              data['farmer_phone']!, _farmerPhoneMeta));
    } else if (isInserting) {
      context.missing(_farmerPhoneMeta);
    }
    if (data.containsKey('fasal_info_id')) {
      context.handle(
          _fasalInfoIdMeta,
          fasalInfoId.isAcceptableOrUnknown(
              data['fasal_info_id']!, _fasalInfoIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('crop_type')) {
      context.handle(_cropTypeMeta,
          cropType.isAcceptableOrUnknown(data['crop_type']!, _cropTypeMeta));
    }
    if (data.containsKey('acres')) {
      context.handle(
          _acresMeta, acres.isAcceptableOrUnknown(data['acres']!, _acresMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('ready_percent')) {
      context.handle(
          _readyPercentMeta,
          readyPercent.isAcceptableOrUnknown(
              data['ready_percent']!, _readyPercentMeta));
    }
    if (data.containsKey('offer_price')) {
      context.handle(
          _offerPriceMeta,
          offerPrice.isAcceptableOrUnknown(
              data['offer_price']!, _offerPriceMeta));
    }
    if (data.containsKey('farmer_name')) {
      context.handle(
          _farmerNameMeta,
          farmerName.isAcceptableOrUnknown(
              data['farmer_name']!, _farmerNameMeta));
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta,
          message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    }
    if (data.containsKey('voice_note_path')) {
      context.handle(
          _voiceNotePathMeta,
          voiceNotePath.isAcceptableOrUnknown(
              data['voice_note_path']!, _voiceNotePathMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Deal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Deal(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      operatorPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operator_phone'])!,
      farmerPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}farmer_phone'])!,
      fasalInfoId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fasal_info_id']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      cropType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}crop_type'])!,
      acres: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}acres'])!,
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location'])!,
      readyPercent: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}ready_percent'])!,
      offerPrice: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}offer_price'])!,
      farmerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}farmer_name'])!,
      message: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}message'])!,
      voiceNotePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}voice_note_path']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $DealsTable createAlias(String alias) {
    return $DealsTable(attachedDatabase, alias);
  }
}

class Deal extends DataClass implements Insertable<Deal> {
  final int id;
  final String operatorPhone;
  final String farmerPhone;
  final int? fasalInfoId;
  final String status;
  final String notes;
  final String cropType;
  final double acres;
  final String location;
  final double readyPercent;
  final double offerPrice;
  final String farmerName;
  final String message;
  final String? voiceNotePath;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Deal(
      {required this.id,
      required this.operatorPhone,
      required this.farmerPhone,
      this.fasalInfoId,
      required this.status,
      required this.notes,
      required this.cropType,
      required this.acres,
      required this.location,
      required this.readyPercent,
      required this.offerPrice,
      required this.farmerName,
      required this.message,
      this.voiceNotePath,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['operator_phone'] = Variable<String>(operatorPhone);
    map['farmer_phone'] = Variable<String>(farmerPhone);
    if (!nullToAbsent || fasalInfoId != null) {
      map['fasal_info_id'] = Variable<int>(fasalInfoId);
    }
    map['status'] = Variable<String>(status);
    map['notes'] = Variable<String>(notes);
    map['crop_type'] = Variable<String>(cropType);
    map['acres'] = Variable<double>(acres);
    map['location'] = Variable<String>(location);
    map['ready_percent'] = Variable<double>(readyPercent);
    map['offer_price'] = Variable<double>(offerPrice);
    map['farmer_name'] = Variable<String>(farmerName);
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || voiceNotePath != null) {
      map['voice_note_path'] = Variable<String>(voiceNotePath);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DealsCompanion toCompanion(bool nullToAbsent) {
    return DealsCompanion(
      id: Value(id),
      operatorPhone: Value(operatorPhone),
      farmerPhone: Value(farmerPhone),
      fasalInfoId: fasalInfoId == null && nullToAbsent
          ? const Value.absent()
          : Value(fasalInfoId),
      status: Value(status),
      notes: Value(notes),
      cropType: Value(cropType),
      acres: Value(acres),
      location: Value(location),
      readyPercent: Value(readyPercent),
      offerPrice: Value(offerPrice),
      farmerName: Value(farmerName),
      message: Value(message),
      voiceNotePath: voiceNotePath == null && nullToAbsent
          ? const Value.absent()
          : Value(voiceNotePath),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Deal.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Deal(
      id: serializer.fromJson<int>(json['id']),
      operatorPhone: serializer.fromJson<String>(json['operatorPhone']),
      farmerPhone: serializer.fromJson<String>(json['farmerPhone']),
      fasalInfoId: serializer.fromJson<int?>(json['fasalInfoId']),
      status: serializer.fromJson<String>(json['status']),
      notes: serializer.fromJson<String>(json['notes']),
      cropType: serializer.fromJson<String>(json['cropType']),
      acres: serializer.fromJson<double>(json['acres']),
      location: serializer.fromJson<String>(json['location']),
      readyPercent: serializer.fromJson<double>(json['readyPercent']),
      offerPrice: serializer.fromJson<double>(json['offerPrice']),
      farmerName: serializer.fromJson<String>(json['farmerName']),
      message: serializer.fromJson<String>(json['message']),
      voiceNotePath: serializer.fromJson<String?>(json['voiceNotePath']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'operatorPhone': serializer.toJson<String>(operatorPhone),
      'farmerPhone': serializer.toJson<String>(farmerPhone),
      'fasalInfoId': serializer.toJson<int?>(fasalInfoId),
      'status': serializer.toJson<String>(status),
      'notes': serializer.toJson<String>(notes),
      'cropType': serializer.toJson<String>(cropType),
      'acres': serializer.toJson<double>(acres),
      'location': serializer.toJson<String>(location),
      'readyPercent': serializer.toJson<double>(readyPercent),
      'offerPrice': serializer.toJson<double>(offerPrice),
      'farmerName': serializer.toJson<String>(farmerName),
      'message': serializer.toJson<String>(message),
      'voiceNotePath': serializer.toJson<String?>(voiceNotePath),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Deal copyWith(
          {int? id,
          String? operatorPhone,
          String? farmerPhone,
          Value<int?> fasalInfoId = const Value.absent(),
          String? status,
          String? notes,
          String? cropType,
          double? acres,
          String? location,
          double? readyPercent,
          double? offerPrice,
          String? farmerName,
          String? message,
          Value<String?> voiceNotePath = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      Deal(
        id: id ?? this.id,
        operatorPhone: operatorPhone ?? this.operatorPhone,
        farmerPhone: farmerPhone ?? this.farmerPhone,
        fasalInfoId: fasalInfoId.present ? fasalInfoId.value : this.fasalInfoId,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        cropType: cropType ?? this.cropType,
        acres: acres ?? this.acres,
        location: location ?? this.location,
        readyPercent: readyPercent ?? this.readyPercent,
        offerPrice: offerPrice ?? this.offerPrice,
        farmerName: farmerName ?? this.farmerName,
        message: message ?? this.message,
        voiceNotePath:
            voiceNotePath.present ? voiceNotePath.value : this.voiceNotePath,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Deal(')
          ..write('id: $id, ')
          ..write('operatorPhone: $operatorPhone, ')
          ..write('farmerPhone: $farmerPhone, ')
          ..write('fasalInfoId: $fasalInfoId, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('location: $location, ')
          ..write('readyPercent: $readyPercent, ')
          ..write('offerPrice: $offerPrice, ')
          ..write('farmerName: $farmerName, ')
          ..write('message: $message, ')
          ..write('voiceNotePath: $voiceNotePath, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      operatorPhone,
      farmerPhone,
      fasalInfoId,
      status,
      notes,
      cropType,
      acres,
      location,
      readyPercent,
      offerPrice,
      farmerName,
      message,
      voiceNotePath,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Deal &&
          other.id == this.id &&
          other.operatorPhone == this.operatorPhone &&
          other.farmerPhone == this.farmerPhone &&
          other.fasalInfoId == this.fasalInfoId &&
          other.status == this.status &&
          other.notes == this.notes &&
          other.cropType == this.cropType &&
          other.acres == this.acres &&
          other.location == this.location &&
          other.readyPercent == this.readyPercent &&
          other.offerPrice == this.offerPrice &&
          other.farmerName == this.farmerName &&
          other.message == this.message &&
          other.voiceNotePath == this.voiceNotePath &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DealsCompanion extends UpdateCompanion<Deal> {
  final Value<int> id;
  final Value<String> operatorPhone;
  final Value<String> farmerPhone;
  final Value<int?> fasalInfoId;
  final Value<String> status;
  final Value<String> notes;
  final Value<String> cropType;
  final Value<double> acres;
  final Value<String> location;
  final Value<double> readyPercent;
  final Value<double> offerPrice;
  final Value<String> farmerName;
  final Value<String> message;
  final Value<String?> voiceNotePath;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const DealsCompanion({
    this.id = const Value.absent(),
    this.operatorPhone = const Value.absent(),
    this.farmerPhone = const Value.absent(),
    this.fasalInfoId = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.cropType = const Value.absent(),
    this.acres = const Value.absent(),
    this.location = const Value.absent(),
    this.readyPercent = const Value.absent(),
    this.offerPrice = const Value.absent(),
    this.farmerName = const Value.absent(),
    this.message = const Value.absent(),
    this.voiceNotePath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DealsCompanion.insert({
    this.id = const Value.absent(),
    required String operatorPhone,
    required String farmerPhone,
    this.fasalInfoId = const Value.absent(),
    this.status = const Value.absent(),
    this.notes = const Value.absent(),
    this.cropType = const Value.absent(),
    this.acres = const Value.absent(),
    this.location = const Value.absent(),
    this.readyPercent = const Value.absent(),
    this.offerPrice = const Value.absent(),
    this.farmerName = const Value.absent(),
    this.message = const Value.absent(),
    this.voiceNotePath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : operatorPhone = Value(operatorPhone),
        farmerPhone = Value(farmerPhone);
  static Insertable<Deal> custom({
    Expression<int>? id,
    Expression<String>? operatorPhone,
    Expression<String>? farmerPhone,
    Expression<int>? fasalInfoId,
    Expression<String>? status,
    Expression<String>? notes,
    Expression<String>? cropType,
    Expression<double>? acres,
    Expression<String>? location,
    Expression<double>? readyPercent,
    Expression<double>? offerPrice,
    Expression<String>? farmerName,
    Expression<String>? message,
    Expression<String>? voiceNotePath,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operatorPhone != null) 'operator_phone': operatorPhone,
      if (farmerPhone != null) 'farmer_phone': farmerPhone,
      if (fasalInfoId != null) 'fasal_info_id': fasalInfoId,
      if (status != null) 'status': status,
      if (notes != null) 'notes': notes,
      if (cropType != null) 'crop_type': cropType,
      if (acres != null) 'acres': acres,
      if (location != null) 'location': location,
      if (readyPercent != null) 'ready_percent': readyPercent,
      if (offerPrice != null) 'offer_price': offerPrice,
      if (farmerName != null) 'farmer_name': farmerName,
      if (message != null) 'message': message,
      if (voiceNotePath != null) 'voice_note_path': voiceNotePath,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DealsCompanion copyWith(
      {Value<int>? id,
      Value<String>? operatorPhone,
      Value<String>? farmerPhone,
      Value<int?>? fasalInfoId,
      Value<String>? status,
      Value<String>? notes,
      Value<String>? cropType,
      Value<double>? acres,
      Value<String>? location,
      Value<double>? readyPercent,
      Value<double>? offerPrice,
      Value<String>? farmerName,
      Value<String>? message,
      Value<String?>? voiceNotePath,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return DealsCompanion(
      id: id ?? this.id,
      operatorPhone: operatorPhone ?? this.operatorPhone,
      farmerPhone: farmerPhone ?? this.farmerPhone,
      fasalInfoId: fasalInfoId ?? this.fasalInfoId,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      cropType: cropType ?? this.cropType,
      acres: acres ?? this.acres,
      location: location ?? this.location,
      readyPercent: readyPercent ?? this.readyPercent,
      offerPrice: offerPrice ?? this.offerPrice,
      farmerName: farmerName ?? this.farmerName,
      message: message ?? this.message,
      voiceNotePath: voiceNotePath ?? this.voiceNotePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (operatorPhone.present) {
      map['operator_phone'] = Variable<String>(operatorPhone.value);
    }
    if (farmerPhone.present) {
      map['farmer_phone'] = Variable<String>(farmerPhone.value);
    }
    if (fasalInfoId.present) {
      map['fasal_info_id'] = Variable<int>(fasalInfoId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (cropType.present) {
      map['crop_type'] = Variable<String>(cropType.value);
    }
    if (acres.present) {
      map['acres'] = Variable<double>(acres.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (readyPercent.present) {
      map['ready_percent'] = Variable<double>(readyPercent.value);
    }
    if (offerPrice.present) {
      map['offer_price'] = Variable<double>(offerPrice.value);
    }
    if (farmerName.present) {
      map['farmer_name'] = Variable<String>(farmerName.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (voiceNotePath.present) {
      map['voice_note_path'] = Variable<String>(voiceNotePath.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DealsCompanion(')
          ..write('id: $id, ')
          ..write('operatorPhone: $operatorPhone, ')
          ..write('farmerPhone: $farmerPhone, ')
          ..write('fasalInfoId: $fasalInfoId, ')
          ..write('status: $status, ')
          ..write('notes: $notes, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('location: $location, ')
          ..write('readyPercent: $readyPercent, ')
          ..write('offerPrice: $offerPrice, ')
          ..write('farmerName: $farmerName, ')
          ..write('message: $message, ')
          ..write('voiceNotePath: $voiceNotePath, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $JobsTable extends Jobs with TableInfo<$JobsTable, Job> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _farmerIdMeta =
      const VerificationMeta('farmerId');
  @override
  late final GeneratedColumn<int> farmerId = GeneratedColumn<int>(
      'farmer_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES farmers (id) ON DELETE CASCADE'));
  static const VerificationMeta _cropTypeMeta =
      const VerificationMeta('cropType');
  @override
  late final GeneratedColumn<String> cropType = GeneratedColumn<String>(
      'crop_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _acresMeta = const VerificationMeta('acres');
  @override
  late final GeneratedColumn<double> acres = GeneratedColumn<double>(
      'acres', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _ratePerAcreMeta =
      const VerificationMeta('ratePerAcre');
  @override
  late final GeneratedColumn<double> ratePerAcre = GeneratedColumn<double>(
      'rate_per_acre', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _totalIncomeMeta =
      const VerificationMeta('totalIncome');
  @override
  late final GeneratedColumn<double> totalIncome = GeneratedColumn<double>(
      'total_income', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _farmerPaidMeta =
      const VerificationMeta('farmerPaid');
  @override
  late final GeneratedColumn<double> farmerPaid = GeneratedColumn<double>(
      'farmer_paid', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _farmerRemainingMeta =
      const VerificationMeta('farmerRemaining');
  @override
  late final GeneratedColumn<double> farmerRemaining = GeneratedColumn<double>(
      'farmer_remaining', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _fuelLitersMeta =
      const VerificationMeta('fuelLiters');
  @override
  late final GeneratedColumn<double> fuelLiters = GeneratedColumn<double>(
      'fuel_liters', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _fuelPricePerLiterMeta =
      const VerificationMeta('fuelPricePerLiter');
  @override
  late final GeneratedColumn<double> fuelPricePerLiter =
      GeneratedColumn<double>('fuel_price_per_liter', aliasedName, false,
          type: DriftSqlType.double,
          requiredDuringInsert: false,
          defaultValue: const Constant(0.0));
  static const VerificationMeta _fuelCostMeta =
      const VerificationMeta('fuelCost');
  @override
  late final GeneratedColumn<double> fuelCost = GeneratedColumn<double>(
      'fuel_cost', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _workerWagesMeta =
      const VerificationMeta('workerWages');
  @override
  late final GeneratedColumn<double> workerWages = GeneratedColumn<double>(
      'worker_wages', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _partsCostMeta =
      const VerificationMeta('partsCost');
  @override
  late final GeneratedColumn<double> partsCost = GeneratedColumn<double>(
      'parts_cost', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _otherExpensesMeta =
      const VerificationMeta('otherExpenses');
  @override
  late final GeneratedColumn<double> otherExpenses = GeneratedColumn<double>(
      'other_expenses', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _totalExpenseMeta =
      const VerificationMeta('totalExpense');
  @override
  late final GeneratedColumn<double> totalExpense = GeneratedColumn<double>(
      'total_expense', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _netProfitMeta =
      const VerificationMeta('netProfit');
  @override
  late final GeneratedColumn<double> netProfit = GeneratedColumn<double>(
      'net_profit', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _jobDateMeta =
      const VerificationMeta('jobDate');
  @override
  late final GeneratedColumn<DateTime> jobDate = GeneratedColumn<DateTime>(
      'job_date', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _jobStartDateMeta =
      const VerificationMeta('jobStartDate');
  @override
  late final GeneratedColumn<DateTime> jobStartDate = GeneratedColumn<DateTime>(
      'job_start_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _jobEndDateMeta =
      const VerificationMeta('jobEndDate');
  @override
  late final GeneratedColumn<DateTime> jobEndDate = GeneratedColumn<DateTime>(
      'job_end_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _dealIdMeta = const VerificationMeta('dealId');
  @override
  late final GeneratedColumn<int> dealId = GeneratedColumn<int>(
      'deal_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES deals (id) ON DELETE SET NULL'));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userPhone,
        farmerId,
        cropType,
        acres,
        ratePerAcre,
        totalIncome,
        farmerPaid,
        farmerRemaining,
        fuelLiters,
        fuelPricePerLiter,
        fuelCost,
        workerWages,
        partsCost,
        otherExpenses,
        totalExpense,
        netProfit,
        status,
        photoPath,
        notes,
        jobDate,
        jobStartDate,
        jobEndDate,
        dealId,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jobs';
  @override
  VerificationContext validateIntegrity(Insertable<Job> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('farmer_id')) {
      context.handle(_farmerIdMeta,
          farmerId.isAcceptableOrUnknown(data['farmer_id']!, _farmerIdMeta));
    } else if (isInserting) {
      context.missing(_farmerIdMeta);
    }
    if (data.containsKey('crop_type')) {
      context.handle(_cropTypeMeta,
          cropType.isAcceptableOrUnknown(data['crop_type']!, _cropTypeMeta));
    } else if (isInserting) {
      context.missing(_cropTypeMeta);
    }
    if (data.containsKey('acres')) {
      context.handle(
          _acresMeta, acres.isAcceptableOrUnknown(data['acres']!, _acresMeta));
    } else if (isInserting) {
      context.missing(_acresMeta);
    }
    if (data.containsKey('rate_per_acre')) {
      context.handle(
          _ratePerAcreMeta,
          ratePerAcre.isAcceptableOrUnknown(
              data['rate_per_acre']!, _ratePerAcreMeta));
    }
    if (data.containsKey('total_income')) {
      context.handle(
          _totalIncomeMeta,
          totalIncome.isAcceptableOrUnknown(
              data['total_income']!, _totalIncomeMeta));
    }
    if (data.containsKey('farmer_paid')) {
      context.handle(
          _farmerPaidMeta,
          farmerPaid.isAcceptableOrUnknown(
              data['farmer_paid']!, _farmerPaidMeta));
    }
    if (data.containsKey('farmer_remaining')) {
      context.handle(
          _farmerRemainingMeta,
          farmerRemaining.isAcceptableOrUnknown(
              data['farmer_remaining']!, _farmerRemainingMeta));
    }
    if (data.containsKey('fuel_liters')) {
      context.handle(
          _fuelLitersMeta,
          fuelLiters.isAcceptableOrUnknown(
              data['fuel_liters']!, _fuelLitersMeta));
    }
    if (data.containsKey('fuel_price_per_liter')) {
      context.handle(
          _fuelPricePerLiterMeta,
          fuelPricePerLiter.isAcceptableOrUnknown(
              data['fuel_price_per_liter']!, _fuelPricePerLiterMeta));
    }
    if (data.containsKey('fuel_cost')) {
      context.handle(_fuelCostMeta,
          fuelCost.isAcceptableOrUnknown(data['fuel_cost']!, _fuelCostMeta));
    }
    if (data.containsKey('worker_wages')) {
      context.handle(
          _workerWagesMeta,
          workerWages.isAcceptableOrUnknown(
              data['worker_wages']!, _workerWagesMeta));
    }
    if (data.containsKey('parts_cost')) {
      context.handle(_partsCostMeta,
          partsCost.isAcceptableOrUnknown(data['parts_cost']!, _partsCostMeta));
    }
    if (data.containsKey('other_expenses')) {
      context.handle(
          _otherExpensesMeta,
          otherExpenses.isAcceptableOrUnknown(
              data['other_expenses']!, _otherExpensesMeta));
    }
    if (data.containsKey('total_expense')) {
      context.handle(
          _totalExpenseMeta,
          totalExpense.isAcceptableOrUnknown(
              data['total_expense']!, _totalExpenseMeta));
    }
    if (data.containsKey('net_profit')) {
      context.handle(_netProfitMeta,
          netProfit.isAcceptableOrUnknown(data['net_profit']!, _netProfitMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('job_date')) {
      context.handle(_jobDateMeta,
          jobDate.isAcceptableOrUnknown(data['job_date']!, _jobDateMeta));
    }
    if (data.containsKey('job_start_date')) {
      context.handle(
          _jobStartDateMeta,
          jobStartDate.isAcceptableOrUnknown(
              data['job_start_date']!, _jobStartDateMeta));
    }
    if (data.containsKey('job_end_date')) {
      context.handle(
          _jobEndDateMeta,
          jobEndDate.isAcceptableOrUnknown(
              data['job_end_date']!, _jobEndDateMeta));
    }
    if (data.containsKey('deal_id')) {
      context.handle(_dealIdMeta,
          dealId.isAcceptableOrUnknown(data['deal_id']!, _dealIdMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Job map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Job(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      farmerId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}farmer_id'])!,
      cropType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}crop_type'])!,
      acres: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}acres'])!,
      ratePerAcre: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}rate_per_acre'])!,
      totalIncome: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}total_income'])!,
      farmerPaid: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}farmer_paid'])!,
      farmerRemaining: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}farmer_remaining'])!,
      fuelLiters: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}fuel_liters'])!,
      fuelPricePerLiter: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}fuel_price_per_liter'])!,
      fuelCost: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}fuel_cost'])!,
      workerWages: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}worker_wages'])!,
      partsCost: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}parts_cost'])!,
      otherExpenses: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}other_expenses'])!,
      totalExpense: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}total_expense'])!,
      netProfit: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}net_profit'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      jobDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}job_date'])!,
      jobStartDate: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}job_start_date']),
      jobEndDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}job_end_date']),
      dealId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deal_id']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $JobsTable createAlias(String alias) {
    return $JobsTable(attachedDatabase, alias);
  }
}

class Job extends DataClass implements Insertable<Job> {
  final int id;
  final String userPhone;
  final int farmerId;
  final String cropType;
  final double acres;
  final double ratePerAcre;
  final double totalIncome;
  final double farmerPaid;
  final double farmerRemaining;
  final double fuelLiters;
  final double fuelPricePerLiter;
  final double fuelCost;
  final double workerWages;
  final double partsCost;
  final double otherExpenses;
  final double totalExpense;
  final double netProfit;
  final String status;
  final String? photoPath;
  final String notes;
  final DateTime jobDate;
  final DateTime? jobStartDate;
  final DateTime? jobEndDate;
  final int? dealId;
  final DateTime updatedAt;
  const Job(
      {required this.id,
      required this.userPhone,
      required this.farmerId,
      required this.cropType,
      required this.acres,
      required this.ratePerAcre,
      required this.totalIncome,
      required this.farmerPaid,
      required this.farmerRemaining,
      required this.fuelLiters,
      required this.fuelPricePerLiter,
      required this.fuelCost,
      required this.workerWages,
      required this.partsCost,
      required this.otherExpenses,
      required this.totalExpense,
      required this.netProfit,
      required this.status,
      this.photoPath,
      required this.notes,
      required this.jobDate,
      this.jobStartDate,
      this.jobEndDate,
      this.dealId,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['farmer_id'] = Variable<int>(farmerId);
    map['crop_type'] = Variable<String>(cropType);
    map['acres'] = Variable<double>(acres);
    map['rate_per_acre'] = Variable<double>(ratePerAcre);
    map['total_income'] = Variable<double>(totalIncome);
    map['farmer_paid'] = Variable<double>(farmerPaid);
    map['farmer_remaining'] = Variable<double>(farmerRemaining);
    map['fuel_liters'] = Variable<double>(fuelLiters);
    map['fuel_price_per_liter'] = Variable<double>(fuelPricePerLiter);
    map['fuel_cost'] = Variable<double>(fuelCost);
    map['worker_wages'] = Variable<double>(workerWages);
    map['parts_cost'] = Variable<double>(partsCost);
    map['other_expenses'] = Variable<double>(otherExpenses);
    map['total_expense'] = Variable<double>(totalExpense);
    map['net_profit'] = Variable<double>(netProfit);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['notes'] = Variable<String>(notes);
    map['job_date'] = Variable<DateTime>(jobDate);
    if (!nullToAbsent || jobStartDate != null) {
      map['job_start_date'] = Variable<DateTime>(jobStartDate);
    }
    if (!nullToAbsent || jobEndDate != null) {
      map['job_end_date'] = Variable<DateTime>(jobEndDate);
    }
    if (!nullToAbsent || dealId != null) {
      map['deal_id'] = Variable<int>(dealId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  JobsCompanion toCompanion(bool nullToAbsent) {
    return JobsCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      farmerId: Value(farmerId),
      cropType: Value(cropType),
      acres: Value(acres),
      ratePerAcre: Value(ratePerAcre),
      totalIncome: Value(totalIncome),
      farmerPaid: Value(farmerPaid),
      farmerRemaining: Value(farmerRemaining),
      fuelLiters: Value(fuelLiters),
      fuelPricePerLiter: Value(fuelPricePerLiter),
      fuelCost: Value(fuelCost),
      workerWages: Value(workerWages),
      partsCost: Value(partsCost),
      otherExpenses: Value(otherExpenses),
      totalExpense: Value(totalExpense),
      netProfit: Value(netProfit),
      status: Value(status),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      notes: Value(notes),
      jobDate: Value(jobDate),
      jobStartDate: jobStartDate == null && nullToAbsent
          ? const Value.absent()
          : Value(jobStartDate),
      jobEndDate: jobEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(jobEndDate),
      dealId:
          dealId == null && nullToAbsent ? const Value.absent() : Value(dealId),
      updatedAt: Value(updatedAt),
    );
  }

  factory Job.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Job(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      farmerId: serializer.fromJson<int>(json['farmerId']),
      cropType: serializer.fromJson<String>(json['cropType']),
      acres: serializer.fromJson<double>(json['acres']),
      ratePerAcre: serializer.fromJson<double>(json['ratePerAcre']),
      totalIncome: serializer.fromJson<double>(json['totalIncome']),
      farmerPaid: serializer.fromJson<double>(json['farmerPaid']),
      farmerRemaining: serializer.fromJson<double>(json['farmerRemaining']),
      fuelLiters: serializer.fromJson<double>(json['fuelLiters']),
      fuelPricePerLiter: serializer.fromJson<double>(json['fuelPricePerLiter']),
      fuelCost: serializer.fromJson<double>(json['fuelCost']),
      workerWages: serializer.fromJson<double>(json['workerWages']),
      partsCost: serializer.fromJson<double>(json['partsCost']),
      otherExpenses: serializer.fromJson<double>(json['otherExpenses']),
      totalExpense: serializer.fromJson<double>(json['totalExpense']),
      netProfit: serializer.fromJson<double>(json['netProfit']),
      status: serializer.fromJson<String>(json['status']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      notes: serializer.fromJson<String>(json['notes']),
      jobDate: serializer.fromJson<DateTime>(json['jobDate']),
      jobStartDate: serializer.fromJson<DateTime?>(json['jobStartDate']),
      jobEndDate: serializer.fromJson<DateTime?>(json['jobEndDate']),
      dealId: serializer.fromJson<int?>(json['dealId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'farmerId': serializer.toJson<int>(farmerId),
      'cropType': serializer.toJson<String>(cropType),
      'acres': serializer.toJson<double>(acres),
      'ratePerAcre': serializer.toJson<double>(ratePerAcre),
      'totalIncome': serializer.toJson<double>(totalIncome),
      'farmerPaid': serializer.toJson<double>(farmerPaid),
      'farmerRemaining': serializer.toJson<double>(farmerRemaining),
      'fuelLiters': serializer.toJson<double>(fuelLiters),
      'fuelPricePerLiter': serializer.toJson<double>(fuelPricePerLiter),
      'fuelCost': serializer.toJson<double>(fuelCost),
      'workerWages': serializer.toJson<double>(workerWages),
      'partsCost': serializer.toJson<double>(partsCost),
      'otherExpenses': serializer.toJson<double>(otherExpenses),
      'totalExpense': serializer.toJson<double>(totalExpense),
      'netProfit': serializer.toJson<double>(netProfit),
      'status': serializer.toJson<String>(status),
      'photoPath': serializer.toJson<String?>(photoPath),
      'notes': serializer.toJson<String>(notes),
      'jobDate': serializer.toJson<DateTime>(jobDate),
      'jobStartDate': serializer.toJson<DateTime?>(jobStartDate),
      'jobEndDate': serializer.toJson<DateTime?>(jobEndDate),
      'dealId': serializer.toJson<int?>(dealId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Job copyWith(
          {int? id,
          String? userPhone,
          int? farmerId,
          String? cropType,
          double? acres,
          double? ratePerAcre,
          double? totalIncome,
          double? farmerPaid,
          double? farmerRemaining,
          double? fuelLiters,
          double? fuelPricePerLiter,
          double? fuelCost,
          double? workerWages,
          double? partsCost,
          double? otherExpenses,
          double? totalExpense,
          double? netProfit,
          String? status,
          Value<String?> photoPath = const Value.absent(),
          String? notes,
          DateTime? jobDate,
          Value<DateTime?> jobStartDate = const Value.absent(),
          Value<DateTime?> jobEndDate = const Value.absent(),
          Value<int?> dealId = const Value.absent(),
          DateTime? updatedAt}) =>
      Job(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        farmerId: farmerId ?? this.farmerId,
        cropType: cropType ?? this.cropType,
        acres: acres ?? this.acres,
        ratePerAcre: ratePerAcre ?? this.ratePerAcre,
        totalIncome: totalIncome ?? this.totalIncome,
        farmerPaid: farmerPaid ?? this.farmerPaid,
        farmerRemaining: farmerRemaining ?? this.farmerRemaining,
        fuelLiters: fuelLiters ?? this.fuelLiters,
        fuelPricePerLiter: fuelPricePerLiter ?? this.fuelPricePerLiter,
        fuelCost: fuelCost ?? this.fuelCost,
        workerWages: workerWages ?? this.workerWages,
        partsCost: partsCost ?? this.partsCost,
        otherExpenses: otherExpenses ?? this.otherExpenses,
        totalExpense: totalExpense ?? this.totalExpense,
        netProfit: netProfit ?? this.netProfit,
        status: status ?? this.status,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        notes: notes ?? this.notes,
        jobDate: jobDate ?? this.jobDate,
        jobStartDate:
            jobStartDate.present ? jobStartDate.value : this.jobStartDate,
        jobEndDate: jobEndDate.present ? jobEndDate.value : this.jobEndDate,
        dealId: dealId.present ? dealId.value : this.dealId,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Job(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('farmerId: $farmerId, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('ratePerAcre: $ratePerAcre, ')
          ..write('totalIncome: $totalIncome, ')
          ..write('farmerPaid: $farmerPaid, ')
          ..write('farmerRemaining: $farmerRemaining, ')
          ..write('fuelLiters: $fuelLiters, ')
          ..write('fuelPricePerLiter: $fuelPricePerLiter, ')
          ..write('fuelCost: $fuelCost, ')
          ..write('workerWages: $workerWages, ')
          ..write('partsCost: $partsCost, ')
          ..write('otherExpenses: $otherExpenses, ')
          ..write('totalExpense: $totalExpense, ')
          ..write('netProfit: $netProfit, ')
          ..write('status: $status, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes, ')
          ..write('jobDate: $jobDate, ')
          ..write('jobStartDate: $jobStartDate, ')
          ..write('jobEndDate: $jobEndDate, ')
          ..write('dealId: $dealId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        userPhone,
        farmerId,
        cropType,
        acres,
        ratePerAcre,
        totalIncome,
        farmerPaid,
        farmerRemaining,
        fuelLiters,
        fuelPricePerLiter,
        fuelCost,
        workerWages,
        partsCost,
        otherExpenses,
        totalExpense,
        netProfit,
        status,
        photoPath,
        notes,
        jobDate,
        jobStartDate,
        jobEndDate,
        dealId,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Job &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.farmerId == this.farmerId &&
          other.cropType == this.cropType &&
          other.acres == this.acres &&
          other.ratePerAcre == this.ratePerAcre &&
          other.totalIncome == this.totalIncome &&
          other.farmerPaid == this.farmerPaid &&
          other.farmerRemaining == this.farmerRemaining &&
          other.fuelLiters == this.fuelLiters &&
          other.fuelPricePerLiter == this.fuelPricePerLiter &&
          other.fuelCost == this.fuelCost &&
          other.workerWages == this.workerWages &&
          other.partsCost == this.partsCost &&
          other.otherExpenses == this.otherExpenses &&
          other.totalExpense == this.totalExpense &&
          other.netProfit == this.netProfit &&
          other.status == this.status &&
          other.photoPath == this.photoPath &&
          other.notes == this.notes &&
          other.jobDate == this.jobDate &&
          other.jobStartDate == this.jobStartDate &&
          other.jobEndDate == this.jobEndDate &&
          other.dealId == this.dealId &&
          other.updatedAt == this.updatedAt);
}

class JobsCompanion extends UpdateCompanion<Job> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<int> farmerId;
  final Value<String> cropType;
  final Value<double> acres;
  final Value<double> ratePerAcre;
  final Value<double> totalIncome;
  final Value<double> farmerPaid;
  final Value<double> farmerRemaining;
  final Value<double> fuelLiters;
  final Value<double> fuelPricePerLiter;
  final Value<double> fuelCost;
  final Value<double> workerWages;
  final Value<double> partsCost;
  final Value<double> otherExpenses;
  final Value<double> totalExpense;
  final Value<double> netProfit;
  final Value<String> status;
  final Value<String?> photoPath;
  final Value<String> notes;
  final Value<DateTime> jobDate;
  final Value<DateTime?> jobStartDate;
  final Value<DateTime?> jobEndDate;
  final Value<int?> dealId;
  final Value<DateTime> updatedAt;
  const JobsCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.farmerId = const Value.absent(),
    this.cropType = const Value.absent(),
    this.acres = const Value.absent(),
    this.ratePerAcre = const Value.absent(),
    this.totalIncome = const Value.absent(),
    this.farmerPaid = const Value.absent(),
    this.farmerRemaining = const Value.absent(),
    this.fuelLiters = const Value.absent(),
    this.fuelPricePerLiter = const Value.absent(),
    this.fuelCost = const Value.absent(),
    this.workerWages = const Value.absent(),
    this.partsCost = const Value.absent(),
    this.otherExpenses = const Value.absent(),
    this.totalExpense = const Value.absent(),
    this.netProfit = const Value.absent(),
    this.status = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
    this.jobDate = const Value.absent(),
    this.jobStartDate = const Value.absent(),
    this.jobEndDate = const Value.absent(),
    this.dealId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  JobsCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required int farmerId,
    required String cropType,
    required double acres,
    this.ratePerAcre = const Value.absent(),
    this.totalIncome = const Value.absent(),
    this.farmerPaid = const Value.absent(),
    this.farmerRemaining = const Value.absent(),
    this.fuelLiters = const Value.absent(),
    this.fuelPricePerLiter = const Value.absent(),
    this.fuelCost = const Value.absent(),
    this.workerWages = const Value.absent(),
    this.partsCost = const Value.absent(),
    this.otherExpenses = const Value.absent(),
    this.totalExpense = const Value.absent(),
    this.netProfit = const Value.absent(),
    this.status = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.notes = const Value.absent(),
    this.jobDate = const Value.absent(),
    this.jobStartDate = const Value.absent(),
    this.jobEndDate = const Value.absent(),
    this.dealId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        farmerId = Value(farmerId),
        cropType = Value(cropType),
        acres = Value(acres);
  static Insertable<Job> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<int>? farmerId,
    Expression<String>? cropType,
    Expression<double>? acres,
    Expression<double>? ratePerAcre,
    Expression<double>? totalIncome,
    Expression<double>? farmerPaid,
    Expression<double>? farmerRemaining,
    Expression<double>? fuelLiters,
    Expression<double>? fuelPricePerLiter,
    Expression<double>? fuelCost,
    Expression<double>? workerWages,
    Expression<double>? partsCost,
    Expression<double>? otherExpenses,
    Expression<double>? totalExpense,
    Expression<double>? netProfit,
    Expression<String>? status,
    Expression<String>? photoPath,
    Expression<String>? notes,
    Expression<DateTime>? jobDate,
    Expression<DateTime>? jobStartDate,
    Expression<DateTime>? jobEndDate,
    Expression<int>? dealId,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (farmerId != null) 'farmer_id': farmerId,
      if (cropType != null) 'crop_type': cropType,
      if (acres != null) 'acres': acres,
      if (ratePerAcre != null) 'rate_per_acre': ratePerAcre,
      if (totalIncome != null) 'total_income': totalIncome,
      if (farmerPaid != null) 'farmer_paid': farmerPaid,
      if (farmerRemaining != null) 'farmer_remaining': farmerRemaining,
      if (fuelLiters != null) 'fuel_liters': fuelLiters,
      if (fuelPricePerLiter != null) 'fuel_price_per_liter': fuelPricePerLiter,
      if (fuelCost != null) 'fuel_cost': fuelCost,
      if (workerWages != null) 'worker_wages': workerWages,
      if (partsCost != null) 'parts_cost': partsCost,
      if (otherExpenses != null) 'other_expenses': otherExpenses,
      if (totalExpense != null) 'total_expense': totalExpense,
      if (netProfit != null) 'net_profit': netProfit,
      if (status != null) 'status': status,
      if (photoPath != null) 'photo_path': photoPath,
      if (notes != null) 'notes': notes,
      if (jobDate != null) 'job_date': jobDate,
      if (jobStartDate != null) 'job_start_date': jobStartDate,
      if (jobEndDate != null) 'job_end_date': jobEndDate,
      if (dealId != null) 'deal_id': dealId,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  JobsCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<int>? farmerId,
      Value<String>? cropType,
      Value<double>? acres,
      Value<double>? ratePerAcre,
      Value<double>? totalIncome,
      Value<double>? farmerPaid,
      Value<double>? farmerRemaining,
      Value<double>? fuelLiters,
      Value<double>? fuelPricePerLiter,
      Value<double>? fuelCost,
      Value<double>? workerWages,
      Value<double>? partsCost,
      Value<double>? otherExpenses,
      Value<double>? totalExpense,
      Value<double>? netProfit,
      Value<String>? status,
      Value<String?>? photoPath,
      Value<String>? notes,
      Value<DateTime>? jobDate,
      Value<DateTime?>? jobStartDate,
      Value<DateTime?>? jobEndDate,
      Value<int?>? dealId,
      Value<DateTime>? updatedAt}) {
    return JobsCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      farmerId: farmerId ?? this.farmerId,
      cropType: cropType ?? this.cropType,
      acres: acres ?? this.acres,
      ratePerAcre: ratePerAcre ?? this.ratePerAcre,
      totalIncome: totalIncome ?? this.totalIncome,
      farmerPaid: farmerPaid ?? this.farmerPaid,
      farmerRemaining: farmerRemaining ?? this.farmerRemaining,
      fuelLiters: fuelLiters ?? this.fuelLiters,
      fuelPricePerLiter: fuelPricePerLiter ?? this.fuelPricePerLiter,
      fuelCost: fuelCost ?? this.fuelCost,
      workerWages: workerWages ?? this.workerWages,
      partsCost: partsCost ?? this.partsCost,
      otherExpenses: otherExpenses ?? this.otherExpenses,
      totalExpense: totalExpense ?? this.totalExpense,
      netProfit: netProfit ?? this.netProfit,
      status: status ?? this.status,
      photoPath: photoPath ?? this.photoPath,
      notes: notes ?? this.notes,
      jobDate: jobDate ?? this.jobDate,
      jobStartDate: jobStartDate ?? this.jobStartDate,
      jobEndDate: jobEndDate ?? this.jobEndDate,
      dealId: dealId ?? this.dealId,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (farmerId.present) {
      map['farmer_id'] = Variable<int>(farmerId.value);
    }
    if (cropType.present) {
      map['crop_type'] = Variable<String>(cropType.value);
    }
    if (acres.present) {
      map['acres'] = Variable<double>(acres.value);
    }
    if (ratePerAcre.present) {
      map['rate_per_acre'] = Variable<double>(ratePerAcre.value);
    }
    if (totalIncome.present) {
      map['total_income'] = Variable<double>(totalIncome.value);
    }
    if (farmerPaid.present) {
      map['farmer_paid'] = Variable<double>(farmerPaid.value);
    }
    if (farmerRemaining.present) {
      map['farmer_remaining'] = Variable<double>(farmerRemaining.value);
    }
    if (fuelLiters.present) {
      map['fuel_liters'] = Variable<double>(fuelLiters.value);
    }
    if (fuelPricePerLiter.present) {
      map['fuel_price_per_liter'] = Variable<double>(fuelPricePerLiter.value);
    }
    if (fuelCost.present) {
      map['fuel_cost'] = Variable<double>(fuelCost.value);
    }
    if (workerWages.present) {
      map['worker_wages'] = Variable<double>(workerWages.value);
    }
    if (partsCost.present) {
      map['parts_cost'] = Variable<double>(partsCost.value);
    }
    if (otherExpenses.present) {
      map['other_expenses'] = Variable<double>(otherExpenses.value);
    }
    if (totalExpense.present) {
      map['total_expense'] = Variable<double>(totalExpense.value);
    }
    if (netProfit.present) {
      map['net_profit'] = Variable<double>(netProfit.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (jobDate.present) {
      map['job_date'] = Variable<DateTime>(jobDate.value);
    }
    if (jobStartDate.present) {
      map['job_start_date'] = Variable<DateTime>(jobStartDate.value);
    }
    if (jobEndDate.present) {
      map['job_end_date'] = Variable<DateTime>(jobEndDate.value);
    }
    if (dealId.present) {
      map['deal_id'] = Variable<int>(dealId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobsCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('farmerId: $farmerId, ')
          ..write('cropType: $cropType, ')
          ..write('acres: $acres, ')
          ..write('ratePerAcre: $ratePerAcre, ')
          ..write('totalIncome: $totalIncome, ')
          ..write('farmerPaid: $farmerPaid, ')
          ..write('farmerRemaining: $farmerRemaining, ')
          ..write('fuelLiters: $fuelLiters, ')
          ..write('fuelPricePerLiter: $fuelPricePerLiter, ')
          ..write('fuelCost: $fuelCost, ')
          ..write('workerWages: $workerWages, ')
          ..write('partsCost: $partsCost, ')
          ..write('otherExpenses: $otherExpenses, ')
          ..write('totalExpense: $totalExpense, ')
          ..write('netProfit: $netProfit, ')
          ..write('status: $status, ')
          ..write('photoPath: $photoPath, ')
          ..write('notes: $notes, ')
          ..write('jobDate: $jobDate, ')
          ..write('jobStartDate: $jobStartDate, ')
          ..write('jobEndDate: $jobEndDate, ')
          ..write('dealId: $dealId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $JobWorkersTable extends JobWorkers
    with TableInfo<$JobWorkersTable, JobWorker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobWorkersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<int> jobId = GeneratedColumn<int>(
      'job_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES jobs (id) ON DELETE CASCADE'));
  static const VerificationMeta _workerIdMeta =
      const VerificationMeta('workerId');
  @override
  late final GeneratedColumn<int> workerId = GeneratedColumn<int>(
      'worker_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES workers (id) ON DELETE CASCADE'));
  static const VerificationMeta _daysWorkedMeta =
      const VerificationMeta('daysWorked');
  @override
  late final GeneratedColumn<int> daysWorked = GeneratedColumn<int>(
      'days_worked', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _wagesAmountMeta =
      const VerificationMeta('wagesAmount');
  @override
  late final GeneratedColumn<double> wagesAmount = GeneratedColumn<double>(
      'wages_amount', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _isPaidMeta = const VerificationMeta('isPaid');
  @override
  late final GeneratedColumn<bool> isPaid = GeneratedColumn<bool>(
      'is_paid', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_paid" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        jobId,
        workerId,
        daysWorked,
        wagesAmount,
        isPaid,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'job_workers';
  @override
  VerificationContext validateIntegrity(Insertable<JobWorker> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('job_id')) {
      context.handle(
          _jobIdMeta, jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta));
    } else if (isInserting) {
      context.missing(_jobIdMeta);
    }
    if (data.containsKey('worker_id')) {
      context.handle(_workerIdMeta,
          workerId.isAcceptableOrUnknown(data['worker_id']!, _workerIdMeta));
    } else if (isInserting) {
      context.missing(_workerIdMeta);
    }
    if (data.containsKey('days_worked')) {
      context.handle(
          _daysWorkedMeta,
          daysWorked.isAcceptableOrUnknown(
              data['days_worked']!, _daysWorkedMeta));
    }
    if (data.containsKey('wages_amount')) {
      context.handle(
          _wagesAmountMeta,
          wagesAmount.isAcceptableOrUnknown(
              data['wages_amount']!, _wagesAmountMeta));
    }
    if (data.containsKey('is_paid')) {
      context.handle(_isPaidMeta,
          isPaid.isAcceptableOrUnknown(data['is_paid']!, _isPaidMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JobWorker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JobWorker(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      jobId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}job_id'])!,
      workerId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}worker_id'])!,
      daysWorked: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}days_worked'])!,
      wagesAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}wages_amount'])!,
      isPaid: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_paid'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $JobWorkersTable createAlias(String alias) {
    return $JobWorkersTable(attachedDatabase, alias);
  }
}

class JobWorker extends DataClass implements Insertable<JobWorker> {
  final int id;
  final int jobId;
  final int workerId;
  final int daysWorked;
  final double wagesAmount;
  final bool isPaid;
  final DateTime createdAt;
  final DateTime updatedAt;
  const JobWorker(
      {required this.id,
      required this.jobId,
      required this.workerId,
      required this.daysWorked,
      required this.wagesAmount,
      required this.isPaid,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['job_id'] = Variable<int>(jobId);
    map['worker_id'] = Variable<int>(workerId);
    map['days_worked'] = Variable<int>(daysWorked);
    map['wages_amount'] = Variable<double>(wagesAmount);
    map['is_paid'] = Variable<bool>(isPaid);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  JobWorkersCompanion toCompanion(bool nullToAbsent) {
    return JobWorkersCompanion(
      id: Value(id),
      jobId: Value(jobId),
      workerId: Value(workerId),
      daysWorked: Value(daysWorked),
      wagesAmount: Value(wagesAmount),
      isPaid: Value(isPaid),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory JobWorker.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JobWorker(
      id: serializer.fromJson<int>(json['id']),
      jobId: serializer.fromJson<int>(json['jobId']),
      workerId: serializer.fromJson<int>(json['workerId']),
      daysWorked: serializer.fromJson<int>(json['daysWorked']),
      wagesAmount: serializer.fromJson<double>(json['wagesAmount']),
      isPaid: serializer.fromJson<bool>(json['isPaid']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'jobId': serializer.toJson<int>(jobId),
      'workerId': serializer.toJson<int>(workerId),
      'daysWorked': serializer.toJson<int>(daysWorked),
      'wagesAmount': serializer.toJson<double>(wagesAmount),
      'isPaid': serializer.toJson<bool>(isPaid),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  JobWorker copyWith(
          {int? id,
          int? jobId,
          int? workerId,
          int? daysWorked,
          double? wagesAmount,
          bool? isPaid,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      JobWorker(
        id: id ?? this.id,
        jobId: jobId ?? this.jobId,
        workerId: workerId ?? this.workerId,
        daysWorked: daysWorked ?? this.daysWorked,
        wagesAmount: wagesAmount ?? this.wagesAmount,
        isPaid: isPaid ?? this.isPaid,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('JobWorker(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('workerId: $workerId, ')
          ..write('daysWorked: $daysWorked, ')
          ..write('wagesAmount: $wagesAmount, ')
          ..write('isPaid: $isPaid, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, jobId, workerId, daysWorked, wagesAmount,
      isPaid, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JobWorker &&
          other.id == this.id &&
          other.jobId == this.jobId &&
          other.workerId == this.workerId &&
          other.daysWorked == this.daysWorked &&
          other.wagesAmount == this.wagesAmount &&
          other.isPaid == this.isPaid &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class JobWorkersCompanion extends UpdateCompanion<JobWorker> {
  final Value<int> id;
  final Value<int> jobId;
  final Value<int> workerId;
  final Value<int> daysWorked;
  final Value<double> wagesAmount;
  final Value<bool> isPaid;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const JobWorkersCompanion({
    this.id = const Value.absent(),
    this.jobId = const Value.absent(),
    this.workerId = const Value.absent(),
    this.daysWorked = const Value.absent(),
    this.wagesAmount = const Value.absent(),
    this.isPaid = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  JobWorkersCompanion.insert({
    this.id = const Value.absent(),
    required int jobId,
    required int workerId,
    this.daysWorked = const Value.absent(),
    this.wagesAmount = const Value.absent(),
    this.isPaid = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : jobId = Value(jobId),
        workerId = Value(workerId);
  static Insertable<JobWorker> custom({
    Expression<int>? id,
    Expression<int>? jobId,
    Expression<int>? workerId,
    Expression<int>? daysWorked,
    Expression<double>? wagesAmount,
    Expression<bool>? isPaid,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (jobId != null) 'job_id': jobId,
      if (workerId != null) 'worker_id': workerId,
      if (daysWorked != null) 'days_worked': daysWorked,
      if (wagesAmount != null) 'wages_amount': wagesAmount,
      if (isPaid != null) 'is_paid': isPaid,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  JobWorkersCompanion copyWith(
      {Value<int>? id,
      Value<int>? jobId,
      Value<int>? workerId,
      Value<int>? daysWorked,
      Value<double>? wagesAmount,
      Value<bool>? isPaid,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return JobWorkersCompanion(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      workerId: workerId ?? this.workerId,
      daysWorked: daysWorked ?? this.daysWorked,
      wagesAmount: wagesAmount ?? this.wagesAmount,
      isPaid: isPaid ?? this.isPaid,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<int>(jobId.value);
    }
    if (workerId.present) {
      map['worker_id'] = Variable<int>(workerId.value);
    }
    if (daysWorked.present) {
      map['days_worked'] = Variable<int>(daysWorked.value);
    }
    if (wagesAmount.present) {
      map['wages_amount'] = Variable<double>(wagesAmount.value);
    }
    if (isPaid.present) {
      map['is_paid'] = Variable<bool>(isPaid.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobWorkersCompanion(')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('workerId: $workerId, ')
          ..write('daysWorked: $daysWorked, ')
          ..write('wagesAmount: $wagesAmount, ')
          ..write('isPaid: $isPaid, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $MachinePartsTable extends MachineParts
    with TableInfo<$MachinePartsTable, MachinePart> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MachinePartsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<int> jobId = GeneratedColumn<int>(
      'job_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES jobs (id) ON DELETE SET NULL'));
  static const VerificationMeta _partNameMeta =
      const VerificationMeta('partName');
  @override
  late final GeneratedColumn<String> partName = GeneratedColumn<String>(
      'part_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _costMeta = const VerificationMeta('cost');
  @override
  late final GeneratedColumn<double> cost = GeneratedColumn<double>(
      'cost', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _shopNameMeta =
      const VerificationMeta('shopName');
  @override
  late final GeneratedColumn<String> shopName = GeneratedColumn<String>(
      'shop_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _mechanicNameMeta =
      const VerificationMeta('mechanicName');
  @override
  late final GeneratedColumn<String> mechanicName = GeneratedColumn<String>(
      'mechanic_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _mechanicPhoneMeta =
      const VerificationMeta('mechanicPhone');
  @override
  late final GeneratedColumn<String> mechanicPhone = GeneratedColumn<String>(
      'mechanic_phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _repairDateMeta =
      const VerificationMeta('repairDate');
  @override
  late final GeneratedColumn<DateTime> repairDate = GeneratedColumn<DateTime>(
      'repair_date', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userPhone,
        jobId,
        partName,
        photoPath,
        cost,
        shopName,
        mechanicName,
        mechanicPhone,
        notes,
        repairDate,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'machine_parts';
  @override
  VerificationContext validateIntegrity(Insertable<MachinePart> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
          _jobIdMeta, jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta));
    }
    if (data.containsKey('part_name')) {
      context.handle(_partNameMeta,
          partName.isAcceptableOrUnknown(data['part_name']!, _partNameMeta));
    } else if (isInserting) {
      context.missing(_partNameMeta);
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('cost')) {
      context.handle(
          _costMeta, cost.isAcceptableOrUnknown(data['cost']!, _costMeta));
    }
    if (data.containsKey('shop_name')) {
      context.handle(_shopNameMeta,
          shopName.isAcceptableOrUnknown(data['shop_name']!, _shopNameMeta));
    }
    if (data.containsKey('mechanic_name')) {
      context.handle(
          _mechanicNameMeta,
          mechanicName.isAcceptableOrUnknown(
              data['mechanic_name']!, _mechanicNameMeta));
    }
    if (data.containsKey('mechanic_phone')) {
      context.handle(
          _mechanicPhoneMeta,
          mechanicPhone.isAcceptableOrUnknown(
              data['mechanic_phone']!, _mechanicPhoneMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('repair_date')) {
      context.handle(
          _repairDateMeta,
          repairDate.isAcceptableOrUnknown(
              data['repair_date']!, _repairDateMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MachinePart map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MachinePart(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      jobId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}job_id']),
      partName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}part_name'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      cost: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}cost'])!,
      shopName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}shop_name'])!,
      mechanicName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mechanic_name'])!,
      mechanicPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mechanic_phone'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      repairDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}repair_date'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $MachinePartsTable createAlias(String alias) {
    return $MachinePartsTable(attachedDatabase, alias);
  }
}

class MachinePart extends DataClass implements Insertable<MachinePart> {
  final int id;
  final String userPhone;
  final int? jobId;
  final String partName;
  final String? photoPath;
  final double cost;
  final String shopName;
  final String mechanicName;
  final String mechanicPhone;
  final String notes;
  final DateTime repairDate;
  final DateTime updatedAt;
  const MachinePart(
      {required this.id,
      required this.userPhone,
      this.jobId,
      required this.partName,
      this.photoPath,
      required this.cost,
      required this.shopName,
      required this.mechanicName,
      required this.mechanicPhone,
      required this.notes,
      required this.repairDate,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    if (!nullToAbsent || jobId != null) {
      map['job_id'] = Variable<int>(jobId);
    }
    map['part_name'] = Variable<String>(partName);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['cost'] = Variable<double>(cost);
    map['shop_name'] = Variable<String>(shopName);
    map['mechanic_name'] = Variable<String>(mechanicName);
    map['mechanic_phone'] = Variable<String>(mechanicPhone);
    map['notes'] = Variable<String>(notes);
    map['repair_date'] = Variable<DateTime>(repairDate);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MachinePartsCompanion toCompanion(bool nullToAbsent) {
    return MachinePartsCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      jobId:
          jobId == null && nullToAbsent ? const Value.absent() : Value(jobId),
      partName: Value(partName),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      cost: Value(cost),
      shopName: Value(shopName),
      mechanicName: Value(mechanicName),
      mechanicPhone: Value(mechanicPhone),
      notes: Value(notes),
      repairDate: Value(repairDate),
      updatedAt: Value(updatedAt),
    );
  }

  factory MachinePart.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MachinePart(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      jobId: serializer.fromJson<int?>(json['jobId']),
      partName: serializer.fromJson<String>(json['partName']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      cost: serializer.fromJson<double>(json['cost']),
      shopName: serializer.fromJson<String>(json['shopName']),
      mechanicName: serializer.fromJson<String>(json['mechanicName']),
      mechanicPhone: serializer.fromJson<String>(json['mechanicPhone']),
      notes: serializer.fromJson<String>(json['notes']),
      repairDate: serializer.fromJson<DateTime>(json['repairDate']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'jobId': serializer.toJson<int?>(jobId),
      'partName': serializer.toJson<String>(partName),
      'photoPath': serializer.toJson<String?>(photoPath),
      'cost': serializer.toJson<double>(cost),
      'shopName': serializer.toJson<String>(shopName),
      'mechanicName': serializer.toJson<String>(mechanicName),
      'mechanicPhone': serializer.toJson<String>(mechanicPhone),
      'notes': serializer.toJson<String>(notes),
      'repairDate': serializer.toJson<DateTime>(repairDate),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MachinePart copyWith(
          {int? id,
          String? userPhone,
          Value<int?> jobId = const Value.absent(),
          String? partName,
          Value<String?> photoPath = const Value.absent(),
          double? cost,
          String? shopName,
          String? mechanicName,
          String? mechanicPhone,
          String? notes,
          DateTime? repairDate,
          DateTime? updatedAt}) =>
      MachinePart(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        jobId: jobId.present ? jobId.value : this.jobId,
        partName: partName ?? this.partName,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        cost: cost ?? this.cost,
        shopName: shopName ?? this.shopName,
        mechanicName: mechanicName ?? this.mechanicName,
        mechanicPhone: mechanicPhone ?? this.mechanicPhone,
        notes: notes ?? this.notes,
        repairDate: repairDate ?? this.repairDate,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('MachinePart(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('jobId: $jobId, ')
          ..write('partName: $partName, ')
          ..write('photoPath: $photoPath, ')
          ..write('cost: $cost, ')
          ..write('shopName: $shopName, ')
          ..write('mechanicName: $mechanicName, ')
          ..write('mechanicPhone: $mechanicPhone, ')
          ..write('notes: $notes, ')
          ..write('repairDate: $repairDate, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      userPhone,
      jobId,
      partName,
      photoPath,
      cost,
      shopName,
      mechanicName,
      mechanicPhone,
      notes,
      repairDate,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MachinePart &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.jobId == this.jobId &&
          other.partName == this.partName &&
          other.photoPath == this.photoPath &&
          other.cost == this.cost &&
          other.shopName == this.shopName &&
          other.mechanicName == this.mechanicName &&
          other.mechanicPhone == this.mechanicPhone &&
          other.notes == this.notes &&
          other.repairDate == this.repairDate &&
          other.updatedAt == this.updatedAt);
}

class MachinePartsCompanion extends UpdateCompanion<MachinePart> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<int?> jobId;
  final Value<String> partName;
  final Value<String?> photoPath;
  final Value<double> cost;
  final Value<String> shopName;
  final Value<String> mechanicName;
  final Value<String> mechanicPhone;
  final Value<String> notes;
  final Value<DateTime> repairDate;
  final Value<DateTime> updatedAt;
  const MachinePartsCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.jobId = const Value.absent(),
    this.partName = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.cost = const Value.absent(),
    this.shopName = const Value.absent(),
    this.mechanicName = const Value.absent(),
    this.mechanicPhone = const Value.absent(),
    this.notes = const Value.absent(),
    this.repairDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MachinePartsCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    this.jobId = const Value.absent(),
    required String partName,
    this.photoPath = const Value.absent(),
    this.cost = const Value.absent(),
    this.shopName = const Value.absent(),
    this.mechanicName = const Value.absent(),
    this.mechanicPhone = const Value.absent(),
    this.notes = const Value.absent(),
    this.repairDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        partName = Value(partName);
  static Insertable<MachinePart> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<int>? jobId,
    Expression<String>? partName,
    Expression<String>? photoPath,
    Expression<double>? cost,
    Expression<String>? shopName,
    Expression<String>? mechanicName,
    Expression<String>? mechanicPhone,
    Expression<String>? notes,
    Expression<DateTime>? repairDate,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (jobId != null) 'job_id': jobId,
      if (partName != null) 'part_name': partName,
      if (photoPath != null) 'photo_path': photoPath,
      if (cost != null) 'cost': cost,
      if (shopName != null) 'shop_name': shopName,
      if (mechanicName != null) 'mechanic_name': mechanicName,
      if (mechanicPhone != null) 'mechanic_phone': mechanicPhone,
      if (notes != null) 'notes': notes,
      if (repairDate != null) 'repair_date': repairDate,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MachinePartsCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<int?>? jobId,
      Value<String>? partName,
      Value<String?>? photoPath,
      Value<double>? cost,
      Value<String>? shopName,
      Value<String>? mechanicName,
      Value<String>? mechanicPhone,
      Value<String>? notes,
      Value<DateTime>? repairDate,
      Value<DateTime>? updatedAt}) {
    return MachinePartsCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      jobId: jobId ?? this.jobId,
      partName: partName ?? this.partName,
      photoPath: photoPath ?? this.photoPath,
      cost: cost ?? this.cost,
      shopName: shopName ?? this.shopName,
      mechanicName: mechanicName ?? this.mechanicName,
      mechanicPhone: mechanicPhone ?? this.mechanicPhone,
      notes: notes ?? this.notes,
      repairDate: repairDate ?? this.repairDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<int>(jobId.value);
    }
    if (partName.present) {
      map['part_name'] = Variable<String>(partName.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (cost.present) {
      map['cost'] = Variable<double>(cost.value);
    }
    if (shopName.present) {
      map['shop_name'] = Variable<String>(shopName.value);
    }
    if (mechanicName.present) {
      map['mechanic_name'] = Variable<String>(mechanicName.value);
    }
    if (mechanicPhone.present) {
      map['mechanic_phone'] = Variable<String>(mechanicPhone.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (repairDate.present) {
      map['repair_date'] = Variable<DateTime>(repairDate.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MachinePartsCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('jobId: $jobId, ')
          ..write('partName: $partName, ')
          ..write('photoPath: $photoPath, ')
          ..write('cost: $cost, ')
          ..write('shopName: $shopName, ')
          ..write('mechanicName: $mechanicName, ')
          ..write('mechanicPhone: $mechanicPhone, ')
          ..write('notes: $notes, ')
          ..write('repairDate: $repairDate, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $WorkerPaymentsTable extends WorkerPayments
    with TableInfo<$WorkerPaymentsTable, WorkerPayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkerPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _workerIdMeta =
      const VerificationMeta('workerId');
  @override
  late final GeneratedColumn<int> workerId = GeneratedColumn<int>(
      'worker_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES workers (id) ON DELETE CASCADE'));
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<int> jobId = GeneratedColumn<int>(
      'job_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES jobs (id) ON DELETE SET NULL'));
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
      'amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _paidAtMeta = const VerificationMeta('paidAt');
  @override
  late final GeneratedColumn<DateTime> paidAt = GeneratedColumn<DateTime>(
      'paid_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, userPhone, workerId, jobId, amount, note, paidAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'worker_payments';
  @override
  VerificationContext validateIntegrity(Insertable<WorkerPayment> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('worker_id')) {
      context.handle(_workerIdMeta,
          workerId.isAcceptableOrUnknown(data['worker_id']!, _workerIdMeta));
    } else if (isInserting) {
      context.missing(_workerIdMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
          _jobIdMeta, jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('paid_at')) {
      context.handle(_paidAtMeta,
          paidAt.isAcceptableOrUnknown(data['paid_at']!, _paidAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkerPayment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkerPayment(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      workerId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}worker_id'])!,
      jobId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}job_id']),
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}amount'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      paidAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}paid_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $WorkerPaymentsTable createAlias(String alias) {
    return $WorkerPaymentsTable(attachedDatabase, alias);
  }
}

class WorkerPayment extends DataClass implements Insertable<WorkerPayment> {
  final int id;
  final String userPhone;
  final int workerId;
  final int? jobId;
  final double amount;
  final String note;
  final DateTime paidAt;
  final DateTime updatedAt;
  const WorkerPayment(
      {required this.id,
      required this.userPhone,
      required this.workerId,
      this.jobId,
      required this.amount,
      required this.note,
      required this.paidAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['worker_id'] = Variable<int>(workerId);
    if (!nullToAbsent || jobId != null) {
      map['job_id'] = Variable<int>(jobId);
    }
    map['amount'] = Variable<double>(amount);
    map['note'] = Variable<String>(note);
    map['paid_at'] = Variable<DateTime>(paidAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  WorkerPaymentsCompanion toCompanion(bool nullToAbsent) {
    return WorkerPaymentsCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      workerId: Value(workerId),
      jobId:
          jobId == null && nullToAbsent ? const Value.absent() : Value(jobId),
      amount: Value(amount),
      note: Value(note),
      paidAt: Value(paidAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory WorkerPayment.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkerPayment(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      workerId: serializer.fromJson<int>(json['workerId']),
      jobId: serializer.fromJson<int?>(json['jobId']),
      amount: serializer.fromJson<double>(json['amount']),
      note: serializer.fromJson<String>(json['note']),
      paidAt: serializer.fromJson<DateTime>(json['paidAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'workerId': serializer.toJson<int>(workerId),
      'jobId': serializer.toJson<int?>(jobId),
      'amount': serializer.toJson<double>(amount),
      'note': serializer.toJson<String>(note),
      'paidAt': serializer.toJson<DateTime>(paidAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  WorkerPayment copyWith(
          {int? id,
          String? userPhone,
          int? workerId,
          Value<int?> jobId = const Value.absent(),
          double? amount,
          String? note,
          DateTime? paidAt,
          DateTime? updatedAt}) =>
      WorkerPayment(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        workerId: workerId ?? this.workerId,
        jobId: jobId.present ? jobId.value : this.jobId,
        amount: amount ?? this.amount,
        note: note ?? this.note,
        paidAt: paidAt ?? this.paidAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('WorkerPayment(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('workerId: $workerId, ')
          ..write('jobId: $jobId, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('paidAt: $paidAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, userPhone, workerId, jobId, amount, note, paidAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkerPayment &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.workerId == this.workerId &&
          other.jobId == this.jobId &&
          other.amount == this.amount &&
          other.note == this.note &&
          other.paidAt == this.paidAt &&
          other.updatedAt == this.updatedAt);
}

class WorkerPaymentsCompanion extends UpdateCompanion<WorkerPayment> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<int> workerId;
  final Value<int?> jobId;
  final Value<double> amount;
  final Value<String> note;
  final Value<DateTime> paidAt;
  final Value<DateTime> updatedAt;
  const WorkerPaymentsCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.workerId = const Value.absent(),
    this.jobId = const Value.absent(),
    this.amount = const Value.absent(),
    this.note = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  WorkerPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required int workerId,
    this.jobId = const Value.absent(),
    required double amount,
    this.note = const Value.absent(),
    this.paidAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        workerId = Value(workerId),
        amount = Value(amount);
  static Insertable<WorkerPayment> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<int>? workerId,
    Expression<int>? jobId,
    Expression<double>? amount,
    Expression<String>? note,
    Expression<DateTime>? paidAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (workerId != null) 'worker_id': workerId,
      if (jobId != null) 'job_id': jobId,
      if (amount != null) 'amount': amount,
      if (note != null) 'note': note,
      if (paidAt != null) 'paid_at': paidAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  WorkerPaymentsCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<int>? workerId,
      Value<int?>? jobId,
      Value<double>? amount,
      Value<String>? note,
      Value<DateTime>? paidAt,
      Value<DateTime>? updatedAt}) {
    return WorkerPaymentsCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      workerId: workerId ?? this.workerId,
      jobId: jobId ?? this.jobId,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      paidAt: paidAt ?? this.paidAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (workerId.present) {
      map['worker_id'] = Variable<int>(workerId.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<int>(jobId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (paidAt.present) {
      map['paid_at'] = Variable<DateTime>(paidAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkerPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('workerId: $workerId, ')
          ..write('jobId: $jobId, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('paidAt: $paidAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $FarmerPaymentsTable extends FarmerPayments
    with TableInfo<$FarmerPaymentsTable, FarmerPayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FarmerPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _farmerIdMeta =
      const VerificationMeta('farmerId');
  @override
  late final GeneratedColumn<int> farmerId = GeneratedColumn<int>(
      'farmer_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES farmers (id) ON DELETE CASCADE'));
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<int> jobId = GeneratedColumn<int>(
      'job_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES jobs (id) ON DELETE SET NULL'));
  static const VerificationMeta _totalAmountMeta =
      const VerificationMeta('totalAmount');
  @override
  late final GeneratedColumn<double> totalAmount = GeneratedColumn<double>(
      'total_amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _paidAmountMeta =
      const VerificationMeta('paidAmount');
  @override
  late final GeneratedColumn<double> paidAmount = GeneratedColumn<double>(
      'paid_amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _remainingAmountMeta =
      const VerificationMeta('remainingAmount');
  @override
  late final GeneratedColumn<double> remainingAmount = GeneratedColumn<double>(
      'remaining_amount', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _paymentDateMeta =
      const VerificationMeta('paymentDate');
  @override
  late final GeneratedColumn<DateTime> paymentDate = GeneratedColumn<DateTime>(
      'payment_date', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userPhone,
        farmerId,
        jobId,
        totalAmount,
        paidAmount,
        remainingAmount,
        note,
        paymentDate,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'farmer_payments';
  @override
  VerificationContext validateIntegrity(Insertable<FarmerPayment> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('farmer_id')) {
      context.handle(_farmerIdMeta,
          farmerId.isAcceptableOrUnknown(data['farmer_id']!, _farmerIdMeta));
    } else if (isInserting) {
      context.missing(_farmerIdMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
          _jobIdMeta, jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta));
    }
    if (data.containsKey('total_amount')) {
      context.handle(
          _totalAmountMeta,
          totalAmount.isAcceptableOrUnknown(
              data['total_amount']!, _totalAmountMeta));
    } else if (isInserting) {
      context.missing(_totalAmountMeta);
    }
    if (data.containsKey('paid_amount')) {
      context.handle(
          _paidAmountMeta,
          paidAmount.isAcceptableOrUnknown(
              data['paid_amount']!, _paidAmountMeta));
    } else if (isInserting) {
      context.missing(_paidAmountMeta);
    }
    if (data.containsKey('remaining_amount')) {
      context.handle(
          _remainingAmountMeta,
          remainingAmount.isAcceptableOrUnknown(
              data['remaining_amount']!, _remainingAmountMeta));
    } else if (isInserting) {
      context.missing(_remainingAmountMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('payment_date')) {
      context.handle(
          _paymentDateMeta,
          paymentDate.isAcceptableOrUnknown(
              data['payment_date']!, _paymentDateMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FarmerPayment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FarmerPayment(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      farmerId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}farmer_id'])!,
      jobId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}job_id']),
      totalAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}total_amount'])!,
      paidAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}paid_amount'])!,
      remainingAmount: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}remaining_amount'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      paymentDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}payment_date'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FarmerPaymentsTable createAlias(String alias) {
    return $FarmerPaymentsTable(attachedDatabase, alias);
  }
}

class FarmerPayment extends DataClass implements Insertable<FarmerPayment> {
  final int id;
  final String userPhone;
  final int farmerId;
  final int? jobId;
  final double totalAmount;
  final double paidAmount;
  final double remainingAmount;
  final String note;
  final DateTime paymentDate;
  final DateTime updatedAt;
  const FarmerPayment(
      {required this.id,
      required this.userPhone,
      required this.farmerId,
      this.jobId,
      required this.totalAmount,
      required this.paidAmount,
      required this.remainingAmount,
      required this.note,
      required this.paymentDate,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['farmer_id'] = Variable<int>(farmerId);
    if (!nullToAbsent || jobId != null) {
      map['job_id'] = Variable<int>(jobId);
    }
    map['total_amount'] = Variable<double>(totalAmount);
    map['paid_amount'] = Variable<double>(paidAmount);
    map['remaining_amount'] = Variable<double>(remainingAmount);
    map['note'] = Variable<String>(note);
    map['payment_date'] = Variable<DateTime>(paymentDate);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FarmerPaymentsCompanion toCompanion(bool nullToAbsent) {
    return FarmerPaymentsCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      farmerId: Value(farmerId),
      jobId:
          jobId == null && nullToAbsent ? const Value.absent() : Value(jobId),
      totalAmount: Value(totalAmount),
      paidAmount: Value(paidAmount),
      remainingAmount: Value(remainingAmount),
      note: Value(note),
      paymentDate: Value(paymentDate),
      updatedAt: Value(updatedAt),
    );
  }

  factory FarmerPayment.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FarmerPayment(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      farmerId: serializer.fromJson<int>(json['farmerId']),
      jobId: serializer.fromJson<int?>(json['jobId']),
      totalAmount: serializer.fromJson<double>(json['totalAmount']),
      paidAmount: serializer.fromJson<double>(json['paidAmount']),
      remainingAmount: serializer.fromJson<double>(json['remainingAmount']),
      note: serializer.fromJson<String>(json['note']),
      paymentDate: serializer.fromJson<DateTime>(json['paymentDate']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'farmerId': serializer.toJson<int>(farmerId),
      'jobId': serializer.toJson<int?>(jobId),
      'totalAmount': serializer.toJson<double>(totalAmount),
      'paidAmount': serializer.toJson<double>(paidAmount),
      'remainingAmount': serializer.toJson<double>(remainingAmount),
      'note': serializer.toJson<String>(note),
      'paymentDate': serializer.toJson<DateTime>(paymentDate),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FarmerPayment copyWith(
          {int? id,
          String? userPhone,
          int? farmerId,
          Value<int?> jobId = const Value.absent(),
          double? totalAmount,
          double? paidAmount,
          double? remainingAmount,
          String? note,
          DateTime? paymentDate,
          DateTime? updatedAt}) =>
      FarmerPayment(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        farmerId: farmerId ?? this.farmerId,
        jobId: jobId.present ? jobId.value : this.jobId,
        totalAmount: totalAmount ?? this.totalAmount,
        paidAmount: paidAmount ?? this.paidAmount,
        remainingAmount: remainingAmount ?? this.remainingAmount,
        note: note ?? this.note,
        paymentDate: paymentDate ?? this.paymentDate,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('FarmerPayment(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('farmerId: $farmerId, ')
          ..write('jobId: $jobId, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('remainingAmount: $remainingAmount, ')
          ..write('note: $note, ')
          ..write('paymentDate: $paymentDate, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userPhone, farmerId, jobId, totalAmount,
      paidAmount, remainingAmount, note, paymentDate, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FarmerPayment &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.farmerId == this.farmerId &&
          other.jobId == this.jobId &&
          other.totalAmount == this.totalAmount &&
          other.paidAmount == this.paidAmount &&
          other.remainingAmount == this.remainingAmount &&
          other.note == this.note &&
          other.paymentDate == this.paymentDate &&
          other.updatedAt == this.updatedAt);
}

class FarmerPaymentsCompanion extends UpdateCompanion<FarmerPayment> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<int> farmerId;
  final Value<int?> jobId;
  final Value<double> totalAmount;
  final Value<double> paidAmount;
  final Value<double> remainingAmount;
  final Value<String> note;
  final Value<DateTime> paymentDate;
  final Value<DateTime> updatedAt;
  const FarmerPaymentsCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.farmerId = const Value.absent(),
    this.jobId = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.paidAmount = const Value.absent(),
    this.remainingAmount = const Value.absent(),
    this.note = const Value.absent(),
    this.paymentDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  FarmerPaymentsCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required int farmerId,
    this.jobId = const Value.absent(),
    required double totalAmount,
    required double paidAmount,
    required double remainingAmount,
    this.note = const Value.absent(),
    this.paymentDate = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : userPhone = Value(userPhone),
        farmerId = Value(farmerId),
        totalAmount = Value(totalAmount),
        paidAmount = Value(paidAmount),
        remainingAmount = Value(remainingAmount);
  static Insertable<FarmerPayment> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<int>? farmerId,
    Expression<int>? jobId,
    Expression<double>? totalAmount,
    Expression<double>? paidAmount,
    Expression<double>? remainingAmount,
    Expression<String>? note,
    Expression<DateTime>? paymentDate,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (farmerId != null) 'farmer_id': farmerId,
      if (jobId != null) 'job_id': jobId,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (paidAmount != null) 'paid_amount': paidAmount,
      if (remainingAmount != null) 'remaining_amount': remainingAmount,
      if (note != null) 'note': note,
      if (paymentDate != null) 'payment_date': paymentDate,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  FarmerPaymentsCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<int>? farmerId,
      Value<int?>? jobId,
      Value<double>? totalAmount,
      Value<double>? paidAmount,
      Value<double>? remainingAmount,
      Value<String>? note,
      Value<DateTime>? paymentDate,
      Value<DateTime>? updatedAt}) {
    return FarmerPaymentsCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      farmerId: farmerId ?? this.farmerId,
      jobId: jobId ?? this.jobId,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      note: note ?? this.note,
      paymentDate: paymentDate ?? this.paymentDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (farmerId.present) {
      map['farmer_id'] = Variable<int>(farmerId.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<int>(jobId.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<double>(totalAmount.value);
    }
    if (paidAmount.present) {
      map['paid_amount'] = Variable<double>(paidAmount.value);
    }
    if (remainingAmount.present) {
      map['remaining_amount'] = Variable<double>(remainingAmount.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (paymentDate.present) {
      map['payment_date'] = Variable<DateTime>(paymentDate.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FarmerPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('farmerId: $farmerId, ')
          ..write('jobId: $jobId, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('remainingAmount: $remainingAmount, ')
          ..write('note: $note, ')
          ..write('paymentDate: $paymentDate, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ReviewsTable extends Reviews with TableInfo<$ReviewsTable, Review> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _fromPhoneMeta =
      const VerificationMeta('fromPhone');
  @override
  late final GeneratedColumn<String> fromPhone = GeneratedColumn<String>(
      'from_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _toPhoneMeta =
      const VerificationMeta('toPhone');
  @override
  late final GeneratedColumn<String> toPhone = GeneratedColumn<String>(
      'to_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _fromRoleMeta =
      const VerificationMeta('fromRole');
  @override
  late final GeneratedColumn<String> fromRole = GeneratedColumn<String>(
      'from_role', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
      'rating', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _commentMeta =
      const VerificationMeta('comment');
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
      'comment', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, fromPhone, toPhone, fromRole, rating, comment, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reviews';
  @override
  VerificationContext validateIntegrity(Insertable<Review> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('from_phone')) {
      context.handle(_fromPhoneMeta,
          fromPhone.isAcceptableOrUnknown(data['from_phone']!, _fromPhoneMeta));
    } else if (isInserting) {
      context.missing(_fromPhoneMeta);
    }
    if (data.containsKey('to_phone')) {
      context.handle(_toPhoneMeta,
          toPhone.isAcceptableOrUnknown(data['to_phone']!, _toPhoneMeta));
    } else if (isInserting) {
      context.missing(_toPhoneMeta);
    }
    if (data.containsKey('from_role')) {
      context.handle(_fromRoleMeta,
          fromRole.isAcceptableOrUnknown(data['from_role']!, _fromRoleMeta));
    } else if (isInserting) {
      context.missing(_fromRoleMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(_ratingMeta,
          rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta));
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(_commentMeta,
          comment.isAcceptableOrUnknown(data['comment']!, _commentMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Review map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Review(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      fromPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}from_phone'])!,
      toPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_phone'])!,
      fromRole: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}from_role'])!,
      rating: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}rating'])!,
      comment: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}comment'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ReviewsTable createAlias(String alias) {
    return $ReviewsTable(attachedDatabase, alias);
  }
}

class Review extends DataClass implements Insertable<Review> {
  final int id;
  final String fromPhone;
  final String toPhone;
  final String fromRole;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Review(
      {required this.id,
      required this.fromPhone,
      required this.toPhone,
      required this.fromRole,
      required this.rating,
      required this.comment,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['from_phone'] = Variable<String>(fromPhone);
    map['to_phone'] = Variable<String>(toPhone);
    map['from_role'] = Variable<String>(fromRole);
    map['rating'] = Variable<double>(rating);
    map['comment'] = Variable<String>(comment);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ReviewsCompanion toCompanion(bool nullToAbsent) {
    return ReviewsCompanion(
      id: Value(id),
      fromPhone: Value(fromPhone),
      toPhone: Value(toPhone),
      fromRole: Value(fromRole),
      rating: Value(rating),
      comment: Value(comment),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Review.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Review(
      id: serializer.fromJson<int>(json['id']),
      fromPhone: serializer.fromJson<String>(json['fromPhone']),
      toPhone: serializer.fromJson<String>(json['toPhone']),
      fromRole: serializer.fromJson<String>(json['fromRole']),
      rating: serializer.fromJson<double>(json['rating']),
      comment: serializer.fromJson<String>(json['comment']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'fromPhone': serializer.toJson<String>(fromPhone),
      'toPhone': serializer.toJson<String>(toPhone),
      'fromRole': serializer.toJson<String>(fromRole),
      'rating': serializer.toJson<double>(rating),
      'comment': serializer.toJson<String>(comment),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Review copyWith(
          {int? id,
          String? fromPhone,
          String? toPhone,
          String? fromRole,
          double? rating,
          String? comment,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      Review(
        id: id ?? this.id,
        fromPhone: fromPhone ?? this.fromPhone,
        toPhone: toPhone ?? this.toPhone,
        fromRole: fromRole ?? this.fromRole,
        rating: rating ?? this.rating,
        comment: comment ?? this.comment,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Review(')
          ..write('id: $id, ')
          ..write('fromPhone: $fromPhone, ')
          ..write('toPhone: $toPhone, ')
          ..write('fromRole: $fromRole, ')
          ..write('rating: $rating, ')
          ..write('comment: $comment, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, fromPhone, toPhone, fromRole, rating, comment, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Review &&
          other.id == this.id &&
          other.fromPhone == this.fromPhone &&
          other.toPhone == this.toPhone &&
          other.fromRole == this.fromRole &&
          other.rating == this.rating &&
          other.comment == this.comment &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReviewsCompanion extends UpdateCompanion<Review> {
  final Value<int> id;
  final Value<String> fromPhone;
  final Value<String> toPhone;
  final Value<String> fromRole;
  final Value<double> rating;
  final Value<String> comment;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ReviewsCompanion({
    this.id = const Value.absent(),
    this.fromPhone = const Value.absent(),
    this.toPhone = const Value.absent(),
    this.fromRole = const Value.absent(),
    this.rating = const Value.absent(),
    this.comment = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ReviewsCompanion.insert({
    this.id = const Value.absent(),
    required String fromPhone,
    required String toPhone,
    required String fromRole,
    required double rating,
    this.comment = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : fromPhone = Value(fromPhone),
        toPhone = Value(toPhone),
        fromRole = Value(fromRole),
        rating = Value(rating);
  static Insertable<Review> custom({
    Expression<int>? id,
    Expression<String>? fromPhone,
    Expression<String>? toPhone,
    Expression<String>? fromRole,
    Expression<double>? rating,
    Expression<String>? comment,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fromPhone != null) 'from_phone': fromPhone,
      if (toPhone != null) 'to_phone': toPhone,
      if (fromRole != null) 'from_role': fromRole,
      if (rating != null) 'rating': rating,
      if (comment != null) 'comment': comment,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ReviewsCompanion copyWith(
      {Value<int>? id,
      Value<String>? fromPhone,
      Value<String>? toPhone,
      Value<String>? fromRole,
      Value<double>? rating,
      Value<String>? comment,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return ReviewsCompanion(
      id: id ?? this.id,
      fromPhone: fromPhone ?? this.fromPhone,
      toPhone: toPhone ?? this.toPhone,
      fromRole: fromRole ?? this.fromRole,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (fromPhone.present) {
      map['from_phone'] = Variable<String>(fromPhone.value);
    }
    if (toPhone.present) {
      map['to_phone'] = Variable<String>(toPhone.value);
    }
    if (fromRole.present) {
      map['from_role'] = Variable<String>(fromRole.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewsCompanion(')
          ..write('id: $id, ')
          ..write('fromPhone: $fromPhone, ')
          ..write('toPhone: $toPhone, ')
          ..write('fromRole: $fromRole, ')
          ..write('rating: $rating, ')
          ..write('comment: $comment, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $EngineHoursTable extends EngineHours
    with TableInfo<$EngineHoursTable, EngineHour> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EngineHoursTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currentHoursMeta =
      const VerificationMeta('currentHours');
  @override
  late final GeneratedColumn<double> currentHours = GeneratedColumn<double>(
      'current_hours', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, userPhone, currentHours, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'engine_hours';
  @override
  VerificationContext validateIntegrity(Insertable<EngineHour> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('current_hours')) {
      context.handle(
          _currentHoursMeta,
          currentHours.isAcceptableOrUnknown(
              data['current_hours']!, _currentHoursMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EngineHour map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EngineHour(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      currentHours: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}current_hours'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $EngineHoursTable createAlias(String alias) {
    return $EngineHoursTable(attachedDatabase, alias);
  }
}

class EngineHour extends DataClass implements Insertable<EngineHour> {
  final int id;
  final String userPhone;
  final double currentHours;
  final DateTime updatedAt;
  const EngineHour(
      {required this.id,
      required this.userPhone,
      required this.currentHours,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['current_hours'] = Variable<double>(currentHours);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  EngineHoursCompanion toCompanion(bool nullToAbsent) {
    return EngineHoursCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      currentHours: Value(currentHours),
      updatedAt: Value(updatedAt),
    );
  }

  factory EngineHour.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EngineHour(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      currentHours: serializer.fromJson<double>(json['currentHours']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'currentHours': serializer.toJson<double>(currentHours),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EngineHour copyWith(
          {int? id,
          String? userPhone,
          double? currentHours,
          DateTime? updatedAt}) =>
      EngineHour(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        currentHours: currentHours ?? this.currentHours,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('EngineHour(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('currentHours: $currentHours, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userPhone, currentHours, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EngineHour &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.currentHours == this.currentHours &&
          other.updatedAt == this.updatedAt);
}

class EngineHoursCompanion extends UpdateCompanion<EngineHour> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<double> currentHours;
  final Value<DateTime> updatedAt;
  const EngineHoursCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.currentHours = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EngineHoursCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    this.currentHours = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : userPhone = Value(userPhone);
  static Insertable<EngineHour> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<double>? currentHours,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (currentHours != null) 'current_hours': currentHours,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EngineHoursCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<double>? currentHours,
      Value<DateTime>? updatedAt}) {
    return EngineHoursCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      currentHours: currentHours ?? this.currentHours,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (currentHours.present) {
      map['current_hours'] = Variable<double>(currentHours.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EngineHoursCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('currentHours: $currentHours, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ServiceRemindersTable extends ServiceReminders
    with TableInfo<$ServiceRemindersTable, ServiceReminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServiceRemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userPhoneMeta =
      const VerificationMeta('userPhone');
  @override
  late final GeneratedColumn<String> userPhone = GeneratedColumn<String>(
      'user_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serviceNameMeta =
      const VerificationMeta('serviceName');
  @override
  late final GeneratedColumn<String> serviceName = GeneratedColumn<String>(
      'service_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _intervalHoursMeta =
      const VerificationMeta('intervalHours');
  @override
  late final GeneratedColumn<double> intervalHours = GeneratedColumn<double>(
      'interval_hours', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _lastServicedHoursMeta =
      const VerificationMeta('lastServicedHours');
  @override
  late final GeneratedColumn<double> lastServicedHours =
      GeneratedColumn<double>('last_serviced_hours', aliasedName, false,
          type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _isEnabledMeta =
      const VerificationMeta('isEnabled');
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
      'is_enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_enabled" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  List<GeneratedColumn> get $columns =>
      [id, userPhone, serviceName, intervalHours, lastServicedHours, isEnabled];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'service_reminders';
  @override
  VerificationContext validateIntegrity(Insertable<ServiceReminder> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_phone')) {
      context.handle(_userPhoneMeta,
          userPhone.isAcceptableOrUnknown(data['user_phone']!, _userPhoneMeta));
    } else if (isInserting) {
      context.missing(_userPhoneMeta);
    }
    if (data.containsKey('service_name')) {
      context.handle(
          _serviceNameMeta,
          serviceName.isAcceptableOrUnknown(
              data['service_name']!, _serviceNameMeta));
    } else if (isInserting) {
      context.missing(_serviceNameMeta);
    }
    if (data.containsKey('interval_hours')) {
      context.handle(
          _intervalHoursMeta,
          intervalHours.isAcceptableOrUnknown(
              data['interval_hours']!, _intervalHoursMeta));
    } else if (isInserting) {
      context.missing(_intervalHoursMeta);
    }
    if (data.containsKey('last_serviced_hours')) {
      context.handle(
          _lastServicedHoursMeta,
          lastServicedHours.isAcceptableOrUnknown(
              data['last_serviced_hours']!, _lastServicedHoursMeta));
    } else if (isInserting) {
      context.missing(_lastServicedHoursMeta);
    }
    if (data.containsKey('is_enabled')) {
      context.handle(_isEnabledMeta,
          isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServiceReminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServiceReminder(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_phone'])!,
      serviceName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}service_name'])!,
      intervalHours: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}interval_hours'])!,
      lastServicedHours: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}last_serviced_hours'])!,
      isEnabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_enabled'])!,
    );
  }

  @override
  $ServiceRemindersTable createAlias(String alias) {
    return $ServiceRemindersTable(attachedDatabase, alias);
  }
}

class ServiceReminder extends DataClass implements Insertable<ServiceReminder> {
  final int id;
  final String userPhone;
  final String serviceName;
  final double intervalHours;
  final double lastServicedHours;
  final bool isEnabled;
  const ServiceReminder(
      {required this.id,
      required this.userPhone,
      required this.serviceName,
      required this.intervalHours,
      required this.lastServicedHours,
      required this.isEnabled});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_phone'] = Variable<String>(userPhone);
    map['service_name'] = Variable<String>(serviceName);
    map['interval_hours'] = Variable<double>(intervalHours);
    map['last_serviced_hours'] = Variable<double>(lastServicedHours);
    map['is_enabled'] = Variable<bool>(isEnabled);
    return map;
  }

  ServiceRemindersCompanion toCompanion(bool nullToAbsent) {
    return ServiceRemindersCompanion(
      id: Value(id),
      userPhone: Value(userPhone),
      serviceName: Value(serviceName),
      intervalHours: Value(intervalHours),
      lastServicedHours: Value(lastServicedHours),
      isEnabled: Value(isEnabled),
    );
  }

  factory ServiceReminder.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServiceReminder(
      id: serializer.fromJson<int>(json['id']),
      userPhone: serializer.fromJson<String>(json['userPhone']),
      serviceName: serializer.fromJson<String>(json['serviceName']),
      intervalHours: serializer.fromJson<double>(json['intervalHours']),
      lastServicedHours: serializer.fromJson<double>(json['lastServicedHours']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userPhone': serializer.toJson<String>(userPhone),
      'serviceName': serializer.toJson<String>(serviceName),
      'intervalHours': serializer.toJson<double>(intervalHours),
      'lastServicedHours': serializer.toJson<double>(lastServicedHours),
      'isEnabled': serializer.toJson<bool>(isEnabled),
    };
  }

  ServiceReminder copyWith(
          {int? id,
          String? userPhone,
          String? serviceName,
          double? intervalHours,
          double? lastServicedHours,
          bool? isEnabled}) =>
      ServiceReminder(
        id: id ?? this.id,
        userPhone: userPhone ?? this.userPhone,
        serviceName: serviceName ?? this.serviceName,
        intervalHours: intervalHours ?? this.intervalHours,
        lastServicedHours: lastServicedHours ?? this.lastServicedHours,
        isEnabled: isEnabled ?? this.isEnabled,
      );
  @override
  String toString() {
    return (StringBuffer('ServiceReminder(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('serviceName: $serviceName, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('lastServicedHours: $lastServicedHours, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, userPhone, serviceName, intervalHours, lastServicedHours, isEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServiceReminder &&
          other.id == this.id &&
          other.userPhone == this.userPhone &&
          other.serviceName == this.serviceName &&
          other.intervalHours == this.intervalHours &&
          other.lastServicedHours == this.lastServicedHours &&
          other.isEnabled == this.isEnabled);
}

class ServiceRemindersCompanion extends UpdateCompanion<ServiceReminder> {
  final Value<int> id;
  final Value<String> userPhone;
  final Value<String> serviceName;
  final Value<double> intervalHours;
  final Value<double> lastServicedHours;
  final Value<bool> isEnabled;
  const ServiceRemindersCompanion({
    this.id = const Value.absent(),
    this.userPhone = const Value.absent(),
    this.serviceName = const Value.absent(),
    this.intervalHours = const Value.absent(),
    this.lastServicedHours = const Value.absent(),
    this.isEnabled = const Value.absent(),
  });
  ServiceRemindersCompanion.insert({
    this.id = const Value.absent(),
    required String userPhone,
    required String serviceName,
    required double intervalHours,
    required double lastServicedHours,
    this.isEnabled = const Value.absent(),
  })  : userPhone = Value(userPhone),
        serviceName = Value(serviceName),
        intervalHours = Value(intervalHours),
        lastServicedHours = Value(lastServicedHours);
  static Insertable<ServiceReminder> custom({
    Expression<int>? id,
    Expression<String>? userPhone,
    Expression<String>? serviceName,
    Expression<double>? intervalHours,
    Expression<double>? lastServicedHours,
    Expression<bool>? isEnabled,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userPhone != null) 'user_phone': userPhone,
      if (serviceName != null) 'service_name': serviceName,
      if (intervalHours != null) 'interval_hours': intervalHours,
      if (lastServicedHours != null) 'last_serviced_hours': lastServicedHours,
      if (isEnabled != null) 'is_enabled': isEnabled,
    });
  }

  ServiceRemindersCompanion copyWith(
      {Value<int>? id,
      Value<String>? userPhone,
      Value<String>? serviceName,
      Value<double>? intervalHours,
      Value<double>? lastServicedHours,
      Value<bool>? isEnabled}) {
    return ServiceRemindersCompanion(
      id: id ?? this.id,
      userPhone: userPhone ?? this.userPhone,
      serviceName: serviceName ?? this.serviceName,
      intervalHours: intervalHours ?? this.intervalHours,
      lastServicedHours: lastServicedHours ?? this.lastServicedHours,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userPhone.present) {
      map['user_phone'] = Variable<String>(userPhone.value);
    }
    if (serviceName.present) {
      map['service_name'] = Variable<String>(serviceName.value);
    }
    if (intervalHours.present) {
      map['interval_hours'] = Variable<double>(intervalHours.value);
    }
    if (lastServicedHours.present) {
      map['last_serviced_hours'] = Variable<double>(lastServicedHours.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServiceRemindersCompanion(')
          ..write('id: $id, ')
          ..write('userPhone: $userPhone, ')
          ..write('serviceName: $serviceName, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('lastServicedHours: $lastServicedHours, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _senderPhoneMeta =
      const VerificationMeta('senderPhone');
  @override
  late final GeneratedColumn<String> senderPhone = GeneratedColumn<String>(
      'sender_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _receiverPhoneMeta =
      const VerificationMeta('receiverPhone');
  @override
  late final GeneratedColumn<String> receiverPhone = GeneratedColumn<String>(
      'receiver_phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dealIdMeta = const VerificationMeta('dealId');
  @override
  late final GeneratedColumn<int> dealId = GeneratedColumn<int>(
      'deal_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES deals (id) ON DELETE SET NULL'));
  static const VerificationMeta _messageMeta =
      const VerificationMeta('message');
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
      'message', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _photoPathMeta =
      const VerificationMeta('photoPath');
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
      'photo_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _voiceNotePathMeta =
      const VerificationMeta('voiceNotePath');
  @override
  late final GeneratedColumn<String> voiceNotePath = GeneratedColumn<String>(
      'voice_note_path', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
      'is_read', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_read" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        senderPhone,
        receiverPhone,
        dealId,
        message,
        photoPath,
        voiceNotePath,
        isRead,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(Insertable<Message> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sender_phone')) {
      context.handle(
          _senderPhoneMeta,
          senderPhone.isAcceptableOrUnknown(
              data['sender_phone']!, _senderPhoneMeta));
    } else if (isInserting) {
      context.missing(_senderPhoneMeta);
    }
    if (data.containsKey('receiver_phone')) {
      context.handle(
          _receiverPhoneMeta,
          receiverPhone.isAcceptableOrUnknown(
              data['receiver_phone']!, _receiverPhoneMeta));
    } else if (isInserting) {
      context.missing(_receiverPhoneMeta);
    }
    if (data.containsKey('deal_id')) {
      context.handle(_dealIdMeta,
          dealId.isAcceptableOrUnknown(data['deal_id']!, _dealIdMeta));
    }
    if (data.containsKey('message')) {
      context.handle(_messageMeta,
          message.isAcceptableOrUnknown(data['message']!, _messageMeta));
    }
    if (data.containsKey('photo_path')) {
      context.handle(_photoPathMeta,
          photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta));
    }
    if (data.containsKey('voice_note_path')) {
      context.handle(
          _voiceNotePathMeta,
          voiceNotePath.isAcceptableOrUnknown(
              data['voice_note_path']!, _voiceNotePathMeta));
    }
    if (data.containsKey('is_read')) {
      context.handle(_isReadMeta,
          isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      senderPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_phone'])!,
      receiverPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}receiver_phone'])!,
      dealId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deal_id']),
      message: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}message'])!,
      photoPath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}photo_path']),
      voiceNotePath: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}voice_note_path']),
      isRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_read'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class Message extends DataClass implements Insertable<Message> {
  final int id;
  final String senderPhone;
  final String receiverPhone;
  final int? dealId;
  final String message;
  final String? photoPath;
  final String? voiceNotePath;
  final bool isRead;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Message(
      {required this.id,
      required this.senderPhone,
      required this.receiverPhone,
      this.dealId,
      required this.message,
      this.photoPath,
      this.voiceNotePath,
      required this.isRead,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sender_phone'] = Variable<String>(senderPhone);
    map['receiver_phone'] = Variable<String>(receiverPhone);
    if (!nullToAbsent || dealId != null) {
      map['deal_id'] = Variable<int>(dealId);
    }
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || voiceNotePath != null) {
      map['voice_note_path'] = Variable<String>(voiceNotePath);
    }
    map['is_read'] = Variable<bool>(isRead);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      senderPhone: Value(senderPhone),
      receiverPhone: Value(receiverPhone),
      dealId:
          dealId == null && nullToAbsent ? const Value.absent() : Value(dealId),
      message: Value(message),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      voiceNotePath: voiceNotePath == null && nullToAbsent
          ? const Value.absent()
          : Value(voiceNotePath),
      isRead: Value(isRead),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Message.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      id: serializer.fromJson<int>(json['id']),
      senderPhone: serializer.fromJson<String>(json['senderPhone']),
      receiverPhone: serializer.fromJson<String>(json['receiverPhone']),
      dealId: serializer.fromJson<int?>(json['dealId']),
      message: serializer.fromJson<String>(json['message']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      voiceNotePath: serializer.fromJson<String?>(json['voiceNotePath']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'senderPhone': serializer.toJson<String>(senderPhone),
      'receiverPhone': serializer.toJson<String>(receiverPhone),
      'dealId': serializer.toJson<int?>(dealId),
      'message': serializer.toJson<String>(message),
      'photoPath': serializer.toJson<String?>(photoPath),
      'voiceNotePath': serializer.toJson<String?>(voiceNotePath),
      'isRead': serializer.toJson<bool>(isRead),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Message copyWith(
          {int? id,
          String? senderPhone,
          String? receiverPhone,
          Value<int?> dealId = const Value.absent(),
          String? message,
          Value<String?> photoPath = const Value.absent(),
          Value<String?> voiceNotePath = const Value.absent(),
          bool? isRead,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      Message(
        id: id ?? this.id,
        senderPhone: senderPhone ?? this.senderPhone,
        receiverPhone: receiverPhone ?? this.receiverPhone,
        dealId: dealId.present ? dealId.value : this.dealId,
        message: message ?? this.message,
        photoPath: photoPath.present ? photoPath.value : this.photoPath,
        voiceNotePath:
            voiceNotePath.present ? voiceNotePath.value : this.voiceNotePath,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('id: $id, ')
          ..write('senderPhone: $senderPhone, ')
          ..write('receiverPhone: $receiverPhone, ')
          ..write('dealId: $dealId, ')
          ..write('message: $message, ')
          ..write('photoPath: $photoPath, ')
          ..write('voiceNotePath: $voiceNotePath, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, senderPhone, receiverPhone, dealId,
      message, photoPath, voiceNotePath, isRead, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.id == this.id &&
          other.senderPhone == this.senderPhone &&
          other.receiverPhone == this.receiverPhone &&
          other.dealId == this.dealId &&
          other.message == this.message &&
          other.photoPath == this.photoPath &&
          other.voiceNotePath == this.voiceNotePath &&
          other.isRead == this.isRead &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<int> id;
  final Value<String> senderPhone;
  final Value<String> receiverPhone;
  final Value<int?> dealId;
  final Value<String> message;
  final Value<String?> photoPath;
  final Value<String?> voiceNotePath;
  final Value<bool> isRead;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.senderPhone = const Value.absent(),
    this.receiverPhone = const Value.absent(),
    this.dealId = const Value.absent(),
    this.message = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.voiceNotePath = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MessagesCompanion.insert({
    this.id = const Value.absent(),
    required String senderPhone,
    required String receiverPhone,
    this.dealId = const Value.absent(),
    this.message = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.voiceNotePath = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : senderPhone = Value(senderPhone),
        receiverPhone = Value(receiverPhone);
  static Insertable<Message> custom({
    Expression<int>? id,
    Expression<String>? senderPhone,
    Expression<String>? receiverPhone,
    Expression<int>? dealId,
    Expression<String>? message,
    Expression<String>? photoPath,
    Expression<String>? voiceNotePath,
    Expression<bool>? isRead,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (senderPhone != null) 'sender_phone': senderPhone,
      if (receiverPhone != null) 'receiver_phone': receiverPhone,
      if (dealId != null) 'deal_id': dealId,
      if (message != null) 'message': message,
      if (photoPath != null) 'photo_path': photoPath,
      if (voiceNotePath != null) 'voice_note_path': voiceNotePath,
      if (isRead != null) 'is_read': isRead,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MessagesCompanion copyWith(
      {Value<int>? id,
      Value<String>? senderPhone,
      Value<String>? receiverPhone,
      Value<int?>? dealId,
      Value<String>? message,
      Value<String?>? photoPath,
      Value<String?>? voiceNotePath,
      Value<bool>? isRead,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return MessagesCompanion(
      id: id ?? this.id,
      senderPhone: senderPhone ?? this.senderPhone,
      receiverPhone: receiverPhone ?? this.receiverPhone,
      dealId: dealId ?? this.dealId,
      message: message ?? this.message,
      photoPath: photoPath ?? this.photoPath,
      voiceNotePath: voiceNotePath ?? this.voiceNotePath,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (senderPhone.present) {
      map['sender_phone'] = Variable<String>(senderPhone.value);
    }
    if (receiverPhone.present) {
      map['receiver_phone'] = Variable<String>(receiverPhone.value);
    }
    if (dealId.present) {
      map['deal_id'] = Variable<int>(dealId.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (voiceNotePath.present) {
      map['voice_note_path'] = Variable<String>(voiceNotePath.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('id: $id, ')
          ..write('senderPhone: $senderPhone, ')
          ..write('receiverPhone: $receiverPhone, ')
          ..write('dealId: $dealId, ')
          ..write('message: $message, ')
          ..write('photoPath: $photoPath, ')
          ..write('voiceNotePath: $voiceNotePath, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final $FarmersTable farmers = $FarmersTable(this);
  late final $WorkersTable workers = $WorkersTable(this);
  late final $FasalInfoTable fasalInfo = $FasalInfoTable(this);
  late final $DealsTable deals = $DealsTable(this);
  late final $JobsTable jobs = $JobsTable(this);
  late final $JobWorkersTable jobWorkers = $JobWorkersTable(this);
  late final $MachinePartsTable machineParts = $MachinePartsTable(this);
  late final $WorkerPaymentsTable workerPayments = $WorkerPaymentsTable(this);
  late final $FarmerPaymentsTable farmerPayments = $FarmerPaymentsTable(this);
  late final $ReviewsTable reviews = $ReviewsTable(this);
  late final $EngineHoursTable engineHours = $EngineHoursTable(this);
  late final $ServiceRemindersTable serviceReminders =
      $ServiceRemindersTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        farmers,
        workers,
        fasalInfo,
        deals,
        jobs,
        jobWorkers,
        machineParts,
        workerPayments,
        farmerPayments,
        reviews,
        engineHours,
        serviceReminders,
        messages
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('fasal_info',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('deals', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('farmers',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('jobs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('deals',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('jobs', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('jobs',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('job_workers', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('workers',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('job_workers', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('jobs',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('machine_parts', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('workers',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('worker_payments', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('jobs',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('worker_payments', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('farmers',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('farmer_payments', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('jobs',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('farmer_payments', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('deals',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('messages', kind: UpdateKind.update),
            ],
          ),
        ],
      );
}
