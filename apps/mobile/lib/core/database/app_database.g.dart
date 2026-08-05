// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
      'email', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _firstNameMeta =
      const VerificationMeta('firstName');
  @override
  late final GeneratedColumn<String> firstName = GeneratedColumn<String>(
      'first_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _lastNameMeta =
      const VerificationMeta('lastName');
  @override
  late final GeneratedColumn<String> lastName = GeneratedColumn<String>(
      'last_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fullNameMeta =
      const VerificationMeta('fullName');
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
      'full_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _avatarUrlMeta =
      const VerificationMeta('avatarUrl');
  @override
  late final GeneratedColumn<String> avatarUrl = GeneratedColumn<String>(
      'avatar_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _graduationYearMeta =
      const VerificationMeta('graduationYear');
  @override
  late final GeneratedColumn<int> graduationYear = GeneratedColumn<int>(
      'graduation_year', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _degreeMeta = const VerificationMeta('degree');
  @override
  late final GeneratedColumn<String> degree = GeneratedColumn<String>(
      'degree', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _majorMeta = const VerificationMeta('major');
  @override
  late final GeneratedColumn<String> major = GeneratedColumn<String>(
      'major', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _currentCompanyMeta =
      const VerificationMeta('currentCompany');
  @override
  late final GeneratedColumn<String> currentCompany = GeneratedColumn<String>(
      'current_company', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _currentPositionMeta =
      const VerificationMeta('currentPosition');
  @override
  late final GeneratedColumn<String> currentPosition = GeneratedColumn<String>(
      'current_position', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
      'bio', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _linkedinUrlMeta =
      const VerificationMeta('linkedinUrl');
  @override
  late final GeneratedColumn<String> linkedinUrl = GeneratedColumn<String>(
      'linkedin_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _websiteUrlMeta =
      const VerificationMeta('websiteUrl');
  @override
  late final GeneratedColumn<String> websiteUrl = GeneratedColumn<String>(
      'website_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isVerifiedMeta =
      const VerificationMeta('isVerified');
  @override
  late final GeneratedColumn<bool> isVerified = GeneratedColumn<bool>(
      'is_verified', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_verified" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _isMentorMeta =
      const VerificationMeta('isMentor');
  @override
  late final GeneratedColumn<bool> isMentor = GeneratedColumn<bool>(
      'is_mentor', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_mentor" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _mentorTopicsMeta =
      const VerificationMeta('mentorTopics');
  @override
  late final GeneratedColumn<String> mentorTopics = GeneratedColumn<String>(
      'mentor_topics', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _mentorStatusMeta =
      const VerificationMeta('mentorStatus');
  @override
  late final GeneratedColumn<String> mentorStatus = GeneratedColumn<String>(
      'mentor_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _departmentMeta =
      const VerificationMeta('department');
  @override
  late final GeneratedColumn<String> department = GeneratedColumn<String>(
      'department', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _skillsMeta = const VerificationMeta('skills');
  @override
  late final GeneratedColumn<String> skills = GeneratedColumn<String>(
      'skills', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _accountTypeMeta =
      const VerificationMeta('accountType');
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
      'account_type', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _preferredLocaleMeta =
      const VerificationMeta('preferredLocale');
  @override
  late final GeneratedColumn<String> preferredLocale = GeneratedColumn<String>(
      'preferred_locale', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        email,
        firstName,
        lastName,
        fullName,
        avatarUrl,
        graduationYear,
        degree,
        major,
        currentCompany,
        currentPosition,
        location,
        bio,
        linkedinUrl,
        websiteUrl,
        isVerified,
        isMentor,
        mentorTopics,
        mentorStatus,
        department,
        skills,
        accountType,
        tenantId,
        preferredLocale,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(Insertable<Profile> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
          _emailMeta, email.isAcceptableOrUnknown(data['email']!, _emailMeta));
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('first_name')) {
      context.handle(_firstNameMeta,
          firstName.isAcceptableOrUnknown(data['first_name']!, _firstNameMeta));
    }
    if (data.containsKey('last_name')) {
      context.handle(_lastNameMeta,
          lastName.isAcceptableOrUnknown(data['last_name']!, _lastNameMeta));
    }
    if (data.containsKey('full_name')) {
      context.handle(_fullNameMeta,
          fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta));
    }
    if (data.containsKey('avatar_url')) {
      context.handle(_avatarUrlMeta,
          avatarUrl.isAcceptableOrUnknown(data['avatar_url']!, _avatarUrlMeta));
    }
    if (data.containsKey('graduation_year')) {
      context.handle(
          _graduationYearMeta,
          graduationYear.isAcceptableOrUnknown(
              data['graduation_year']!, _graduationYearMeta));
    }
    if (data.containsKey('degree')) {
      context.handle(_degreeMeta,
          degree.isAcceptableOrUnknown(data['degree']!, _degreeMeta));
    }
    if (data.containsKey('major')) {
      context.handle(
          _majorMeta, major.isAcceptableOrUnknown(data['major']!, _majorMeta));
    }
    if (data.containsKey('current_company')) {
      context.handle(
          _currentCompanyMeta,
          currentCompany.isAcceptableOrUnknown(
              data['current_company']!, _currentCompanyMeta));
    }
    if (data.containsKey('current_position')) {
      context.handle(
          _currentPositionMeta,
          currentPosition.isAcceptableOrUnknown(
              data['current_position']!, _currentPositionMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('bio')) {
      context.handle(
          _bioMeta, bio.isAcceptableOrUnknown(data['bio']!, _bioMeta));
    }
    if (data.containsKey('linkedin_url')) {
      context.handle(
          _linkedinUrlMeta,
          linkedinUrl.isAcceptableOrUnknown(
              data['linkedin_url']!, _linkedinUrlMeta));
    }
    if (data.containsKey('website_url')) {
      context.handle(
          _websiteUrlMeta,
          websiteUrl.isAcceptableOrUnknown(
              data['website_url']!, _websiteUrlMeta));
    }
    if (data.containsKey('is_verified')) {
      context.handle(
          _isVerifiedMeta,
          isVerified.isAcceptableOrUnknown(
              data['is_verified']!, _isVerifiedMeta));
    }
    if (data.containsKey('is_mentor')) {
      context.handle(_isMentorMeta,
          isMentor.isAcceptableOrUnknown(data['is_mentor']!, _isMentorMeta));
    }
    if (data.containsKey('mentor_topics')) {
      context.handle(
          _mentorTopicsMeta,
          mentorTopics.isAcceptableOrUnknown(
              data['mentor_topics']!, _mentorTopicsMeta));
    }
    if (data.containsKey('mentor_status')) {
      context.handle(
          _mentorStatusMeta,
          mentorStatus.isAcceptableOrUnknown(
              data['mentor_status']!, _mentorStatusMeta));
    }
    if (data.containsKey('department')) {
      context.handle(
          _departmentMeta,
          department.isAcceptableOrUnknown(
              data['department']!, _departmentMeta));
    }
    if (data.containsKey('skills')) {
      context.handle(_skillsMeta,
          skills.isAcceptableOrUnknown(data['skills']!, _skillsMeta));
    }
    if (data.containsKey('account_type')) {
      context.handle(
          _accountTypeMeta,
          accountType.isAcceptableOrUnknown(
              data['account_type']!, _accountTypeMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('preferred_locale')) {
      context.handle(
          _preferredLocaleMeta,
          preferredLocale.isAcceptableOrUnknown(
              data['preferred_locale']!, _preferredLocaleMeta));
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
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      email: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}email'])!,
      firstName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}first_name']),
      lastName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_name']),
      fullName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}full_name']),
      avatarUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}avatar_url']),
      graduationYear: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}graduation_year']),
      degree: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}degree']),
      major: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}major']),
      currentCompany: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}current_company']),
      currentPosition: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}current_position']),
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location']),
      bio: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}bio']),
      linkedinUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}linkedin_url']),
      websiteUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}website_url']),
      isVerified: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_verified'])!,
      isMentor: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_mentor'])!,
      mentorTopics: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mentor_topics']),
      mentorStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mentor_status'])!,
      department: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}department']),
      skills: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}skills']),
      accountType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_type']),
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      preferredLocale: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}preferred_locale']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class Profile extends DataClass implements Insertable<Profile> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? fullName;
  final String? avatarUrl;
  final int? graduationYear;
  final String? degree;
  final String? major;
  final String? currentCompany;
  final String? currentPosition;
  final String? location;
  final String? bio;
  final String? linkedinUrl;
  final String? websiteUrl;
  final bool isVerified;
  final bool isMentor;
  final String? mentorTopics;
  final String mentorStatus;
  final String? department;
  final String? skills;
  final String? accountType;
  final String? tenantId;
  final String? preferredLocale;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Profile(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.email,
      this.firstName,
      this.lastName,
      this.fullName,
      this.avatarUrl,
      this.graduationYear,
      this.degree,
      this.major,
      this.currentCompany,
      this.currentPosition,
      this.location,
      this.bio,
      this.linkedinUrl,
      this.websiteUrl,
      required this.isVerified,
      required this.isMentor,
      this.mentorTopics,
      required this.mentorStatus,
      this.department,
      this.skills,
      this.accountType,
      this.tenantId,
      this.preferredLocale,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || firstName != null) {
      map['first_name'] = Variable<String>(firstName);
    }
    if (!nullToAbsent || lastName != null) {
      map['last_name'] = Variable<String>(lastName);
    }
    if (!nullToAbsent || fullName != null) {
      map['full_name'] = Variable<String>(fullName);
    }
    if (!nullToAbsent || avatarUrl != null) {
      map['avatar_url'] = Variable<String>(avatarUrl);
    }
    if (!nullToAbsent || graduationYear != null) {
      map['graduation_year'] = Variable<int>(graduationYear);
    }
    if (!nullToAbsent || degree != null) {
      map['degree'] = Variable<String>(degree);
    }
    if (!nullToAbsent || major != null) {
      map['major'] = Variable<String>(major);
    }
    if (!nullToAbsent || currentCompany != null) {
      map['current_company'] = Variable<String>(currentCompany);
    }
    if (!nullToAbsent || currentPosition != null) {
      map['current_position'] = Variable<String>(currentPosition);
    }
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    if (!nullToAbsent || bio != null) {
      map['bio'] = Variable<String>(bio);
    }
    if (!nullToAbsent || linkedinUrl != null) {
      map['linkedin_url'] = Variable<String>(linkedinUrl);
    }
    if (!nullToAbsent || websiteUrl != null) {
      map['website_url'] = Variable<String>(websiteUrl);
    }
    map['is_verified'] = Variable<bool>(isVerified);
    map['is_mentor'] = Variable<bool>(isMentor);
    if (!nullToAbsent || mentorTopics != null) {
      map['mentor_topics'] = Variable<String>(mentorTopics);
    }
    map['mentor_status'] = Variable<String>(mentorStatus);
    if (!nullToAbsent || department != null) {
      map['department'] = Variable<String>(department);
    }
    if (!nullToAbsent || skills != null) {
      map['skills'] = Variable<String>(skills);
    }
    if (!nullToAbsent || accountType != null) {
      map['account_type'] = Variable<String>(accountType);
    }
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || preferredLocale != null) {
      map['preferred_locale'] = Variable<String>(preferredLocale);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      email: Value(email),
      firstName: firstName == null && nullToAbsent
          ? const Value.absent()
          : Value(firstName),
      lastName: lastName == null && nullToAbsent
          ? const Value.absent()
          : Value(lastName),
      fullName: fullName == null && nullToAbsent
          ? const Value.absent()
          : Value(fullName),
      avatarUrl: avatarUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarUrl),
      graduationYear: graduationYear == null && nullToAbsent
          ? const Value.absent()
          : Value(graduationYear),
      degree:
          degree == null && nullToAbsent ? const Value.absent() : Value(degree),
      major:
          major == null && nullToAbsent ? const Value.absent() : Value(major),
      currentCompany: currentCompany == null && nullToAbsent
          ? const Value.absent()
          : Value(currentCompany),
      currentPosition: currentPosition == null && nullToAbsent
          ? const Value.absent()
          : Value(currentPosition),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      bio: bio == null && nullToAbsent ? const Value.absent() : Value(bio),
      linkedinUrl: linkedinUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedinUrl),
      websiteUrl: websiteUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(websiteUrl),
      isVerified: Value(isVerified),
      isMentor: Value(isMentor),
      mentorTopics: mentorTopics == null && nullToAbsent
          ? const Value.absent()
          : Value(mentorTopics),
      mentorStatus: Value(mentorStatus),
      department: department == null && nullToAbsent
          ? const Value.absent()
          : Value(department),
      skills:
          skills == null && nullToAbsent ? const Value.absent() : Value(skills),
      accountType: accountType == null && nullToAbsent
          ? const Value.absent()
          : Value(accountType),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      preferredLocale: preferredLocale == null && nullToAbsent
          ? const Value.absent()
          : Value(preferredLocale),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      email: serializer.fromJson<String>(json['email']),
      firstName: serializer.fromJson<String?>(json['firstName']),
      lastName: serializer.fromJson<String?>(json['lastName']),
      fullName: serializer.fromJson<String?>(json['fullName']),
      avatarUrl: serializer.fromJson<String?>(json['avatarUrl']),
      graduationYear: serializer.fromJson<int?>(json['graduationYear']),
      degree: serializer.fromJson<String?>(json['degree']),
      major: serializer.fromJson<String?>(json['major']),
      currentCompany: serializer.fromJson<String?>(json['currentCompany']),
      currentPosition: serializer.fromJson<String?>(json['currentPosition']),
      location: serializer.fromJson<String?>(json['location']),
      bio: serializer.fromJson<String?>(json['bio']),
      linkedinUrl: serializer.fromJson<String?>(json['linkedinUrl']),
      websiteUrl: serializer.fromJson<String?>(json['websiteUrl']),
      isVerified: serializer.fromJson<bool>(json['isVerified']),
      isMentor: serializer.fromJson<bool>(json['isMentor']),
      mentorTopics: serializer.fromJson<String?>(json['mentorTopics']),
      mentorStatus: serializer.fromJson<String>(json['mentorStatus']),
      department: serializer.fromJson<String?>(json['department']),
      skills: serializer.fromJson<String?>(json['skills']),
      accountType: serializer.fromJson<String?>(json['accountType']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      preferredLocale: serializer.fromJson<String?>(json['preferredLocale']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'email': serializer.toJson<String>(email),
      'firstName': serializer.toJson<String?>(firstName),
      'lastName': serializer.toJson<String?>(lastName),
      'fullName': serializer.toJson<String?>(fullName),
      'avatarUrl': serializer.toJson<String?>(avatarUrl),
      'graduationYear': serializer.toJson<int?>(graduationYear),
      'degree': serializer.toJson<String?>(degree),
      'major': serializer.toJson<String?>(major),
      'currentCompany': serializer.toJson<String?>(currentCompany),
      'currentPosition': serializer.toJson<String?>(currentPosition),
      'location': serializer.toJson<String?>(location),
      'bio': serializer.toJson<String?>(bio),
      'linkedinUrl': serializer.toJson<String?>(linkedinUrl),
      'websiteUrl': serializer.toJson<String?>(websiteUrl),
      'isVerified': serializer.toJson<bool>(isVerified),
      'isMentor': serializer.toJson<bool>(isMentor),
      'mentorTopics': serializer.toJson<String?>(mentorTopics),
      'mentorStatus': serializer.toJson<String>(mentorStatus),
      'department': serializer.toJson<String?>(department),
      'skills': serializer.toJson<String?>(skills),
      'accountType': serializer.toJson<String?>(accountType),
      'tenantId': serializer.toJson<String?>(tenantId),
      'preferredLocale': serializer.toJson<String?>(preferredLocale),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Profile copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? email,
          Value<String?> firstName = const Value.absent(),
          Value<String?> lastName = const Value.absent(),
          Value<String?> fullName = const Value.absent(),
          Value<String?> avatarUrl = const Value.absent(),
          Value<int?> graduationYear = const Value.absent(),
          Value<String?> degree = const Value.absent(),
          Value<String?> major = const Value.absent(),
          Value<String?> currentCompany = const Value.absent(),
          Value<String?> currentPosition = const Value.absent(),
          Value<String?> location = const Value.absent(),
          Value<String?> bio = const Value.absent(),
          Value<String?> linkedinUrl = const Value.absent(),
          Value<String?> websiteUrl = const Value.absent(),
          bool? isVerified,
          bool? isMentor,
          Value<String?> mentorTopics = const Value.absent(),
          String? mentorStatus,
          Value<String?> department = const Value.absent(),
          Value<String?> skills = const Value.absent(),
          Value<String?> accountType = const Value.absent(),
          Value<String?> tenantId = const Value.absent(),
          Value<String?> preferredLocale = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Profile(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        email: email ?? this.email,
        firstName: firstName.present ? firstName.value : this.firstName,
        lastName: lastName.present ? lastName.value : this.lastName,
        fullName: fullName.present ? fullName.value : this.fullName,
        avatarUrl: avatarUrl.present ? avatarUrl.value : this.avatarUrl,
        graduationYear:
            graduationYear.present ? graduationYear.value : this.graduationYear,
        degree: degree.present ? degree.value : this.degree,
        major: major.present ? major.value : this.major,
        currentCompany:
            currentCompany.present ? currentCompany.value : this.currentCompany,
        currentPosition: currentPosition.present
            ? currentPosition.value
            : this.currentPosition,
        location: location.present ? location.value : this.location,
        bio: bio.present ? bio.value : this.bio,
        linkedinUrl: linkedinUrl.present ? linkedinUrl.value : this.linkedinUrl,
        websiteUrl: websiteUrl.present ? websiteUrl.value : this.websiteUrl,
        isVerified: isVerified ?? this.isVerified,
        isMentor: isMentor ?? this.isMentor,
        mentorTopics:
            mentorTopics.present ? mentorTopics.value : this.mentorTopics,
        mentorStatus: mentorStatus ?? this.mentorStatus,
        department: department.present ? department.value : this.department,
        skills: skills.present ? skills.value : this.skills,
        accountType: accountType.present ? accountType.value : this.accountType,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        preferredLocale: preferredLocale.present
            ? preferredLocale.value
            : this.preferredLocale,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      email: data.email.present ? data.email.value : this.email,
      firstName: data.firstName.present ? data.firstName.value : this.firstName,
      lastName: data.lastName.present ? data.lastName.value : this.lastName,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      avatarUrl: data.avatarUrl.present ? data.avatarUrl.value : this.avatarUrl,
      graduationYear: data.graduationYear.present
          ? data.graduationYear.value
          : this.graduationYear,
      degree: data.degree.present ? data.degree.value : this.degree,
      major: data.major.present ? data.major.value : this.major,
      currentCompany: data.currentCompany.present
          ? data.currentCompany.value
          : this.currentCompany,
      currentPosition: data.currentPosition.present
          ? data.currentPosition.value
          : this.currentPosition,
      location: data.location.present ? data.location.value : this.location,
      bio: data.bio.present ? data.bio.value : this.bio,
      linkedinUrl:
          data.linkedinUrl.present ? data.linkedinUrl.value : this.linkedinUrl,
      websiteUrl:
          data.websiteUrl.present ? data.websiteUrl.value : this.websiteUrl,
      isVerified:
          data.isVerified.present ? data.isVerified.value : this.isVerified,
      isMentor: data.isMentor.present ? data.isMentor.value : this.isMentor,
      mentorTopics: data.mentorTopics.present
          ? data.mentorTopics.value
          : this.mentorTopics,
      mentorStatus: data.mentorStatus.present
          ? data.mentorStatus.value
          : this.mentorStatus,
      department:
          data.department.present ? data.department.value : this.department,
      skills: data.skills.present ? data.skills.value : this.skills,
      accountType:
          data.accountType.present ? data.accountType.value : this.accountType,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      preferredLocale: data.preferredLocale.present
          ? data.preferredLocale.value
          : this.preferredLocale,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('fullName: $fullName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('graduationYear: $graduationYear, ')
          ..write('degree: $degree, ')
          ..write('major: $major, ')
          ..write('currentCompany: $currentCompany, ')
          ..write('currentPosition: $currentPosition, ')
          ..write('location: $location, ')
          ..write('bio: $bio, ')
          ..write('linkedinUrl: $linkedinUrl, ')
          ..write('websiteUrl: $websiteUrl, ')
          ..write('isVerified: $isVerified, ')
          ..write('isMentor: $isMentor, ')
          ..write('mentorTopics: $mentorTopics, ')
          ..write('mentorStatus: $mentorStatus, ')
          ..write('department: $department, ')
          ..write('skills: $skills, ')
          ..write('accountType: $accountType, ')
          ..write('tenantId: $tenantId, ')
          ..write('preferredLocale: $preferredLocale, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        version,
        syncStatus,
        deletedAt,
        id,
        email,
        firstName,
        lastName,
        fullName,
        avatarUrl,
        graduationYear,
        degree,
        major,
        currentCompany,
        currentPosition,
        location,
        bio,
        linkedinUrl,
        websiteUrl,
        isVerified,
        isMentor,
        mentorTopics,
        mentorStatus,
        department,
        skills,
        accountType,
        tenantId,
        preferredLocale,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.email == this.email &&
          other.firstName == this.firstName &&
          other.lastName == this.lastName &&
          other.fullName == this.fullName &&
          other.avatarUrl == this.avatarUrl &&
          other.graduationYear == this.graduationYear &&
          other.degree == this.degree &&
          other.major == this.major &&
          other.currentCompany == this.currentCompany &&
          other.currentPosition == this.currentPosition &&
          other.location == this.location &&
          other.bio == this.bio &&
          other.linkedinUrl == this.linkedinUrl &&
          other.websiteUrl == this.websiteUrl &&
          other.isVerified == this.isVerified &&
          other.isMentor == this.isMentor &&
          other.mentorTopics == this.mentorTopics &&
          other.mentorStatus == this.mentorStatus &&
          other.department == this.department &&
          other.skills == this.skills &&
          other.accountType == this.accountType &&
          other.tenantId == this.tenantId &&
          other.preferredLocale == this.preferredLocale &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> email;
  final Value<String?> firstName;
  final Value<String?> lastName;
  final Value<String?> fullName;
  final Value<String?> avatarUrl;
  final Value<int?> graduationYear;
  final Value<String?> degree;
  final Value<String?> major;
  final Value<String?> currentCompany;
  final Value<String?> currentPosition;
  final Value<String?> location;
  final Value<String?> bio;
  final Value<String?> linkedinUrl;
  final Value<String?> websiteUrl;
  final Value<bool> isVerified;
  final Value<bool> isMentor;
  final Value<String?> mentorTopics;
  final Value<String> mentorStatus;
  final Value<String?> department;
  final Value<String?> skills;
  final Value<String?> accountType;
  final Value<String?> tenantId;
  final Value<String?> preferredLocale;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.email = const Value.absent(),
    this.firstName = const Value.absent(),
    this.lastName = const Value.absent(),
    this.fullName = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.graduationYear = const Value.absent(),
    this.degree = const Value.absent(),
    this.major = const Value.absent(),
    this.currentCompany = const Value.absent(),
    this.currentPosition = const Value.absent(),
    this.location = const Value.absent(),
    this.bio = const Value.absent(),
    this.linkedinUrl = const Value.absent(),
    this.websiteUrl = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.isMentor = const Value.absent(),
    this.mentorTopics = const Value.absent(),
    this.mentorStatus = const Value.absent(),
    this.department = const Value.absent(),
    this.skills = const Value.absent(),
    this.accountType = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.preferredLocale = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String email,
    this.firstName = const Value.absent(),
    this.lastName = const Value.absent(),
    this.fullName = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.graduationYear = const Value.absent(),
    this.degree = const Value.absent(),
    this.major = const Value.absent(),
    this.currentCompany = const Value.absent(),
    this.currentPosition = const Value.absent(),
    this.location = const Value.absent(),
    this.bio = const Value.absent(),
    this.linkedinUrl = const Value.absent(),
    this.websiteUrl = const Value.absent(),
    this.isVerified = const Value.absent(),
    this.isMentor = const Value.absent(),
    this.mentorTopics = const Value.absent(),
    this.mentorStatus = const Value.absent(),
    this.department = const Value.absent(),
    this.skills = const Value.absent(),
    this.accountType = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.preferredLocale = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        email = Value(email);
  static Insertable<Profile> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? email,
    Expression<String>? firstName,
    Expression<String>? lastName,
    Expression<String>? fullName,
    Expression<String>? avatarUrl,
    Expression<int>? graduationYear,
    Expression<String>? degree,
    Expression<String>? major,
    Expression<String>? currentCompany,
    Expression<String>? currentPosition,
    Expression<String>? location,
    Expression<String>? bio,
    Expression<String>? linkedinUrl,
    Expression<String>? websiteUrl,
    Expression<bool>? isVerified,
    Expression<bool>? isMentor,
    Expression<String>? mentorTopics,
    Expression<String>? mentorStatus,
    Expression<String>? department,
    Expression<String>? skills,
    Expression<String>? accountType,
    Expression<String>? tenantId,
    Expression<String>? preferredLocale,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (email != null) 'email': email,
      if (firstName != null) 'first_name': firstName,
      if (lastName != null) 'last_name': lastName,
      if (fullName != null) 'full_name': fullName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (graduationYear != null) 'graduation_year': graduationYear,
      if (degree != null) 'degree': degree,
      if (major != null) 'major': major,
      if (currentCompany != null) 'current_company': currentCompany,
      if (currentPosition != null) 'current_position': currentPosition,
      if (location != null) 'location': location,
      if (bio != null) 'bio': bio,
      if (linkedinUrl != null) 'linkedin_url': linkedinUrl,
      if (websiteUrl != null) 'website_url': websiteUrl,
      if (isVerified != null) 'is_verified': isVerified,
      if (isMentor != null) 'is_mentor': isMentor,
      if (mentorTopics != null) 'mentor_topics': mentorTopics,
      if (mentorStatus != null) 'mentor_status': mentorStatus,
      if (department != null) 'department': department,
      if (skills != null) 'skills': skills,
      if (accountType != null) 'account_type': accountType,
      if (tenantId != null) 'tenant_id': tenantId,
      if (preferredLocale != null) 'preferred_locale': preferredLocale,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? email,
      Value<String?>? firstName,
      Value<String?>? lastName,
      Value<String?>? fullName,
      Value<String?>? avatarUrl,
      Value<int?>? graduationYear,
      Value<String?>? degree,
      Value<String?>? major,
      Value<String?>? currentCompany,
      Value<String?>? currentPosition,
      Value<String?>? location,
      Value<String?>? bio,
      Value<String?>? linkedinUrl,
      Value<String?>? websiteUrl,
      Value<bool>? isVerified,
      Value<bool>? isMentor,
      Value<String?>? mentorTopics,
      Value<String>? mentorStatus,
      Value<String?>? department,
      Value<String?>? skills,
      Value<String?>? accountType,
      Value<String?>? tenantId,
      Value<String?>? preferredLocale,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return ProfilesCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      graduationYear: graduationYear ?? this.graduationYear,
      degree: degree ?? this.degree,
      major: major ?? this.major,
      currentCompany: currentCompany ?? this.currentCompany,
      currentPosition: currentPosition ?? this.currentPosition,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      linkedinUrl: linkedinUrl ?? this.linkedinUrl,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      isVerified: isVerified ?? this.isVerified,
      isMentor: isMentor ?? this.isMentor,
      mentorTopics: mentorTopics ?? this.mentorTopics,
      mentorStatus: mentorStatus ?? this.mentorStatus,
      department: department ?? this.department,
      skills: skills ?? this.skills,
      accountType: accountType ?? this.accountType,
      tenantId: tenantId ?? this.tenantId,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (firstName.present) {
      map['first_name'] = Variable<String>(firstName.value);
    }
    if (lastName.present) {
      map['last_name'] = Variable<String>(lastName.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (avatarUrl.present) {
      map['avatar_url'] = Variable<String>(avatarUrl.value);
    }
    if (graduationYear.present) {
      map['graduation_year'] = Variable<int>(graduationYear.value);
    }
    if (degree.present) {
      map['degree'] = Variable<String>(degree.value);
    }
    if (major.present) {
      map['major'] = Variable<String>(major.value);
    }
    if (currentCompany.present) {
      map['current_company'] = Variable<String>(currentCompany.value);
    }
    if (currentPosition.present) {
      map['current_position'] = Variable<String>(currentPosition.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (linkedinUrl.present) {
      map['linkedin_url'] = Variable<String>(linkedinUrl.value);
    }
    if (websiteUrl.present) {
      map['website_url'] = Variable<String>(websiteUrl.value);
    }
    if (isVerified.present) {
      map['is_verified'] = Variable<bool>(isVerified.value);
    }
    if (isMentor.present) {
      map['is_mentor'] = Variable<bool>(isMentor.value);
    }
    if (mentorTopics.present) {
      map['mentor_topics'] = Variable<String>(mentorTopics.value);
    }
    if (mentorStatus.present) {
      map['mentor_status'] = Variable<String>(mentorStatus.value);
    }
    if (department.present) {
      map['department'] = Variable<String>(department.value);
    }
    if (skills.present) {
      map['skills'] = Variable<String>(skills.value);
    }
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (preferredLocale.present) {
      map['preferred_locale'] = Variable<String>(preferredLocale.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('ProfilesCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('email: $email, ')
          ..write('firstName: $firstName, ')
          ..write('lastName: $lastName, ')
          ..write('fullName: $fullName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('graduationYear: $graduationYear, ')
          ..write('degree: $degree, ')
          ..write('major: $major, ')
          ..write('currentCompany: $currentCompany, ')
          ..write('currentPosition: $currentPosition, ')
          ..write('location: $location, ')
          ..write('bio: $bio, ')
          ..write('linkedinUrl: $linkedinUrl, ')
          ..write('websiteUrl: $websiteUrl, ')
          ..write('isVerified: $isVerified, ')
          ..write('isMentor: $isMentor, ')
          ..write('mentorTopics: $mentorTopics, ')
          ..write('mentorStatus: $mentorStatus, ')
          ..write('department: $department, ')
          ..write('skills: $skills, ')
          ..write('accountType: $accountType, ')
          ..write('tenantId: $tenantId, ')
          ..write('preferredLocale: $preferredLocale, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TenantsTable extends Tenants with TableInfo<$TenantsTable, Tenant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TenantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _slugMeta = const VerificationMeta('slug');
  @override
  late final GeneratedColumn<String> slug = GeneratedColumn<String>(
      'slug', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _domainMeta = const VerificationMeta('domain');
  @override
  late final GeneratedColumn<String> domain = GeneratedColumn<String>(
      'domain', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _logoUrlMeta =
      const VerificationMeta('logoUrl');
  @override
  late final GeneratedColumn<String> logoUrl = GeneratedColumn<String>(
      'logo_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _primaryColorMeta =
      const VerificationMeta('primaryColor');
  @override
  late final GeneratedColumn<String> primaryColor = GeneratedColumn<String>(
      'primary_color', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('#2563EB'));
  static const VerificationMeta _planMeta = const VerificationMeta('plan');
  @override
  late final GeneratedColumn<String> plan = GeneratedColumn<String>(
      'plan', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('starter'));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _settingsMeta =
      const VerificationMeta('settings');
  @override
  late final GeneratedColumn<String> settings = GeneratedColumn<String>(
      'settings', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        slug,
        name,
        domain,
        logoUrl,
        primaryColor,
        plan,
        isActive,
        settings,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tenants';
  @override
  VerificationContext validateIntegrity(Insertable<Tenant> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('slug')) {
      context.handle(
          _slugMeta, slug.isAcceptableOrUnknown(data['slug']!, _slugMeta));
    } else if (isInserting) {
      context.missing(_slugMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('domain')) {
      context.handle(_domainMeta,
          domain.isAcceptableOrUnknown(data['domain']!, _domainMeta));
    }
    if (data.containsKey('logo_url')) {
      context.handle(_logoUrlMeta,
          logoUrl.isAcceptableOrUnknown(data['logo_url']!, _logoUrlMeta));
    }
    if (data.containsKey('primary_color')) {
      context.handle(
          _primaryColorMeta,
          primaryColor.isAcceptableOrUnknown(
              data['primary_color']!, _primaryColorMeta));
    }
    if (data.containsKey('plan')) {
      context.handle(
          _planMeta, plan.isAcceptableOrUnknown(data['plan']!, _planMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('settings')) {
      context.handle(_settingsMeta,
          settings.isAcceptableOrUnknown(data['settings']!, _settingsMeta));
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
  Tenant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tenant(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      slug: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}slug'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      domain: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}domain']),
      logoUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}logo_url']),
      primaryColor: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}primary_color'])!,
      plan: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}plan'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      settings: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}settings']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $TenantsTable createAlias(String alias) {
    return $TenantsTable(attachedDatabase, alias);
  }
}

class Tenant extends DataClass implements Insertable<Tenant> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String slug;
  final String name;
  final String? domain;
  final String? logoUrl;
  final String primaryColor;
  final String plan;
  final bool isActive;
  final String? settings;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Tenant(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.slug,
      required this.name,
      this.domain,
      this.logoUrl,
      required this.primaryColor,
      required this.plan,
      required this.isActive,
      this.settings,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['slug'] = Variable<String>(slug);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || domain != null) {
      map['domain'] = Variable<String>(domain);
    }
    if (!nullToAbsent || logoUrl != null) {
      map['logo_url'] = Variable<String>(logoUrl);
    }
    map['primary_color'] = Variable<String>(primaryColor);
    map['plan'] = Variable<String>(plan);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || settings != null) {
      map['settings'] = Variable<String>(settings);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  TenantsCompanion toCompanion(bool nullToAbsent) {
    return TenantsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      slug: Value(slug),
      name: Value(name),
      domain:
          domain == null && nullToAbsent ? const Value.absent() : Value(domain),
      logoUrl: logoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(logoUrl),
      primaryColor: Value(primaryColor),
      plan: Value(plan),
      isActive: Value(isActive),
      settings: settings == null && nullToAbsent
          ? const Value.absent()
          : Value(settings),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Tenant.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tenant(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      slug: serializer.fromJson<String>(json['slug']),
      name: serializer.fromJson<String>(json['name']),
      domain: serializer.fromJson<String?>(json['domain']),
      logoUrl: serializer.fromJson<String?>(json['logoUrl']),
      primaryColor: serializer.fromJson<String>(json['primaryColor']),
      plan: serializer.fromJson<String>(json['plan']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      settings: serializer.fromJson<String?>(json['settings']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'slug': serializer.toJson<String>(slug),
      'name': serializer.toJson<String>(name),
      'domain': serializer.toJson<String?>(domain),
      'logoUrl': serializer.toJson<String?>(logoUrl),
      'primaryColor': serializer.toJson<String>(primaryColor),
      'plan': serializer.toJson<String>(plan),
      'isActive': serializer.toJson<bool>(isActive),
      'settings': serializer.toJson<String?>(settings),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Tenant copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? slug,
          String? name,
          Value<String?> domain = const Value.absent(),
          Value<String?> logoUrl = const Value.absent(),
          String? primaryColor,
          String? plan,
          bool? isActive,
          Value<String?> settings = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Tenant(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        slug: slug ?? this.slug,
        name: name ?? this.name,
        domain: domain.present ? domain.value : this.domain,
        logoUrl: logoUrl.present ? logoUrl.value : this.logoUrl,
        primaryColor: primaryColor ?? this.primaryColor,
        plan: plan ?? this.plan,
        isActive: isActive ?? this.isActive,
        settings: settings.present ? settings.value : this.settings,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Tenant copyWithCompanion(TenantsCompanion data) {
    return Tenant(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      slug: data.slug.present ? data.slug.value : this.slug,
      name: data.name.present ? data.name.value : this.name,
      domain: data.domain.present ? data.domain.value : this.domain,
      logoUrl: data.logoUrl.present ? data.logoUrl.value : this.logoUrl,
      primaryColor: data.primaryColor.present
          ? data.primaryColor.value
          : this.primaryColor,
      plan: data.plan.present ? data.plan.value : this.plan,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      settings: data.settings.present ? data.settings.value : this.settings,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tenant(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('domain: $domain, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('primaryColor: $primaryColor, ')
          ..write('plan: $plan, ')
          ..write('isActive: $isActive, ')
          ..write('settings: $settings, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      slug,
      name,
      domain,
      logoUrl,
      primaryColor,
      plan,
      isActive,
      settings,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tenant &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.slug == this.slug &&
          other.name == this.name &&
          other.domain == this.domain &&
          other.logoUrl == this.logoUrl &&
          other.primaryColor == this.primaryColor &&
          other.plan == this.plan &&
          other.isActive == this.isActive &&
          other.settings == this.settings &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TenantsCompanion extends UpdateCompanion<Tenant> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> slug;
  final Value<String> name;
  final Value<String?> domain;
  final Value<String?> logoUrl;
  final Value<String> primaryColor;
  final Value<String> plan;
  final Value<bool> isActive;
  final Value<String?> settings;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const TenantsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.slug = const Value.absent(),
    this.name = const Value.absent(),
    this.domain = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.primaryColor = const Value.absent(),
    this.plan = const Value.absent(),
    this.isActive = const Value.absent(),
    this.settings = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TenantsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String slug,
    required String name,
    this.domain = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.primaryColor = const Value.absent(),
    this.plan = const Value.absent(),
    this.isActive = const Value.absent(),
    this.settings = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        slug = Value(slug),
        name = Value(name);
  static Insertable<Tenant> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? slug,
    Expression<String>? name,
    Expression<String>? domain,
    Expression<String>? logoUrl,
    Expression<String>? primaryColor,
    Expression<String>? plan,
    Expression<bool>? isActive,
    Expression<String>? settings,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (slug != null) 'slug': slug,
      if (name != null) 'name': name,
      if (domain != null) 'domain': domain,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (primaryColor != null) 'primary_color': primaryColor,
      if (plan != null) 'plan': plan,
      if (isActive != null) 'is_active': isActive,
      if (settings != null) 'settings': settings,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TenantsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? slug,
      Value<String>? name,
      Value<String?>? domain,
      Value<String?>? logoUrl,
      Value<String>? primaryColor,
      Value<String>? plan,
      Value<bool>? isActive,
      Value<String?>? settings,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return TenantsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      domain: domain ?? this.domain,
      logoUrl: logoUrl ?? this.logoUrl,
      primaryColor: primaryColor ?? this.primaryColor,
      plan: plan ?? this.plan,
      isActive: isActive ?? this.isActive,
      settings: settings ?? this.settings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (slug.present) {
      map['slug'] = Variable<String>(slug.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (domain.present) {
      map['domain'] = Variable<String>(domain.value);
    }
    if (logoUrl.present) {
      map['logo_url'] = Variable<String>(logoUrl.value);
    }
    if (primaryColor.present) {
      map['primary_color'] = Variable<String>(primaryColor.value);
    }
    if (plan.present) {
      map['plan'] = Variable<String>(plan.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (settings.present) {
      map['settings'] = Variable<String>(settings.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('TenantsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('slug: $slug, ')
          ..write('name: $name, ')
          ..write('domain: $domain, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('primaryColor: $primaryColor, ')
          ..write('plan: $plan, ')
          ..write('isActive: $isActive, ')
          ..write('settings: $settings, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JobsTable extends Jobs with TableInfo<$JobsTable, Job> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyNameMeta =
      const VerificationMeta('companyName');
  @override
  late final GeneratedColumn<String> companyName = GeneratedColumn<String>(
      'company_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _jobTypeMeta =
      const VerificationMeta('jobType');
  @override
  late final GeneratedColumn<String> jobType = GeneratedColumn<String>(
      'job_type', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _requirementsMeta =
      const VerificationMeta('requirements');
  @override
  late final GeneratedColumn<String> requirements = GeneratedColumn<String>(
      'requirements', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _salaryRangeMeta =
      const VerificationMeta('salaryRange');
  @override
  late final GeneratedColumn<String> salaryRange = GeneratedColumn<String>(
      'salary_range', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _applicationUrlMeta =
      const VerificationMeta('applicationUrl');
  @override
  late final GeneratedColumn<String> applicationUrl = GeneratedColumn<String>(
      'application_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _contactEmailMeta =
      const VerificationMeta('contactEmail');
  @override
  late final GeneratedColumn<String> contactEmail = GeneratedColumn<String>(
      'contact_email', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _expiresAtMeta =
      const VerificationMeta('expiresAt');
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
      'expires_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _postedByMeta =
      const VerificationMeta('postedBy');
  @override
  late final GeneratedColumn<String> postedBy = GeneratedColumn<String>(
      'posted_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _isApprovedMeta =
      const VerificationMeta('isApproved');
  @override
  late final GeneratedColumn<bool> isApproved = GeneratedColumn<bool>(
      'is_approved', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_approved" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _approvalStatusMeta =
      const VerificationMeta('approvalStatus');
  @override
  late final GeneratedColumn<String> approvalStatus = GeneratedColumn<String>(
      'approval_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _industryMeta =
      const VerificationMeta('industry');
  @override
  late final GeneratedColumn<String> industry = GeneratedColumn<String>(
      'industry', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _experienceLevelMeta =
      const VerificationMeta('experienceLevel');
  @override
  late final GeneratedColumn<String> experienceLevel = GeneratedColumn<String>(
      'experience_level', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _educationRequiredMeta =
      const VerificationMeta('educationRequired');
  @override
  late final GeneratedColumn<String> educationRequired =
      GeneratedColumn<String>('education_required', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deadlineMeta =
      const VerificationMeta('deadline');
  @override
  late final GeneratedColumn<DateTime> deadline = GeneratedColumn<DateTime>(
      'deadline', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _isBookmarkedMeta =
      const VerificationMeta('isBookmarked');
  @override
  late final GeneratedColumn<bool> isBookmarked = GeneratedColumn<bool>(
      'is_bookmarked', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_bookmarked" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        title,
        companyName,
        location,
        jobType,
        description,
        requirements,
        salaryRange,
        applicationUrl,
        contactEmail,
        expiresAt,
        postedBy,
        isActive,
        isApproved,
        approvalStatus,
        industry,
        experienceLevel,
        educationRequired,
        tenantId,
        deadline,
        createdAt,
        updatedAt,
        isBookmarked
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
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('company_name')) {
      context.handle(
          _companyNameMeta,
          companyName.isAcceptableOrUnknown(
              data['company_name']!, _companyNameMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    } else if (isInserting) {
      context.missing(_locationMeta);
    }
    if (data.containsKey('job_type')) {
      context.handle(_jobTypeMeta,
          jobType.isAcceptableOrUnknown(data['job_type']!, _jobTypeMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('requirements')) {
      context.handle(
          _requirementsMeta,
          requirements.isAcceptableOrUnknown(
              data['requirements']!, _requirementsMeta));
    }
    if (data.containsKey('salary_range')) {
      context.handle(
          _salaryRangeMeta,
          salaryRange.isAcceptableOrUnknown(
              data['salary_range']!, _salaryRangeMeta));
    }
    if (data.containsKey('application_url')) {
      context.handle(
          _applicationUrlMeta,
          applicationUrl.isAcceptableOrUnknown(
              data['application_url']!, _applicationUrlMeta));
    }
    if (data.containsKey('contact_email')) {
      context.handle(
          _contactEmailMeta,
          contactEmail.isAcceptableOrUnknown(
              data['contact_email']!, _contactEmailMeta));
    }
    if (data.containsKey('expires_at')) {
      context.handle(_expiresAtMeta,
          expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta));
    }
    if (data.containsKey('posted_by')) {
      context.handle(_postedByMeta,
          postedBy.isAcceptableOrUnknown(data['posted_by']!, _postedByMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('is_approved')) {
      context.handle(
          _isApprovedMeta,
          isApproved.isAcceptableOrUnknown(
              data['is_approved']!, _isApprovedMeta));
    }
    if (data.containsKey('approval_status')) {
      context.handle(
          _approvalStatusMeta,
          approvalStatus.isAcceptableOrUnknown(
              data['approval_status']!, _approvalStatusMeta));
    }
    if (data.containsKey('industry')) {
      context.handle(_industryMeta,
          industry.isAcceptableOrUnknown(data['industry']!, _industryMeta));
    }
    if (data.containsKey('experience_level')) {
      context.handle(
          _experienceLevelMeta,
          experienceLevel.isAcceptableOrUnknown(
              data['experience_level']!, _experienceLevelMeta));
    }
    if (data.containsKey('education_required')) {
      context.handle(
          _educationRequiredMeta,
          educationRequired.isAcceptableOrUnknown(
              data['education_required']!, _educationRequiredMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('deadline')) {
      context.handle(_deadlineMeta,
          deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('is_bookmarked')) {
      context.handle(
          _isBookmarkedMeta,
          isBookmarked.isAcceptableOrUnknown(
              data['is_bookmarked']!, _isBookmarkedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Job map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Job(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      companyName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_name']),
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location'])!,
      jobType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}job_type']),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      requirements: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}requirements']),
      salaryRange: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}salary_range']),
      applicationUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}application_url']),
      contactEmail: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}contact_email']),
      expiresAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}expires_at']),
      postedBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}posted_by']),
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      isApproved: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_approved'])!,
      approvalStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}approval_status'])!,
      industry: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}industry']),
      experienceLevel: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}experience_level']),
      educationRequired: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}education_required']),
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      deadline: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deadline']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
      isBookmarked: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_bookmarked'])!,
    );
  }

  @override
  $JobsTable createAlias(String alias) {
    return $JobsTable(attachedDatabase, alias);
  }
}

class Job extends DataClass implements Insertable<Job> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String title;
  final String? companyName;
  final String location;
  final String? jobType;
  final String? description;
  final String? requirements;
  final String? salaryRange;
  final String? applicationUrl;
  final String? contactEmail;
  final DateTime? expiresAt;
  final String? postedBy;
  final bool isActive;
  final bool isApproved;
  final String approvalStatus;
  final String? industry;
  final String? experienceLevel;
  final String? educationRequired;
  final String? tenantId;
  final DateTime? deadline;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isBookmarked;
  const Job(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.title,
      this.companyName,
      required this.location,
      this.jobType,
      this.description,
      this.requirements,
      this.salaryRange,
      this.applicationUrl,
      this.contactEmail,
      this.expiresAt,
      this.postedBy,
      required this.isActive,
      required this.isApproved,
      required this.approvalStatus,
      this.industry,
      this.experienceLevel,
      this.educationRequired,
      this.tenantId,
      this.deadline,
      this.createdAt,
      this.updatedAt,
      required this.isBookmarked});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || companyName != null) {
      map['company_name'] = Variable<String>(companyName);
    }
    map['location'] = Variable<String>(location);
    if (!nullToAbsent || jobType != null) {
      map['job_type'] = Variable<String>(jobType);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || requirements != null) {
      map['requirements'] = Variable<String>(requirements);
    }
    if (!nullToAbsent || salaryRange != null) {
      map['salary_range'] = Variable<String>(salaryRange);
    }
    if (!nullToAbsent || applicationUrl != null) {
      map['application_url'] = Variable<String>(applicationUrl);
    }
    if (!nullToAbsent || contactEmail != null) {
      map['contact_email'] = Variable<String>(contactEmail);
    }
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<DateTime>(expiresAt);
    }
    if (!nullToAbsent || postedBy != null) {
      map['posted_by'] = Variable<String>(postedBy);
    }
    map['is_active'] = Variable<bool>(isActive);
    map['is_approved'] = Variable<bool>(isApproved);
    map['approval_status'] = Variable<String>(approvalStatus);
    if (!nullToAbsent || industry != null) {
      map['industry'] = Variable<String>(industry);
    }
    if (!nullToAbsent || experienceLevel != null) {
      map['experience_level'] = Variable<String>(experienceLevel);
    }
    if (!nullToAbsent || educationRequired != null) {
      map['education_required'] = Variable<String>(educationRequired);
    }
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || deadline != null) {
      map['deadline'] = Variable<DateTime>(deadline);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['is_bookmarked'] = Variable<bool>(isBookmarked);
    return map;
  }

  JobsCompanion toCompanion(bool nullToAbsent) {
    return JobsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      title: Value(title),
      companyName: companyName == null && nullToAbsent
          ? const Value.absent()
          : Value(companyName),
      location: Value(location),
      jobType: jobType == null && nullToAbsent
          ? const Value.absent()
          : Value(jobType),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      requirements: requirements == null && nullToAbsent
          ? const Value.absent()
          : Value(requirements),
      salaryRange: salaryRange == null && nullToAbsent
          ? const Value.absent()
          : Value(salaryRange),
      applicationUrl: applicationUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(applicationUrl),
      contactEmail: contactEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(contactEmail),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      postedBy: postedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(postedBy),
      isActive: Value(isActive),
      isApproved: Value(isApproved),
      approvalStatus: Value(approvalStatus),
      industry: industry == null && nullToAbsent
          ? const Value.absent()
          : Value(industry),
      experienceLevel: experienceLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(experienceLevel),
      educationRequired: educationRequired == null && nullToAbsent
          ? const Value.absent()
          : Value(educationRequired),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      deadline: deadline == null && nullToAbsent
          ? const Value.absent()
          : Value(deadline),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      isBookmarked: Value(isBookmarked),
    );
  }

  factory Job.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Job(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      companyName: serializer.fromJson<String?>(json['companyName']),
      location: serializer.fromJson<String>(json['location']),
      jobType: serializer.fromJson<String?>(json['jobType']),
      description: serializer.fromJson<String?>(json['description']),
      requirements: serializer.fromJson<String?>(json['requirements']),
      salaryRange: serializer.fromJson<String?>(json['salaryRange']),
      applicationUrl: serializer.fromJson<String?>(json['applicationUrl']),
      contactEmail: serializer.fromJson<String?>(json['contactEmail']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      postedBy: serializer.fromJson<String?>(json['postedBy']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      isApproved: serializer.fromJson<bool>(json['isApproved']),
      approvalStatus: serializer.fromJson<String>(json['approvalStatus']),
      industry: serializer.fromJson<String?>(json['industry']),
      experienceLevel: serializer.fromJson<String?>(json['experienceLevel']),
      educationRequired:
          serializer.fromJson<String?>(json['educationRequired']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      deadline: serializer.fromJson<DateTime?>(json['deadline']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      isBookmarked: serializer.fromJson<bool>(json['isBookmarked']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'companyName': serializer.toJson<String?>(companyName),
      'location': serializer.toJson<String>(location),
      'jobType': serializer.toJson<String?>(jobType),
      'description': serializer.toJson<String?>(description),
      'requirements': serializer.toJson<String?>(requirements),
      'salaryRange': serializer.toJson<String?>(salaryRange),
      'applicationUrl': serializer.toJson<String?>(applicationUrl),
      'contactEmail': serializer.toJson<String?>(contactEmail),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'postedBy': serializer.toJson<String?>(postedBy),
      'isActive': serializer.toJson<bool>(isActive),
      'isApproved': serializer.toJson<bool>(isApproved),
      'approvalStatus': serializer.toJson<String>(approvalStatus),
      'industry': serializer.toJson<String?>(industry),
      'experienceLevel': serializer.toJson<String?>(experienceLevel),
      'educationRequired': serializer.toJson<String?>(educationRequired),
      'tenantId': serializer.toJson<String?>(tenantId),
      'deadline': serializer.toJson<DateTime?>(deadline),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'isBookmarked': serializer.toJson<bool>(isBookmarked),
    };
  }

  Job copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? title,
          Value<String?> companyName = const Value.absent(),
          String? location,
          Value<String?> jobType = const Value.absent(),
          Value<String?> description = const Value.absent(),
          Value<String?> requirements = const Value.absent(),
          Value<String?> salaryRange = const Value.absent(),
          Value<String?> applicationUrl = const Value.absent(),
          Value<String?> contactEmail = const Value.absent(),
          Value<DateTime?> expiresAt = const Value.absent(),
          Value<String?> postedBy = const Value.absent(),
          bool? isActive,
          bool? isApproved,
          String? approvalStatus,
          Value<String?> industry = const Value.absent(),
          Value<String?> experienceLevel = const Value.absent(),
          Value<String?> educationRequired = const Value.absent(),
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> deadline = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent(),
          bool? isBookmarked}) =>
      Job(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        title: title ?? this.title,
        companyName: companyName.present ? companyName.value : this.companyName,
        location: location ?? this.location,
        jobType: jobType.present ? jobType.value : this.jobType,
        description: description.present ? description.value : this.description,
        requirements:
            requirements.present ? requirements.value : this.requirements,
        salaryRange: salaryRange.present ? salaryRange.value : this.salaryRange,
        applicationUrl:
            applicationUrl.present ? applicationUrl.value : this.applicationUrl,
        contactEmail:
            contactEmail.present ? contactEmail.value : this.contactEmail,
        expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
        postedBy: postedBy.present ? postedBy.value : this.postedBy,
        isActive: isActive ?? this.isActive,
        isApproved: isApproved ?? this.isApproved,
        approvalStatus: approvalStatus ?? this.approvalStatus,
        industry: industry.present ? industry.value : this.industry,
        experienceLevel: experienceLevel.present
            ? experienceLevel.value
            : this.experienceLevel,
        educationRequired: educationRequired.present
            ? educationRequired.value
            : this.educationRequired,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        deadline: deadline.present ? deadline.value : this.deadline,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
        isBookmarked: isBookmarked ?? this.isBookmarked,
      );
  Job copyWithCompanion(JobsCompanion data) {
    return Job(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      companyName:
          data.companyName.present ? data.companyName.value : this.companyName,
      location: data.location.present ? data.location.value : this.location,
      jobType: data.jobType.present ? data.jobType.value : this.jobType,
      description:
          data.description.present ? data.description.value : this.description,
      requirements: data.requirements.present
          ? data.requirements.value
          : this.requirements,
      salaryRange:
          data.salaryRange.present ? data.salaryRange.value : this.salaryRange,
      applicationUrl: data.applicationUrl.present
          ? data.applicationUrl.value
          : this.applicationUrl,
      contactEmail: data.contactEmail.present
          ? data.contactEmail.value
          : this.contactEmail,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      postedBy: data.postedBy.present ? data.postedBy.value : this.postedBy,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      isApproved:
          data.isApproved.present ? data.isApproved.value : this.isApproved,
      approvalStatus: data.approvalStatus.present
          ? data.approvalStatus.value
          : this.approvalStatus,
      industry: data.industry.present ? data.industry.value : this.industry,
      experienceLevel: data.experienceLevel.present
          ? data.experienceLevel.value
          : this.experienceLevel,
      educationRequired: data.educationRequired.present
          ? data.educationRequired.value
          : this.educationRequired,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      isBookmarked: data.isBookmarked.present
          ? data.isBookmarked.value
          : this.isBookmarked,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Job(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('companyName: $companyName, ')
          ..write('location: $location, ')
          ..write('jobType: $jobType, ')
          ..write('description: $description, ')
          ..write('requirements: $requirements, ')
          ..write('salaryRange: $salaryRange, ')
          ..write('applicationUrl: $applicationUrl, ')
          ..write('contactEmail: $contactEmail, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('postedBy: $postedBy, ')
          ..write('isActive: $isActive, ')
          ..write('isApproved: $isApproved, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('industry: $industry, ')
          ..write('experienceLevel: $experienceLevel, ')
          ..write('educationRequired: $educationRequired, ')
          ..write('tenantId: $tenantId, ')
          ..write('deadline: $deadline, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isBookmarked: $isBookmarked')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        version,
        syncStatus,
        deletedAt,
        id,
        title,
        companyName,
        location,
        jobType,
        description,
        requirements,
        salaryRange,
        applicationUrl,
        contactEmail,
        expiresAt,
        postedBy,
        isActive,
        isApproved,
        approvalStatus,
        industry,
        experienceLevel,
        educationRequired,
        tenantId,
        deadline,
        createdAt,
        updatedAt,
        isBookmarked
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Job &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.title == this.title &&
          other.companyName == this.companyName &&
          other.location == this.location &&
          other.jobType == this.jobType &&
          other.description == this.description &&
          other.requirements == this.requirements &&
          other.salaryRange == this.salaryRange &&
          other.applicationUrl == this.applicationUrl &&
          other.contactEmail == this.contactEmail &&
          other.expiresAt == this.expiresAt &&
          other.postedBy == this.postedBy &&
          other.isActive == this.isActive &&
          other.isApproved == this.isApproved &&
          other.approvalStatus == this.approvalStatus &&
          other.industry == this.industry &&
          other.experienceLevel == this.experienceLevel &&
          other.educationRequired == this.educationRequired &&
          other.tenantId == this.tenantId &&
          other.deadline == this.deadline &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.isBookmarked == this.isBookmarked);
}

class JobsCompanion extends UpdateCompanion<Job> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> title;
  final Value<String?> companyName;
  final Value<String> location;
  final Value<String?> jobType;
  final Value<String?> description;
  final Value<String?> requirements;
  final Value<String?> salaryRange;
  final Value<String?> applicationUrl;
  final Value<String?> contactEmail;
  final Value<DateTime?> expiresAt;
  final Value<String?> postedBy;
  final Value<bool> isActive;
  final Value<bool> isApproved;
  final Value<String> approvalStatus;
  final Value<String?> industry;
  final Value<String?> experienceLevel;
  final Value<String?> educationRequired;
  final Value<String?> tenantId;
  final Value<DateTime?> deadline;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<bool> isBookmarked;
  final Value<int> rowid;
  const JobsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.companyName = const Value.absent(),
    this.location = const Value.absent(),
    this.jobType = const Value.absent(),
    this.description = const Value.absent(),
    this.requirements = const Value.absent(),
    this.salaryRange = const Value.absent(),
    this.applicationUrl = const Value.absent(),
    this.contactEmail = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.postedBy = const Value.absent(),
    this.isActive = const Value.absent(),
    this.isApproved = const Value.absent(),
    this.approvalStatus = const Value.absent(),
    this.industry = const Value.absent(),
    this.experienceLevel = const Value.absent(),
    this.educationRequired = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.deadline = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JobsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String title,
    this.companyName = const Value.absent(),
    required String location,
    this.jobType = const Value.absent(),
    this.description = const Value.absent(),
    this.requirements = const Value.absent(),
    this.salaryRange = const Value.absent(),
    this.applicationUrl = const Value.absent(),
    this.contactEmail = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.postedBy = const Value.absent(),
    this.isActive = const Value.absent(),
    this.isApproved = const Value.absent(),
    this.approvalStatus = const Value.absent(),
    this.industry = const Value.absent(),
    this.experienceLevel = const Value.absent(),
    this.educationRequired = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.deadline = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        location = Value(location);
  static Insertable<Job> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? companyName,
    Expression<String>? location,
    Expression<String>? jobType,
    Expression<String>? description,
    Expression<String>? requirements,
    Expression<String>? salaryRange,
    Expression<String>? applicationUrl,
    Expression<String>? contactEmail,
    Expression<DateTime>? expiresAt,
    Expression<String>? postedBy,
    Expression<bool>? isActive,
    Expression<bool>? isApproved,
    Expression<String>? approvalStatus,
    Expression<String>? industry,
    Expression<String>? experienceLevel,
    Expression<String>? educationRequired,
    Expression<String>? tenantId,
    Expression<DateTime>? deadline,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? isBookmarked,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (companyName != null) 'company_name': companyName,
      if (location != null) 'location': location,
      if (jobType != null) 'job_type': jobType,
      if (description != null) 'description': description,
      if (requirements != null) 'requirements': requirements,
      if (salaryRange != null) 'salary_range': salaryRange,
      if (applicationUrl != null) 'application_url': applicationUrl,
      if (contactEmail != null) 'contact_email': contactEmail,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (postedBy != null) 'posted_by': postedBy,
      if (isActive != null) 'is_active': isActive,
      if (isApproved != null) 'is_approved': isApproved,
      if (approvalStatus != null) 'approval_status': approvalStatus,
      if (industry != null) 'industry': industry,
      if (experienceLevel != null) 'experience_level': experienceLevel,
      if (educationRequired != null) 'education_required': educationRequired,
      if (tenantId != null) 'tenant_id': tenantId,
      if (deadline != null) 'deadline': deadline,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (isBookmarked != null) 'is_bookmarked': isBookmarked,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JobsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? title,
      Value<String?>? companyName,
      Value<String>? location,
      Value<String?>? jobType,
      Value<String?>? description,
      Value<String?>? requirements,
      Value<String?>? salaryRange,
      Value<String?>? applicationUrl,
      Value<String?>? contactEmail,
      Value<DateTime?>? expiresAt,
      Value<String?>? postedBy,
      Value<bool>? isActive,
      Value<bool>? isApproved,
      Value<String>? approvalStatus,
      Value<String?>? industry,
      Value<String?>? experienceLevel,
      Value<String?>? educationRequired,
      Value<String?>? tenantId,
      Value<DateTime?>? deadline,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<bool>? isBookmarked,
      Value<int>? rowid}) {
    return JobsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      title: title ?? this.title,
      companyName: companyName ?? this.companyName,
      location: location ?? this.location,
      jobType: jobType ?? this.jobType,
      description: description ?? this.description,
      requirements: requirements ?? this.requirements,
      salaryRange: salaryRange ?? this.salaryRange,
      applicationUrl: applicationUrl ?? this.applicationUrl,
      contactEmail: contactEmail ?? this.contactEmail,
      expiresAt: expiresAt ?? this.expiresAt,
      postedBy: postedBy ?? this.postedBy,
      isActive: isActive ?? this.isActive,
      isApproved: isApproved ?? this.isApproved,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      industry: industry ?? this.industry,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      educationRequired: educationRequired ?? this.educationRequired,
      tenantId: tenantId ?? this.tenantId,
      deadline: deadline ?? this.deadline,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (companyName.present) {
      map['company_name'] = Variable<String>(companyName.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (jobType.present) {
      map['job_type'] = Variable<String>(jobType.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (requirements.present) {
      map['requirements'] = Variable<String>(requirements.value);
    }
    if (salaryRange.present) {
      map['salary_range'] = Variable<String>(salaryRange.value);
    }
    if (applicationUrl.present) {
      map['application_url'] = Variable<String>(applicationUrl.value);
    }
    if (contactEmail.present) {
      map['contact_email'] = Variable<String>(contactEmail.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (postedBy.present) {
      map['posted_by'] = Variable<String>(postedBy.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (isApproved.present) {
      map['is_approved'] = Variable<bool>(isApproved.value);
    }
    if (approvalStatus.present) {
      map['approval_status'] = Variable<String>(approvalStatus.value);
    }
    if (industry.present) {
      map['industry'] = Variable<String>(industry.value);
    }
    if (experienceLevel.present) {
      map['experience_level'] = Variable<String>(experienceLevel.value);
    }
    if (educationRequired.present) {
      map['education_required'] = Variable<String>(educationRequired.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<DateTime>(deadline.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (isBookmarked.present) {
      map['is_bookmarked'] = Variable<bool>(isBookmarked.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('companyName: $companyName, ')
          ..write('location: $location, ')
          ..write('jobType: $jobType, ')
          ..write('description: $description, ')
          ..write('requirements: $requirements, ')
          ..write('salaryRange: $salaryRange, ')
          ..write('applicationUrl: $applicationUrl, ')
          ..write('contactEmail: $contactEmail, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('postedBy: $postedBy, ')
          ..write('isActive: $isActive, ')
          ..write('isApproved: $isApproved, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('industry: $industry, ')
          ..write('experienceLevel: $experienceLevel, ')
          ..write('educationRequired: $educationRequired, ')
          ..write('tenantId: $tenantId, ')
          ..write('deadline: $deadline, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('isBookmarked: $isBookmarked, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JobApplicationsTable extends JobApplications
    with TableInfo<$JobApplicationsTable, JobApplication> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobApplicationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _jobIdMeta = const VerificationMeta('jobId');
  @override
  late final GeneratedColumn<String> jobId = GeneratedColumn<String>(
      'job_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _applicantIdMeta =
      const VerificationMeta('applicantId');
  @override
  late final GeneratedColumn<String> applicantId = GeneratedColumn<String>(
      'applicant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _resumeUrlMeta =
      const VerificationMeta('resumeUrl');
  @override
  late final GeneratedColumn<String> resumeUrl = GeneratedColumn<String>(
      'resume_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _coverLetterMeta =
      const VerificationMeta('coverLetter');
  @override
  late final GeneratedColumn<String> coverLetter = GeneratedColumn<String>(
      'cover_letter', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('submitted'));
  static const VerificationMeta _placementStatusMeta =
      const VerificationMeta('placementStatus');
  @override
  late final GeneratedColumn<String> placementStatus = GeneratedColumn<String>(
      'placement_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('applied'));
  static const VerificationMeta _rejectionReasonMeta =
      const VerificationMeta('rejectionReason');
  @override
  late final GeneratedColumn<String> rejectionReason = GeneratedColumn<String>(
      'rejection_reason', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _interviewScheduledAtMeta =
      const VerificationMeta('interviewScheduledAt');
  @override
  late final GeneratedColumn<DateTime> interviewScheduledAt =
      GeneratedColumn<DateTime>('interview_scheduled_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _lastStatusChangedAtMeta =
      const VerificationMeta('lastStatusChangedAt');
  @override
  late final GeneratedColumn<DateTime> lastStatusChangedAt =
      GeneratedColumn<DateTime>('last_status_changed_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        jobId,
        applicantId,
        resumeUrl,
        coverLetter,
        status,
        placementStatus,
        rejectionReason,
        interviewScheduledAt,
        tenantId,
        createdAt,
        updatedAt,
        lastStatusChangedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'job_applications';
  @override
  VerificationContext validateIntegrity(Insertable<JobApplication> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('job_id')) {
      context.handle(
          _jobIdMeta, jobId.isAcceptableOrUnknown(data['job_id']!, _jobIdMeta));
    }
    if (data.containsKey('applicant_id')) {
      context.handle(
          _applicantIdMeta,
          applicantId.isAcceptableOrUnknown(
              data['applicant_id']!, _applicantIdMeta));
    }
    if (data.containsKey('resume_url')) {
      context.handle(_resumeUrlMeta,
          resumeUrl.isAcceptableOrUnknown(data['resume_url']!, _resumeUrlMeta));
    }
    if (data.containsKey('cover_letter')) {
      context.handle(
          _coverLetterMeta,
          coverLetter.isAcceptableOrUnknown(
              data['cover_letter']!, _coverLetterMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('placement_status')) {
      context.handle(
          _placementStatusMeta,
          placementStatus.isAcceptableOrUnknown(
              data['placement_status']!, _placementStatusMeta));
    }
    if (data.containsKey('rejection_reason')) {
      context.handle(
          _rejectionReasonMeta,
          rejectionReason.isAcceptableOrUnknown(
              data['rejection_reason']!, _rejectionReasonMeta));
    }
    if (data.containsKey('interview_scheduled_at')) {
      context.handle(
          _interviewScheduledAtMeta,
          interviewScheduledAt.isAcceptableOrUnknown(
              data['interview_scheduled_at']!, _interviewScheduledAtMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('last_status_changed_at')) {
      context.handle(
          _lastStatusChangedAtMeta,
          lastStatusChangedAt.isAcceptableOrUnknown(
              data['last_status_changed_at']!, _lastStatusChangedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JobApplication map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JobApplication(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      jobId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}job_id']),
      applicantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}applicant_id']),
      resumeUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}resume_url']),
      coverLetter: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cover_letter']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      placementStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}placement_status'])!,
      rejectionReason: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}rejection_reason']),
      interviewScheduledAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}interview_scheduled_at']),
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
      lastStatusChangedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}last_status_changed_at']),
    );
  }

  @override
  $JobApplicationsTable createAlias(String alias) {
    return $JobApplicationsTable(attachedDatabase, alias);
  }
}

class JobApplication extends DataClass implements Insertable<JobApplication> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? jobId;
  final String? applicantId;
  final String? resumeUrl;
  final String? coverLetter;
  final String status;
  final String placementStatus;
  final String? rejectionReason;
  final DateTime? interviewScheduledAt;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastStatusChangedAt;
  const JobApplication(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.jobId,
      this.applicantId,
      this.resumeUrl,
      this.coverLetter,
      required this.status,
      required this.placementStatus,
      this.rejectionReason,
      this.interviewScheduledAt,
      this.tenantId,
      this.createdAt,
      this.updatedAt,
      this.lastStatusChangedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || jobId != null) {
      map['job_id'] = Variable<String>(jobId);
    }
    if (!nullToAbsent || applicantId != null) {
      map['applicant_id'] = Variable<String>(applicantId);
    }
    if (!nullToAbsent || resumeUrl != null) {
      map['resume_url'] = Variable<String>(resumeUrl);
    }
    if (!nullToAbsent || coverLetter != null) {
      map['cover_letter'] = Variable<String>(coverLetter);
    }
    map['status'] = Variable<String>(status);
    map['placement_status'] = Variable<String>(placementStatus);
    if (!nullToAbsent || rejectionReason != null) {
      map['rejection_reason'] = Variable<String>(rejectionReason);
    }
    if (!nullToAbsent || interviewScheduledAt != null) {
      map['interview_scheduled_at'] = Variable<DateTime>(interviewScheduledAt);
    }
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    if (!nullToAbsent || lastStatusChangedAt != null) {
      map['last_status_changed_at'] = Variable<DateTime>(lastStatusChangedAt);
    }
    return map;
  }

  JobApplicationsCompanion toCompanion(bool nullToAbsent) {
    return JobApplicationsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      jobId:
          jobId == null && nullToAbsent ? const Value.absent() : Value(jobId),
      applicantId: applicantId == null && nullToAbsent
          ? const Value.absent()
          : Value(applicantId),
      resumeUrl: resumeUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(resumeUrl),
      coverLetter: coverLetter == null && nullToAbsent
          ? const Value.absent()
          : Value(coverLetter),
      status: Value(status),
      placementStatus: Value(placementStatus),
      rejectionReason: rejectionReason == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectionReason),
      interviewScheduledAt: interviewScheduledAt == null && nullToAbsent
          ? const Value.absent()
          : Value(interviewScheduledAt),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      lastStatusChangedAt: lastStatusChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastStatusChangedAt),
    );
  }

  factory JobApplication.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JobApplication(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      jobId: serializer.fromJson<String?>(json['jobId']),
      applicantId: serializer.fromJson<String?>(json['applicantId']),
      resumeUrl: serializer.fromJson<String?>(json['resumeUrl']),
      coverLetter: serializer.fromJson<String?>(json['coverLetter']),
      status: serializer.fromJson<String>(json['status']),
      placementStatus: serializer.fromJson<String>(json['placementStatus']),
      rejectionReason: serializer.fromJson<String?>(json['rejectionReason']),
      interviewScheduledAt:
          serializer.fromJson<DateTime?>(json['interviewScheduledAt']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      lastStatusChangedAt:
          serializer.fromJson<DateTime?>(json['lastStatusChangedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'jobId': serializer.toJson<String?>(jobId),
      'applicantId': serializer.toJson<String?>(applicantId),
      'resumeUrl': serializer.toJson<String?>(resumeUrl),
      'coverLetter': serializer.toJson<String?>(coverLetter),
      'status': serializer.toJson<String>(status),
      'placementStatus': serializer.toJson<String>(placementStatus),
      'rejectionReason': serializer.toJson<String?>(rejectionReason),
      'interviewScheduledAt':
          serializer.toJson<DateTime?>(interviewScheduledAt),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'lastStatusChangedAt': serializer.toJson<DateTime?>(lastStatusChangedAt),
    };
  }

  JobApplication copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> jobId = const Value.absent(),
          Value<String?> applicantId = const Value.absent(),
          Value<String?> resumeUrl = const Value.absent(),
          Value<String?> coverLetter = const Value.absent(),
          String? status,
          String? placementStatus,
          Value<String?> rejectionReason = const Value.absent(),
          Value<DateTime?> interviewScheduledAt = const Value.absent(),
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent(),
          Value<DateTime?> lastStatusChangedAt = const Value.absent()}) =>
      JobApplication(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        jobId: jobId.present ? jobId.value : this.jobId,
        applicantId: applicantId.present ? applicantId.value : this.applicantId,
        resumeUrl: resumeUrl.present ? resumeUrl.value : this.resumeUrl,
        coverLetter: coverLetter.present ? coverLetter.value : this.coverLetter,
        status: status ?? this.status,
        placementStatus: placementStatus ?? this.placementStatus,
        rejectionReason: rejectionReason.present
            ? rejectionReason.value
            : this.rejectionReason,
        interviewScheduledAt: interviewScheduledAt.present
            ? interviewScheduledAt.value
            : this.interviewScheduledAt,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
        lastStatusChangedAt: lastStatusChangedAt.present
            ? lastStatusChangedAt.value
            : this.lastStatusChangedAt,
      );
  JobApplication copyWithCompanion(JobApplicationsCompanion data) {
    return JobApplication(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      jobId: data.jobId.present ? data.jobId.value : this.jobId,
      applicantId:
          data.applicantId.present ? data.applicantId.value : this.applicantId,
      resumeUrl: data.resumeUrl.present ? data.resumeUrl.value : this.resumeUrl,
      coverLetter:
          data.coverLetter.present ? data.coverLetter.value : this.coverLetter,
      status: data.status.present ? data.status.value : this.status,
      placementStatus: data.placementStatus.present
          ? data.placementStatus.value
          : this.placementStatus,
      rejectionReason: data.rejectionReason.present
          ? data.rejectionReason.value
          : this.rejectionReason,
      interviewScheduledAt: data.interviewScheduledAt.present
          ? data.interviewScheduledAt.value
          : this.interviewScheduledAt,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastStatusChangedAt: data.lastStatusChangedAt.present
          ? data.lastStatusChangedAt.value
          : this.lastStatusChangedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JobApplication(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('applicantId: $applicantId, ')
          ..write('resumeUrl: $resumeUrl, ')
          ..write('coverLetter: $coverLetter, ')
          ..write('status: $status, ')
          ..write('placementStatus: $placementStatus, ')
          ..write('rejectionReason: $rejectionReason, ')
          ..write('interviewScheduledAt: $interviewScheduledAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastStatusChangedAt: $lastStatusChangedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      jobId,
      applicantId,
      resumeUrl,
      coverLetter,
      status,
      placementStatus,
      rejectionReason,
      interviewScheduledAt,
      tenantId,
      createdAt,
      updatedAt,
      lastStatusChangedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JobApplication &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.jobId == this.jobId &&
          other.applicantId == this.applicantId &&
          other.resumeUrl == this.resumeUrl &&
          other.coverLetter == this.coverLetter &&
          other.status == this.status &&
          other.placementStatus == this.placementStatus &&
          other.rejectionReason == this.rejectionReason &&
          other.interviewScheduledAt == this.interviewScheduledAt &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastStatusChangedAt == this.lastStatusChangedAt);
}

class JobApplicationsCompanion extends UpdateCompanion<JobApplication> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> jobId;
  final Value<String?> applicantId;
  final Value<String?> resumeUrl;
  final Value<String?> coverLetter;
  final Value<String> status;
  final Value<String> placementStatus;
  final Value<String?> rejectionReason;
  final Value<DateTime?> interviewScheduledAt;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<DateTime?> lastStatusChangedAt;
  final Value<int> rowid;
  const JobApplicationsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.jobId = const Value.absent(),
    this.applicantId = const Value.absent(),
    this.resumeUrl = const Value.absent(),
    this.coverLetter = const Value.absent(),
    this.status = const Value.absent(),
    this.placementStatus = const Value.absent(),
    this.rejectionReason = const Value.absent(),
    this.interviewScheduledAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastStatusChangedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JobApplicationsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.jobId = const Value.absent(),
    this.applicantId = const Value.absent(),
    this.resumeUrl = const Value.absent(),
    this.coverLetter = const Value.absent(),
    this.status = const Value.absent(),
    this.placementStatus = const Value.absent(),
    this.rejectionReason = const Value.absent(),
    this.interviewScheduledAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastStatusChangedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<JobApplication> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? jobId,
    Expression<String>? applicantId,
    Expression<String>? resumeUrl,
    Expression<String>? coverLetter,
    Expression<String>? status,
    Expression<String>? placementStatus,
    Expression<String>? rejectionReason,
    Expression<DateTime>? interviewScheduledAt,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? lastStatusChangedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (jobId != null) 'job_id': jobId,
      if (applicantId != null) 'applicant_id': applicantId,
      if (resumeUrl != null) 'resume_url': resumeUrl,
      if (coverLetter != null) 'cover_letter': coverLetter,
      if (status != null) 'status': status,
      if (placementStatus != null) 'placement_status': placementStatus,
      if (rejectionReason != null) 'rejection_reason': rejectionReason,
      if (interviewScheduledAt != null)
        'interview_scheduled_at': interviewScheduledAt,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastStatusChangedAt != null)
        'last_status_changed_at': lastStatusChangedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JobApplicationsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? jobId,
      Value<String?>? applicantId,
      Value<String?>? resumeUrl,
      Value<String?>? coverLetter,
      Value<String>? status,
      Value<String>? placementStatus,
      Value<String?>? rejectionReason,
      Value<DateTime?>? interviewScheduledAt,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<DateTime?>? lastStatusChangedAt,
      Value<int>? rowid}) {
    return JobApplicationsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      applicantId: applicantId ?? this.applicantId,
      resumeUrl: resumeUrl ?? this.resumeUrl,
      coverLetter: coverLetter ?? this.coverLetter,
      status: status ?? this.status,
      placementStatus: placementStatus ?? this.placementStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      interviewScheduledAt: interviewScheduledAt ?? this.interviewScheduledAt,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastStatusChangedAt: lastStatusChangedAt ?? this.lastStatusChangedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (jobId.present) {
      map['job_id'] = Variable<String>(jobId.value);
    }
    if (applicantId.present) {
      map['applicant_id'] = Variable<String>(applicantId.value);
    }
    if (resumeUrl.present) {
      map['resume_url'] = Variable<String>(resumeUrl.value);
    }
    if (coverLetter.present) {
      map['cover_letter'] = Variable<String>(coverLetter.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (placementStatus.present) {
      map['placement_status'] = Variable<String>(placementStatus.value);
    }
    if (rejectionReason.present) {
      map['rejection_reason'] = Variable<String>(rejectionReason.value);
    }
    if (interviewScheduledAt.present) {
      map['interview_scheduled_at'] =
          Variable<DateTime>(interviewScheduledAt.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastStatusChangedAt.present) {
      map['last_status_changed_at'] =
          Variable<DateTime>(lastStatusChangedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobApplicationsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('jobId: $jobId, ')
          ..write('applicantId: $applicantId, ')
          ..write('resumeUrl: $resumeUrl, ')
          ..write('coverLetter: $coverLetter, ')
          ..write('status: $status, ')
          ..write('placementStatus: $placementStatus, ')
          ..write('rejectionReason: $rejectionReason, ')
          ..write('interviewScheduledAt: $interviewScheduledAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastStatusChangedAt: $lastStatusChangedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EventsTable extends Events with TableInfo<$EventsTable, Event> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _startDateMeta =
      const VerificationMeta('startDate');
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
      'start_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _endDateMeta =
      const VerificationMeta('endDate');
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
      'end_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _venueMeta = const VerificationMeta('venue');
  @override
  late final GeneratedColumn<String> venue = GeneratedColumn<String>(
      'venue', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isVirtualMeta =
      const VerificationMeta('isVirtual');
  @override
  late final GeneratedColumn<bool> isVirtual = GeneratedColumn<bool>(
      'is_virtual', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_virtual" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _virtualLinkMeta =
      const VerificationMeta('virtualLink');
  @override
  late final GeneratedColumn<String> virtualLink = GeneratedColumn<String>(
      'virtual_link', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _organizerIdMeta =
      const VerificationMeta('organizerId');
  @override
  late final GeneratedColumn<String> organizerId = GeneratedColumn<String>(
      'organizer_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _featuredImageUrlMeta =
      const VerificationMeta('featuredImageUrl');
  @override
  late final GeneratedColumn<String> featuredImageUrl = GeneratedColumn<String>(
      'featured_image_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isFeaturedMeta =
      const VerificationMeta('isFeatured');
  @override
  late final GeneratedColumn<bool> isFeatured = GeneratedColumn<bool>(
      'is_featured', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_featured" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('General'));
  static const VerificationMeta _maxAttendeesMeta =
      const VerificationMeta('maxAttendees');
  @override
  late final GeneratedColumn<int> maxAttendees = GeneratedColumn<int>(
      'max_attendees', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _isPublishedMeta =
      const VerificationMeta('isPublished');
  @override
  late final GeneratedColumn<bool> isPublished = GeneratedColumn<bool>(
      'is_published', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_published" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _slugMeta = const VerificationMeta('slug');
  @override
  late final GeneratedColumn<String> slug = GeneratedColumn<String>(
      'slug', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _eventTypeMeta =
      const VerificationMeta('eventType');
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
      'event_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('networking'));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        title,
        description,
        startDate,
        endDate,
        venue,
        isVirtual,
        virtualLink,
        organizerId,
        featuredImageUrl,
        isFeatured,
        category,
        maxAttendees,
        isPublished,
        slug,
        eventType,
        tenantId,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(Insertable<Event> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('start_date')) {
      context.handle(_startDateMeta,
          startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta));
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(_endDateMeta,
          endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta));
    } else if (isInserting) {
      context.missing(_endDateMeta);
    }
    if (data.containsKey('venue')) {
      context.handle(
          _venueMeta, venue.isAcceptableOrUnknown(data['venue']!, _venueMeta));
    }
    if (data.containsKey('is_virtual')) {
      context.handle(_isVirtualMeta,
          isVirtual.isAcceptableOrUnknown(data['is_virtual']!, _isVirtualMeta));
    }
    if (data.containsKey('virtual_link')) {
      context.handle(
          _virtualLinkMeta,
          virtualLink.isAcceptableOrUnknown(
              data['virtual_link']!, _virtualLinkMeta));
    }
    if (data.containsKey('organizer_id')) {
      context.handle(
          _organizerIdMeta,
          organizerId.isAcceptableOrUnknown(
              data['organizer_id']!, _organizerIdMeta));
    }
    if (data.containsKey('featured_image_url')) {
      context.handle(
          _featuredImageUrlMeta,
          featuredImageUrl.isAcceptableOrUnknown(
              data['featured_image_url']!, _featuredImageUrlMeta));
    }
    if (data.containsKey('is_featured')) {
      context.handle(
          _isFeaturedMeta,
          isFeatured.isAcceptableOrUnknown(
              data['is_featured']!, _isFeaturedMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('max_attendees')) {
      context.handle(
          _maxAttendeesMeta,
          maxAttendees.isAcceptableOrUnknown(
              data['max_attendees']!, _maxAttendeesMeta));
    }
    if (data.containsKey('is_published')) {
      context.handle(
          _isPublishedMeta,
          isPublished.isAcceptableOrUnknown(
              data['is_published']!, _isPublishedMeta));
    }
    if (data.containsKey('slug')) {
      context.handle(
          _slugMeta, slug.isAcceptableOrUnknown(data['slug']!, _slugMeta));
    }
    if (data.containsKey('event_type')) {
      context.handle(_eventTypeMeta,
          eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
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
  Event map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Event(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      startDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}start_date'])!,
      endDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}end_date'])!,
      venue: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}venue']),
      isVirtual: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_virtual'])!,
      virtualLink: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}virtual_link']),
      organizerId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}organizer_id']),
      featuredImageUrl: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}featured_image_url']),
      isFeatured: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_featured'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      maxAttendees: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}max_attendees']),
      isPublished: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_published'])!,
      slug: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}slug']),
      eventType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}event_type'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }
}

class Event extends DataClass implements Insertable<Event> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String title;
  final String? description;
  final DateTime startDate;
  final DateTime endDate;
  final String? venue;
  final bool isVirtual;
  final String? virtualLink;
  final String? organizerId;
  final String? featuredImageUrl;
  final bool isFeatured;
  final String category;
  final int? maxAttendees;
  final bool isPublished;
  final String? slug;
  final String eventType;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Event(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.title,
      this.description,
      required this.startDate,
      required this.endDate,
      this.venue,
      required this.isVirtual,
      this.virtualLink,
      this.organizerId,
      this.featuredImageUrl,
      required this.isFeatured,
      required this.category,
      this.maxAttendees,
      required this.isPublished,
      this.slug,
      required this.eventType,
      this.tenantId,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['start_date'] = Variable<DateTime>(startDate);
    map['end_date'] = Variable<DateTime>(endDate);
    if (!nullToAbsent || venue != null) {
      map['venue'] = Variable<String>(venue);
    }
    map['is_virtual'] = Variable<bool>(isVirtual);
    if (!nullToAbsent || virtualLink != null) {
      map['virtual_link'] = Variable<String>(virtualLink);
    }
    if (!nullToAbsent || organizerId != null) {
      map['organizer_id'] = Variable<String>(organizerId);
    }
    if (!nullToAbsent || featuredImageUrl != null) {
      map['featured_image_url'] = Variable<String>(featuredImageUrl);
    }
    map['is_featured'] = Variable<bool>(isFeatured);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || maxAttendees != null) {
      map['max_attendees'] = Variable<int>(maxAttendees);
    }
    map['is_published'] = Variable<bool>(isPublished);
    if (!nullToAbsent || slug != null) {
      map['slug'] = Variable<String>(slug);
    }
    map['event_type'] = Variable<String>(eventType);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EventsCompanion toCompanion(bool nullToAbsent) {
    return EventsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      startDate: Value(startDate),
      endDate: Value(endDate),
      venue:
          venue == null && nullToAbsent ? const Value.absent() : Value(venue),
      isVirtual: Value(isVirtual),
      virtualLink: virtualLink == null && nullToAbsent
          ? const Value.absent()
          : Value(virtualLink),
      organizerId: organizerId == null && nullToAbsent
          ? const Value.absent()
          : Value(organizerId),
      featuredImageUrl: featuredImageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(featuredImageUrl),
      isFeatured: Value(isFeatured),
      category: Value(category),
      maxAttendees: maxAttendees == null && nullToAbsent
          ? const Value.absent()
          : Value(maxAttendees),
      isPublished: Value(isPublished),
      slug: slug == null && nullToAbsent ? const Value.absent() : Value(slug),
      eventType: Value(eventType),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Event.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Event(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      startDate: serializer.fromJson<DateTime>(json['startDate']),
      endDate: serializer.fromJson<DateTime>(json['endDate']),
      venue: serializer.fromJson<String?>(json['venue']),
      isVirtual: serializer.fromJson<bool>(json['isVirtual']),
      virtualLink: serializer.fromJson<String?>(json['virtualLink']),
      organizerId: serializer.fromJson<String?>(json['organizerId']),
      featuredImageUrl: serializer.fromJson<String?>(json['featuredImageUrl']),
      isFeatured: serializer.fromJson<bool>(json['isFeatured']),
      category: serializer.fromJson<String>(json['category']),
      maxAttendees: serializer.fromJson<int?>(json['maxAttendees']),
      isPublished: serializer.fromJson<bool>(json['isPublished']),
      slug: serializer.fromJson<String?>(json['slug']),
      eventType: serializer.fromJson<String>(json['eventType']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'startDate': serializer.toJson<DateTime>(startDate),
      'endDate': serializer.toJson<DateTime>(endDate),
      'venue': serializer.toJson<String?>(venue),
      'isVirtual': serializer.toJson<bool>(isVirtual),
      'virtualLink': serializer.toJson<String?>(virtualLink),
      'organizerId': serializer.toJson<String?>(organizerId),
      'featuredImageUrl': serializer.toJson<String?>(featuredImageUrl),
      'isFeatured': serializer.toJson<bool>(isFeatured),
      'category': serializer.toJson<String>(category),
      'maxAttendees': serializer.toJson<int?>(maxAttendees),
      'isPublished': serializer.toJson<bool>(isPublished),
      'slug': serializer.toJson<String?>(slug),
      'eventType': serializer.toJson<String>(eventType),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Event copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? title,
          Value<String?> description = const Value.absent(),
          DateTime? startDate,
          DateTime? endDate,
          Value<String?> venue = const Value.absent(),
          bool? isVirtual,
          Value<String?> virtualLink = const Value.absent(),
          Value<String?> organizerId = const Value.absent(),
          Value<String?> featuredImageUrl = const Value.absent(),
          bool? isFeatured,
          String? category,
          Value<int?> maxAttendees = const Value.absent(),
          bool? isPublished,
          Value<String?> slug = const Value.absent(),
          String? eventType,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Event(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        title: title ?? this.title,
        description: description.present ? description.value : this.description,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        venue: venue.present ? venue.value : this.venue,
        isVirtual: isVirtual ?? this.isVirtual,
        virtualLink: virtualLink.present ? virtualLink.value : this.virtualLink,
        organizerId: organizerId.present ? organizerId.value : this.organizerId,
        featuredImageUrl: featuredImageUrl.present
            ? featuredImageUrl.value
            : this.featuredImageUrl,
        isFeatured: isFeatured ?? this.isFeatured,
        category: category ?? this.category,
        maxAttendees:
            maxAttendees.present ? maxAttendees.value : this.maxAttendees,
        isPublished: isPublished ?? this.isPublished,
        slug: slug.present ? slug.value : this.slug,
        eventType: eventType ?? this.eventType,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Event copyWithCompanion(EventsCompanion data) {
    return Event(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      venue: data.venue.present ? data.venue.value : this.venue,
      isVirtual: data.isVirtual.present ? data.isVirtual.value : this.isVirtual,
      virtualLink:
          data.virtualLink.present ? data.virtualLink.value : this.virtualLink,
      organizerId:
          data.organizerId.present ? data.organizerId.value : this.organizerId,
      featuredImageUrl: data.featuredImageUrl.present
          ? data.featuredImageUrl.value
          : this.featuredImageUrl,
      isFeatured:
          data.isFeatured.present ? data.isFeatured.value : this.isFeatured,
      category: data.category.present ? data.category.value : this.category,
      maxAttendees: data.maxAttendees.present
          ? data.maxAttendees.value
          : this.maxAttendees,
      isPublished:
          data.isPublished.present ? data.isPublished.value : this.isPublished,
      slug: data.slug.present ? data.slug.value : this.slug,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Event(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('venue: $venue, ')
          ..write('isVirtual: $isVirtual, ')
          ..write('virtualLink: $virtualLink, ')
          ..write('organizerId: $organizerId, ')
          ..write('featuredImageUrl: $featuredImageUrl, ')
          ..write('isFeatured: $isFeatured, ')
          ..write('category: $category, ')
          ..write('maxAttendees: $maxAttendees, ')
          ..write('isPublished: $isPublished, ')
          ..write('slug: $slug, ')
          ..write('eventType: $eventType, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        version,
        syncStatus,
        deletedAt,
        id,
        title,
        description,
        startDate,
        endDate,
        venue,
        isVirtual,
        virtualLink,
        organizerId,
        featuredImageUrl,
        isFeatured,
        category,
        maxAttendees,
        isPublished,
        slug,
        eventType,
        tenantId,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Event &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.venue == this.venue &&
          other.isVirtual == this.isVirtual &&
          other.virtualLink == this.virtualLink &&
          other.organizerId == this.organizerId &&
          other.featuredImageUrl == this.featuredImageUrl &&
          other.isFeatured == this.isFeatured &&
          other.category == this.category &&
          other.maxAttendees == this.maxAttendees &&
          other.isPublished == this.isPublished &&
          other.slug == this.slug &&
          other.eventType == this.eventType &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class EventsCompanion extends UpdateCompanion<Event> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> title;
  final Value<String?> description;
  final Value<DateTime> startDate;
  final Value<DateTime> endDate;
  final Value<String?> venue;
  final Value<bool> isVirtual;
  final Value<String?> virtualLink;
  final Value<String?> organizerId;
  final Value<String?> featuredImageUrl;
  final Value<bool> isFeatured;
  final Value<String> category;
  final Value<int?> maxAttendees;
  final Value<bool> isPublished;
  final Value<String?> slug;
  final Value<String> eventType;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const EventsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.venue = const Value.absent(),
    this.isVirtual = const Value.absent(),
    this.virtualLink = const Value.absent(),
    this.organizerId = const Value.absent(),
    this.featuredImageUrl = const Value.absent(),
    this.isFeatured = const Value.absent(),
    this.category = const Value.absent(),
    this.maxAttendees = const Value.absent(),
    this.isPublished = const Value.absent(),
    this.slug = const Value.absent(),
    this.eventType = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EventsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String title,
    this.description = const Value.absent(),
    required DateTime startDate,
    required DateTime endDate,
    this.venue = const Value.absent(),
    this.isVirtual = const Value.absent(),
    this.virtualLink = const Value.absent(),
    this.organizerId = const Value.absent(),
    this.featuredImageUrl = const Value.absent(),
    this.isFeatured = const Value.absent(),
    this.category = const Value.absent(),
    this.maxAttendees = const Value.absent(),
    this.isPublished = const Value.absent(),
    this.slug = const Value.absent(),
    this.eventType = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        title = Value(title),
        startDate = Value(startDate),
        endDate = Value(endDate);
  static Insertable<Event> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<String>? venue,
    Expression<bool>? isVirtual,
    Expression<String>? virtualLink,
    Expression<String>? organizerId,
    Expression<String>? featuredImageUrl,
    Expression<bool>? isFeatured,
    Expression<String>? category,
    Expression<int>? maxAttendees,
    Expression<bool>? isPublished,
    Expression<String>? slug,
    Expression<String>? eventType,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (venue != null) 'venue': venue,
      if (isVirtual != null) 'is_virtual': isVirtual,
      if (virtualLink != null) 'virtual_link': virtualLink,
      if (organizerId != null) 'organizer_id': organizerId,
      if (featuredImageUrl != null) 'featured_image_url': featuredImageUrl,
      if (isFeatured != null) 'is_featured': isFeatured,
      if (category != null) 'category': category,
      if (maxAttendees != null) 'max_attendees': maxAttendees,
      if (isPublished != null) 'is_published': isPublished,
      if (slug != null) 'slug': slug,
      if (eventType != null) 'event_type': eventType,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EventsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? title,
      Value<String?>? description,
      Value<DateTime>? startDate,
      Value<DateTime>? endDate,
      Value<String?>? venue,
      Value<bool>? isVirtual,
      Value<String?>? virtualLink,
      Value<String?>? organizerId,
      Value<String?>? featuredImageUrl,
      Value<bool>? isFeatured,
      Value<String>? category,
      Value<int?>? maxAttendees,
      Value<bool>? isPublished,
      Value<String?>? slug,
      Value<String>? eventType,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return EventsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      venue: venue ?? this.venue,
      isVirtual: isVirtual ?? this.isVirtual,
      virtualLink: virtualLink ?? this.virtualLink,
      organizerId: organizerId ?? this.organizerId,
      featuredImageUrl: featuredImageUrl ?? this.featuredImageUrl,
      isFeatured: isFeatured ?? this.isFeatured,
      category: category ?? this.category,
      maxAttendees: maxAttendees ?? this.maxAttendees,
      isPublished: isPublished ?? this.isPublished,
      slug: slug ?? this.slug,
      eventType: eventType ?? this.eventType,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (venue.present) {
      map['venue'] = Variable<String>(venue.value);
    }
    if (isVirtual.present) {
      map['is_virtual'] = Variable<bool>(isVirtual.value);
    }
    if (virtualLink.present) {
      map['virtual_link'] = Variable<String>(virtualLink.value);
    }
    if (organizerId.present) {
      map['organizer_id'] = Variable<String>(organizerId.value);
    }
    if (featuredImageUrl.present) {
      map['featured_image_url'] = Variable<String>(featuredImageUrl.value);
    }
    if (isFeatured.present) {
      map['is_featured'] = Variable<bool>(isFeatured.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (maxAttendees.present) {
      map['max_attendees'] = Variable<int>(maxAttendees.value);
    }
    if (isPublished.present) {
      map['is_published'] = Variable<bool>(isPublished.value);
    }
    if (slug.present) {
      map['slug'] = Variable<String>(slug.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('EventsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('venue: $venue, ')
          ..write('isVirtual: $isVirtual, ')
          ..write('virtualLink: $virtualLink, ')
          ..write('organizerId: $organizerId, ')
          ..write('featuredImageUrl: $featuredImageUrl, ')
          ..write('isFeatured: $isFeatured, ')
          ..write('category: $category, ')
          ..write('maxAttendees: $maxAttendees, ')
          ..write('isPublished: $isPublished, ')
          ..write('slug: $slug, ')
          ..write('eventType: $eventType, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroupsTable extends Groups with TableInfo<$GroupsTable, Group> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdByMeta =
      const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
      'created_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isPrivateMeta =
      const VerificationMeta('isPrivate');
  @override
  late final GeneratedColumn<bool> isPrivate = GeneratedColumn<bool>(
      'is_private', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_private" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _groupAvatarUrlMeta =
      const VerificationMeta('groupAvatarUrl');
  @override
  late final GeneratedColumn<String> groupAvatarUrl = GeneratedColumn<String>(
      'group_avatar_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isApprovedMeta =
      const VerificationMeta('isApproved');
  @override
  late final GeneratedColumn<bool> isApproved = GeneratedColumn<bool>(
      'is_approved', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_approved" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _approvalStatusMeta =
      const VerificationMeta('approvalStatus');
  @override
  late final GeneratedColumn<String> approvalStatus = GeneratedColumn<String>(
      'approval_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        name,
        description,
        createdBy,
        isPrivate,
        groupAvatarUrl,
        isApproved,
        approvalStatus,
        tenantId,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'groups';
  @override
  VerificationContext validateIntegrity(Insertable<Group> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('created_by')) {
      context.handle(_createdByMeta,
          createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta));
    }
    if (data.containsKey('is_private')) {
      context.handle(_isPrivateMeta,
          isPrivate.isAcceptableOrUnknown(data['is_private']!, _isPrivateMeta));
    }
    if (data.containsKey('group_avatar_url')) {
      context.handle(
          _groupAvatarUrlMeta,
          groupAvatarUrl.isAcceptableOrUnknown(
              data['group_avatar_url']!, _groupAvatarUrlMeta));
    }
    if (data.containsKey('is_approved')) {
      context.handle(
          _isApprovedMeta,
          isApproved.isAcceptableOrUnknown(
              data['is_approved']!, _isApprovedMeta));
    }
    if (data.containsKey('approval_status')) {
      context.handle(
          _approvalStatusMeta,
          approvalStatus.isAcceptableOrUnknown(
              data['approval_status']!, _approvalStatusMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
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
  Group map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Group(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      createdBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_by']),
      isPrivate: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_private'])!,
      groupAvatarUrl: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}group_avatar_url']),
      isApproved: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_approved'])!,
      approvalStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}approval_status'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $GroupsTable createAlias(String alias) {
    return $GroupsTable(attachedDatabase, alias);
  }
}

class Group extends DataClass implements Insertable<Group> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String name;
  final String? description;
  final String? createdBy;
  final bool isPrivate;
  final String? groupAvatarUrl;
  final bool isApproved;
  final String approvalStatus;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Group(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.name,
      this.description,
      this.createdBy,
      required this.isPrivate,
      this.groupAvatarUrl,
      required this.isApproved,
      required this.approvalStatus,
      this.tenantId,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    map['is_private'] = Variable<bool>(isPrivate);
    if (!nullToAbsent || groupAvatarUrl != null) {
      map['group_avatar_url'] = Variable<String>(groupAvatarUrl);
    }
    map['is_approved'] = Variable<bool>(isApproved);
    map['approval_status'] = Variable<String>(approvalStatus);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  GroupsCompanion toCompanion(bool nullToAbsent) {
    return GroupsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      isPrivate: Value(isPrivate),
      groupAvatarUrl: groupAvatarUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(groupAvatarUrl),
      isApproved: Value(isApproved),
      approvalStatus: Value(approvalStatus),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Group.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Group(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      isPrivate: serializer.fromJson<bool>(json['isPrivate']),
      groupAvatarUrl: serializer.fromJson<String?>(json['groupAvatarUrl']),
      isApproved: serializer.fromJson<bool>(json['isApproved']),
      approvalStatus: serializer.fromJson<String>(json['approvalStatus']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'createdBy': serializer.toJson<String?>(createdBy),
      'isPrivate': serializer.toJson<bool>(isPrivate),
      'groupAvatarUrl': serializer.toJson<String?>(groupAvatarUrl),
      'isApproved': serializer.toJson<bool>(isApproved),
      'approvalStatus': serializer.toJson<String>(approvalStatus),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Group copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? name,
          Value<String?> description = const Value.absent(),
          Value<String?> createdBy = const Value.absent(),
          bool? isPrivate,
          Value<String?> groupAvatarUrl = const Value.absent(),
          bool? isApproved,
          String? approvalStatus,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Group(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        name: name ?? this.name,
        description: description.present ? description.value : this.description,
        createdBy: createdBy.present ? createdBy.value : this.createdBy,
        isPrivate: isPrivate ?? this.isPrivate,
        groupAvatarUrl:
            groupAvatarUrl.present ? groupAvatarUrl.value : this.groupAvatarUrl,
        isApproved: isApproved ?? this.isApproved,
        approvalStatus: approvalStatus ?? this.approvalStatus,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Group copyWithCompanion(GroupsCompanion data) {
    return Group(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description:
          data.description.present ? data.description.value : this.description,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      isPrivate: data.isPrivate.present ? data.isPrivate.value : this.isPrivate,
      groupAvatarUrl: data.groupAvatarUrl.present
          ? data.groupAvatarUrl.value
          : this.groupAvatarUrl,
      isApproved:
          data.isApproved.present ? data.isApproved.value : this.isApproved,
      approvalStatus: data.approvalStatus.present
          ? data.approvalStatus.value
          : this.approvalStatus,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Group(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('groupAvatarUrl: $groupAvatarUrl, ')
          ..write('isApproved: $isApproved, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      name,
      description,
      createdBy,
      isPrivate,
      groupAvatarUrl,
      isApproved,
      approvalStatus,
      tenantId,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Group &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.createdBy == this.createdBy &&
          other.isPrivate == this.isPrivate &&
          other.groupAvatarUrl == this.groupAvatarUrl &&
          other.isApproved == this.isApproved &&
          other.approvalStatus == this.approvalStatus &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class GroupsCompanion extends UpdateCompanion<Group> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> name;
  final Value<String?> description;
  final Value<String?> createdBy;
  final Value<bool> isPrivate;
  final Value<String?> groupAvatarUrl;
  final Value<bool> isApproved;
  final Value<String> approvalStatus;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const GroupsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.groupAvatarUrl = const Value.absent(),
    this.isApproved = const Value.absent(),
    this.approvalStatus = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String name,
    this.description = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPrivate = const Value.absent(),
    this.groupAvatarUrl = const Value.absent(),
    this.isApproved = const Value.absent(),
    this.approvalStatus = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name);
  static Insertable<Group> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? createdBy,
    Expression<bool>? isPrivate,
    Expression<String>? groupAvatarUrl,
    Expression<bool>? isApproved,
    Expression<String>? approvalStatus,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (createdBy != null) 'created_by': createdBy,
      if (isPrivate != null) 'is_private': isPrivate,
      if (groupAvatarUrl != null) 'group_avatar_url': groupAvatarUrl,
      if (isApproved != null) 'is_approved': isApproved,
      if (approvalStatus != null) 'approval_status': approvalStatus,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? name,
      Value<String?>? description,
      Value<String?>? createdBy,
      Value<bool>? isPrivate,
      Value<String?>? groupAvatarUrl,
      Value<bool>? isApproved,
      Value<String>? approvalStatus,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return GroupsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      isPrivate: isPrivate ?? this.isPrivate,
      groupAvatarUrl: groupAvatarUrl ?? this.groupAvatarUrl,
      isApproved: isApproved ?? this.isApproved,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (isPrivate.present) {
      map['is_private'] = Variable<bool>(isPrivate.value);
    }
    if (groupAvatarUrl.present) {
      map['group_avatar_url'] = Variable<String>(groupAvatarUrl.value);
    }
    if (isApproved.present) {
      map['is_approved'] = Variable<bool>(isApproved.value);
    }
    if (approvalStatus.present) {
      map['approval_status'] = Variable<String>(approvalStatus.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('GroupsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPrivate: $isPrivate, ')
          ..write('groupAvatarUrl: $groupAvatarUrl, ')
          ..write('isApproved: $isApproved, ')
          ..write('approvalStatus: $approvalStatus, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroupPostsTable extends GroupPosts
    with TableInfo<$GroupPostsTable, GroupPost> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupPostsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _groupIdMeta =
      const VerificationMeta('groupId');
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
      'group_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _authorIdMeta =
      const VerificationMeta('authorId');
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
      'author_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _authorNameMeta =
      const VerificationMeta('authorName');
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
      'author_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _authorAvatarUrlMeta =
      const VerificationMeta('authorAvatarUrl');
  @override
  late final GeneratedColumn<String> authorAvatarUrl = GeneratedColumn<String>(
      'author_avatar_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _parentPostIdMeta =
      const VerificationMeta('parentPostId');
  @override
  late final GeneratedColumn<String> parentPostId = GeneratedColumn<String>(
      'parent_post_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _contentMeta =
      const VerificationMeta('content');
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
      'content', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _visibilityMeta =
      const VerificationMeta('visibility');
  @override
  late final GeneratedColumn<String> visibility = GeneratedColumn<String>(
      'visibility', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('tenant'));
  static const VerificationMeta _isPinnedMeta =
      const VerificationMeta('isPinned');
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
      'is_pinned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_pinned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('published'));
  static const VerificationMeta _commentCountMeta =
      const VerificationMeta('commentCount');
  @override
  late final GeneratedColumn<int> commentCount = GeneratedColumn<int>(
      'comment_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _likeCountMeta =
      const VerificationMeta('likeCount');
  @override
  late final GeneratedColumn<int> likeCount = GeneratedColumn<int>(
      'like_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        groupId,
        authorId,
        authorName,
        authorAvatarUrl,
        parentPostId,
        title,
        content,
        visibility,
        isPinned,
        status,
        commentCount,
        likeCount,
        tenantId,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_posts';
  @override
  VerificationContext validateIntegrity(Insertable<GroupPost> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(_groupIdMeta,
          groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta));
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('author_id')) {
      context.handle(_authorIdMeta,
          authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta));
    }
    if (data.containsKey('author_name')) {
      context.handle(
          _authorNameMeta,
          authorName.isAcceptableOrUnknown(
              data['author_name']!, _authorNameMeta));
    }
    if (data.containsKey('author_avatar_url')) {
      context.handle(
          _authorAvatarUrlMeta,
          authorAvatarUrl.isAcceptableOrUnknown(
              data['author_avatar_url']!, _authorAvatarUrlMeta));
    }
    if (data.containsKey('parent_post_id')) {
      context.handle(
          _parentPostIdMeta,
          parentPostId.isAcceptableOrUnknown(
              data['parent_post_id']!, _parentPostIdMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(_contentMeta,
          content.isAcceptableOrUnknown(data['content']!, _contentMeta));
    }
    if (data.containsKey('visibility')) {
      context.handle(
          _visibilityMeta,
          visibility.isAcceptableOrUnknown(
              data['visibility']!, _visibilityMeta));
    }
    if (data.containsKey('is_pinned')) {
      context.handle(_isPinnedMeta,
          isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('comment_count')) {
      context.handle(
          _commentCountMeta,
          commentCount.isAcceptableOrUnknown(
              data['comment_count']!, _commentCountMeta));
    }
    if (data.containsKey('like_count')) {
      context.handle(_likeCountMeta,
          likeCount.isAcceptableOrUnknown(data['like_count']!, _likeCountMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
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
  GroupPost map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupPost(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      groupId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}group_id'])!,
      authorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_id']),
      authorName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}author_name']),
      authorAvatarUrl: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}author_avatar_url']),
      parentPostId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}parent_post_id']),
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      content: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}content']),
      visibility: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}visibility'])!,
      isPinned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_pinned'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      commentCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}comment_count'])!,
      likeCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}like_count'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $GroupPostsTable createAlias(String alias) {
    return $GroupPostsTable(attachedDatabase, alias);
  }
}

class GroupPost extends DataClass implements Insertable<GroupPost> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String groupId;
  final String? authorId;
  final String? authorName;
  final String? authorAvatarUrl;
  final String? parentPostId;
  final String title;
  final String? content;
  final String visibility;
  final bool isPinned;
  final String status;
  final int commentCount;
  final int likeCount;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const GroupPost(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      required this.groupId,
      this.authorId,
      this.authorName,
      this.authorAvatarUrl,
      this.parentPostId,
      required this.title,
      this.content,
      required this.visibility,
      required this.isPinned,
      required this.status,
      required this.commentCount,
      required this.likeCount,
      this.tenantId,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    if (!nullToAbsent || authorId != null) {
      map['author_id'] = Variable<String>(authorId);
    }
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || authorAvatarUrl != null) {
      map['author_avatar_url'] = Variable<String>(authorAvatarUrl);
    }
    if (!nullToAbsent || parentPostId != null) {
      map['parent_post_id'] = Variable<String>(parentPostId);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || content != null) {
      map['content'] = Variable<String>(content);
    }
    map['visibility'] = Variable<String>(visibility);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['status'] = Variable<String>(status);
    map['comment_count'] = Variable<int>(commentCount);
    map['like_count'] = Variable<int>(likeCount);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  GroupPostsCompanion toCompanion(bool nullToAbsent) {
    return GroupPostsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      groupId: Value(groupId),
      authorId: authorId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorId),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      authorAvatarUrl: authorAvatarUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(authorAvatarUrl),
      parentPostId: parentPostId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentPostId),
      title: Value(title),
      content: content == null && nullToAbsent
          ? const Value.absent()
          : Value(content),
      visibility: Value(visibility),
      isPinned: Value(isPinned),
      status: Value(status),
      commentCount: Value(commentCount),
      likeCount: Value(likeCount),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory GroupPost.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupPost(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      authorId: serializer.fromJson<String?>(json['authorId']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      authorAvatarUrl: serializer.fromJson<String?>(json['authorAvatarUrl']),
      parentPostId: serializer.fromJson<String?>(json['parentPostId']),
      title: serializer.fromJson<String>(json['title']),
      content: serializer.fromJson<String?>(json['content']),
      visibility: serializer.fromJson<String>(json['visibility']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      status: serializer.fromJson<String>(json['status']),
      commentCount: serializer.fromJson<int>(json['commentCount']),
      likeCount: serializer.fromJson<int>(json['likeCount']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'authorId': serializer.toJson<String?>(authorId),
      'authorName': serializer.toJson<String?>(authorName),
      'authorAvatarUrl': serializer.toJson<String?>(authorAvatarUrl),
      'parentPostId': serializer.toJson<String?>(parentPostId),
      'title': serializer.toJson<String>(title),
      'content': serializer.toJson<String?>(content),
      'visibility': serializer.toJson<String>(visibility),
      'isPinned': serializer.toJson<bool>(isPinned),
      'status': serializer.toJson<String>(status),
      'commentCount': serializer.toJson<int>(commentCount),
      'likeCount': serializer.toJson<int>(likeCount),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  GroupPost copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          String? groupId,
          Value<String?> authorId = const Value.absent(),
          Value<String?> authorName = const Value.absent(),
          Value<String?> authorAvatarUrl = const Value.absent(),
          Value<String?> parentPostId = const Value.absent(),
          String? title,
          Value<String?> content = const Value.absent(),
          String? visibility,
          bool? isPinned,
          String? status,
          int? commentCount,
          int? likeCount,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      GroupPost(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        groupId: groupId ?? this.groupId,
        authorId: authorId.present ? authorId.value : this.authorId,
        authorName: authorName.present ? authorName.value : this.authorName,
        authorAvatarUrl: authorAvatarUrl.present
            ? authorAvatarUrl.value
            : this.authorAvatarUrl,
        parentPostId:
            parentPostId.present ? parentPostId.value : this.parentPostId,
        title: title ?? this.title,
        content: content.present ? content.value : this.content,
        visibility: visibility ?? this.visibility,
        isPinned: isPinned ?? this.isPinned,
        status: status ?? this.status,
        commentCount: commentCount ?? this.commentCount,
        likeCount: likeCount ?? this.likeCount,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  GroupPost copyWithCompanion(GroupPostsCompanion data) {
    return GroupPost(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      authorName:
          data.authorName.present ? data.authorName.value : this.authorName,
      authorAvatarUrl: data.authorAvatarUrl.present
          ? data.authorAvatarUrl.value
          : this.authorAvatarUrl,
      parentPostId: data.parentPostId.present
          ? data.parentPostId.value
          : this.parentPostId,
      title: data.title.present ? data.title.value : this.title,
      content: data.content.present ? data.content.value : this.content,
      visibility:
          data.visibility.present ? data.visibility.value : this.visibility,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      status: data.status.present ? data.status.value : this.status,
      commentCount: data.commentCount.present
          ? data.commentCount.value
          : this.commentCount,
      likeCount: data.likeCount.present ? data.likeCount.value : this.likeCount,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupPost(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('authorId: $authorId, ')
          ..write('authorName: $authorName, ')
          ..write('authorAvatarUrl: $authorAvatarUrl, ')
          ..write('parentPostId: $parentPostId, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('visibility: $visibility, ')
          ..write('isPinned: $isPinned, ')
          ..write('status: $status, ')
          ..write('commentCount: $commentCount, ')
          ..write('likeCount: $likeCount, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      groupId,
      authorId,
      authorName,
      authorAvatarUrl,
      parentPostId,
      title,
      content,
      visibility,
      isPinned,
      status,
      commentCount,
      likeCount,
      tenantId,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupPost &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.authorId == this.authorId &&
          other.authorName == this.authorName &&
          other.authorAvatarUrl == this.authorAvatarUrl &&
          other.parentPostId == this.parentPostId &&
          other.title == this.title &&
          other.content == this.content &&
          other.visibility == this.visibility &&
          other.isPinned == this.isPinned &&
          other.status == this.status &&
          other.commentCount == this.commentCount &&
          other.likeCount == this.likeCount &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class GroupPostsCompanion extends UpdateCompanion<GroupPost> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String> groupId;
  final Value<String?> authorId;
  final Value<String?> authorName;
  final Value<String?> authorAvatarUrl;
  final Value<String?> parentPostId;
  final Value<String> title;
  final Value<String?> content;
  final Value<String> visibility;
  final Value<bool> isPinned;
  final Value<String> status;
  final Value<int> commentCount;
  final Value<int> likeCount;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const GroupPostsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.authorId = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorAvatarUrl = const Value.absent(),
    this.parentPostId = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.visibility = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.status = const Value.absent(),
    this.commentCount = const Value.absent(),
    this.likeCount = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupPostsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    required String groupId,
    this.authorId = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorAvatarUrl = const Value.absent(),
    this.parentPostId = const Value.absent(),
    required String title,
    this.content = const Value.absent(),
    this.visibility = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.status = const Value.absent(),
    this.commentCount = const Value.absent(),
    this.likeCount = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        groupId = Value(groupId),
        title = Value(title);
  static Insertable<GroupPost> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? authorId,
    Expression<String>? authorName,
    Expression<String>? authorAvatarUrl,
    Expression<String>? parentPostId,
    Expression<String>? title,
    Expression<String>? content,
    Expression<String>? visibility,
    Expression<bool>? isPinned,
    Expression<String>? status,
    Expression<int>? commentCount,
    Expression<int>? likeCount,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (authorId != null) 'author_id': authorId,
      if (authorName != null) 'author_name': authorName,
      if (authorAvatarUrl != null) 'author_avatar_url': authorAvatarUrl,
      if (parentPostId != null) 'parent_post_id': parentPostId,
      if (title != null) 'title': title,
      if (content != null) 'content': content,
      if (visibility != null) 'visibility': visibility,
      if (isPinned != null) 'is_pinned': isPinned,
      if (status != null) 'status': status,
      if (commentCount != null) 'comment_count': commentCount,
      if (likeCount != null) 'like_count': likeCount,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupPostsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String>? groupId,
      Value<String?>? authorId,
      Value<String?>? authorName,
      Value<String?>? authorAvatarUrl,
      Value<String?>? parentPostId,
      Value<String>? title,
      Value<String?>? content,
      Value<String>? visibility,
      Value<bool>? isPinned,
      Value<String>? status,
      Value<int>? commentCount,
      Value<int>? likeCount,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return GroupPostsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
      parentPostId: parentPostId ?? this.parentPostId,
      title: title ?? this.title,
      content: content ?? this.content,
      visibility: visibility ?? this.visibility,
      isPinned: isPinned ?? this.isPinned,
      status: status ?? this.status,
      commentCount: commentCount ?? this.commentCount,
      likeCount: likeCount ?? this.likeCount,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (authorAvatarUrl.present) {
      map['author_avatar_url'] = Variable<String>(authorAvatarUrl.value);
    }
    if (parentPostId.present) {
      map['parent_post_id'] = Variable<String>(parentPostId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (visibility.present) {
      map['visibility'] = Variable<String>(visibility.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (commentCount.present) {
      map['comment_count'] = Variable<int>(commentCount.value);
    }
    if (likeCount.present) {
      map['like_count'] = Variable<int>(likeCount.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('GroupPostsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('authorId: $authorId, ')
          ..write('authorName: $authorName, ')
          ..write('authorAvatarUrl: $authorAvatarUrl, ')
          ..write('parentPostId: $parentPostId, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('visibility: $visibility, ')
          ..write('isPinned: $isPinned, ')
          ..write('status: $status, ')
          ..write('commentCount: $commentCount, ')
          ..write('likeCount: $likeCount, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConnectionsTable extends Connections
    with TableInfo<$ConnectionsTable, Connection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConnectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _requesterIdMeta =
      const VerificationMeta('requesterId');
  @override
  late final GeneratedColumn<String> requesterId = GeneratedColumn<String>(
      'requester_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _addresseeIdMeta =
      const VerificationMeta('addresseeId');
  @override
  late final GeneratedColumn<String> addresseeId = GeneratedColumn<String>(
      'addressee_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        requesterId,
        addresseeId,
        status,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'connections';
  @override
  VerificationContext validateIntegrity(Insertable<Connection> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('requester_id')) {
      context.handle(
          _requesterIdMeta,
          requesterId.isAcceptableOrUnknown(
              data['requester_id']!, _requesterIdMeta));
    }
    if (data.containsKey('addressee_id')) {
      context.handle(
          _addresseeIdMeta,
          addresseeId.isAcceptableOrUnknown(
              data['addressee_id']!, _addresseeIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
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
  Connection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Connection(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      requesterId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}requester_id']),
      addresseeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}addressee_id']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $ConnectionsTable createAlias(String alias) {
    return $ConnectionsTable(attachedDatabase, alias);
  }
}

class Connection extends DataClass implements Insertable<Connection> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? requesterId;
  final String? addresseeId;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Connection(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.requesterId,
      this.addresseeId,
      required this.status,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || requesterId != null) {
      map['requester_id'] = Variable<String>(requesterId);
    }
    if (!nullToAbsent || addresseeId != null) {
      map['addressee_id'] = Variable<String>(addresseeId);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  ConnectionsCompanion toCompanion(bool nullToAbsent) {
    return ConnectionsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      requesterId: requesterId == null && nullToAbsent
          ? const Value.absent()
          : Value(requesterId),
      addresseeId: addresseeId == null && nullToAbsent
          ? const Value.absent()
          : Value(addresseeId),
      status: Value(status),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Connection.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Connection(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      requesterId: serializer.fromJson<String?>(json['requesterId']),
      addresseeId: serializer.fromJson<String?>(json['addresseeId']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'requesterId': serializer.toJson<String?>(requesterId),
      'addresseeId': serializer.toJson<String?>(addresseeId),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Connection copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> requesterId = const Value.absent(),
          Value<String?> addresseeId = const Value.absent(),
          String? status,
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Connection(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        requesterId: requesterId.present ? requesterId.value : this.requesterId,
        addresseeId: addresseeId.present ? addresseeId.value : this.addresseeId,
        status: status ?? this.status,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Connection copyWithCompanion(ConnectionsCompanion data) {
    return Connection(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      requesterId:
          data.requesterId.present ? data.requesterId.value : this.requesterId,
      addresseeId:
          data.addresseeId.present ? data.addresseeId.value : this.addresseeId,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Connection(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('requesterId: $requesterId, ')
          ..write('addresseeId: $addresseeId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, syncStatus, deletedAt, id,
      requesterId, addresseeId, status, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Connection &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.requesterId == this.requesterId &&
          other.addresseeId == this.addresseeId &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ConnectionsCompanion extends UpdateCompanion<Connection> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> requesterId;
  final Value<String?> addresseeId;
  final Value<String> status;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const ConnectionsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.requesterId = const Value.absent(),
    this.addresseeId = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConnectionsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.requesterId = const Value.absent(),
    this.addresseeId = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Connection> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? requesterId,
    Expression<String>? addresseeId,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (requesterId != null) 'requester_id': requesterId,
      if (addresseeId != null) 'addressee_id': addresseeId,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConnectionsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? requesterId,
      Value<String?>? addresseeId,
      Value<String>? status,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return ConnectionsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      requesterId: requesterId ?? this.requesterId,
      addresseeId: addresseeId ?? this.addresseeId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (requesterId.present) {
      map['requester_id'] = Variable<String>(requesterId.value);
    }
    if (addresseeId.present) {
      map['addressee_id'] = Variable<String>(addresseeId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('ConnectionsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('requesterId: $requesterId, ')
          ..write('addresseeId: $addresseeId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DmMessagesTable extends DmMessages
    with TableInfo<$DmMessagesTable, DmMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DmMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _senderIdMeta =
      const VerificationMeta('senderId');
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
      'sender_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _recipientIdMeta =
      const VerificationMeta('recipientId');
  @override
  late final GeneratedColumn<String> recipientId = GeneratedColumn<String>(
      'recipient_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, true,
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
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        senderId,
        recipientId,
        body,
        isRead,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dm_messages';
  @override
  VerificationContext validateIntegrity(Insertable<DmMessage> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sender_id')) {
      context.handle(_senderIdMeta,
          senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta));
    }
    if (data.containsKey('recipient_id')) {
      context.handle(
          _recipientIdMeta,
          recipientId.isAcceptableOrUnknown(
              data['recipient_id']!, _recipientIdMeta));
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    }
    if (data.containsKey('is_read')) {
      context.handle(_isReadMeta,
          isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DmMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DmMessage(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      senderId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sender_id']),
      recipientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}recipient_id']),
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body']),
      isRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_read'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $DmMessagesTable createAlias(String alias) {
    return $DmMessagesTable(attachedDatabase, alias);
  }
}

class DmMessage extends DataClass implements Insertable<DmMessage> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? senderId;
  final String? recipientId;
  final String? body;
  final bool isRead;
  final DateTime? createdAt;
  const DmMessage(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.senderId,
      this.recipientId,
      this.body,
      required this.isRead,
      this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || senderId != null) {
      map['sender_id'] = Variable<String>(senderId);
    }
    if (!nullToAbsent || recipientId != null) {
      map['recipient_id'] = Variable<String>(recipientId);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    map['is_read'] = Variable<bool>(isRead);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  DmMessagesCompanion toCompanion(bool nullToAbsent) {
    return DmMessagesCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      senderId: senderId == null && nullToAbsent
          ? const Value.absent()
          : Value(senderId),
      recipientId: recipientId == null && nullToAbsent
          ? const Value.absent()
          : Value(recipientId),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      isRead: Value(isRead),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory DmMessage.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DmMessage(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      senderId: serializer.fromJson<String?>(json['senderId']),
      recipientId: serializer.fromJson<String?>(json['recipientId']),
      body: serializer.fromJson<String?>(json['body']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'senderId': serializer.toJson<String?>(senderId),
      'recipientId': serializer.toJson<String?>(recipientId),
      'body': serializer.toJson<String?>(body),
      'isRead': serializer.toJson<bool>(isRead),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  DmMessage copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> senderId = const Value.absent(),
          Value<String?> recipientId = const Value.absent(),
          Value<String?> body = const Value.absent(),
          bool? isRead,
          Value<DateTime?> createdAt = const Value.absent()}) =>
      DmMessage(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        senderId: senderId.present ? senderId.value : this.senderId,
        recipientId: recipientId.present ? recipientId.value : this.recipientId,
        body: body.present ? body.value : this.body,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
      );
  DmMessage copyWithCompanion(DmMessagesCompanion data) {
    return DmMessage(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      recipientId:
          data.recipientId.present ? data.recipientId.value : this.recipientId,
      body: data.body.present ? data.body.value : this.body,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DmMessage(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('senderId: $senderId, ')
          ..write('recipientId: $recipientId, ')
          ..write('body: $body, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, syncStatus, deletedAt, id, senderId,
      recipientId, body, isRead, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DmMessage &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.senderId == this.senderId &&
          other.recipientId == this.recipientId &&
          other.body == this.body &&
          other.isRead == this.isRead &&
          other.createdAt == this.createdAt);
}

class DmMessagesCompanion extends UpdateCompanion<DmMessage> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> senderId;
  final Value<String?> recipientId;
  final Value<String?> body;
  final Value<bool> isRead;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const DmMessagesCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.senderId = const Value.absent(),
    this.recipientId = const Value.absent(),
    this.body = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DmMessagesCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.senderId = const Value.absent(),
    this.recipientId = const Value.absent(),
    this.body = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<DmMessage> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? senderId,
    Expression<String>? recipientId,
    Expression<String>? body,
    Expression<bool>? isRead,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (senderId != null) 'sender_id': senderId,
      if (recipientId != null) 'recipient_id': recipientId,
      if (body != null) 'body': body,
      if (isRead != null) 'is_read': isRead,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DmMessagesCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? senderId,
      Value<String?>? recipientId,
      Value<String?>? body,
      Value<bool>? isRead,
      Value<DateTime?>? createdAt,
      Value<int>? rowid}) {
    return DmMessagesCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      recipientId: recipientId ?? this.recipientId,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (recipientId.present) {
      map['recipient_id'] = Variable<String>(recipientId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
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
    return (StringBuffer('DmMessagesCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('senderId: $senderId, ')
          ..write('recipientId: $recipientId, ')
          ..write('body: $body, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MentorsTable extends Mentors with TableInfo<$MentorsTable, Mentor> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MentorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _profileIdMeta =
      const VerificationMeta('profileId');
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
      'profile_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _expertiseMeta =
      const VerificationMeta('expertise');
  @override
  late final GeneratedColumn<String> expertise = GeneratedColumn<String>(
      'expertise', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
      'bio', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        profileId,
        expertise,
        bio,
        isActive,
        tenantId,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mentors';
  @override
  VerificationContext validateIntegrity(Insertable<Mentor> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(_profileIdMeta,
          profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta));
    }
    if (data.containsKey('expertise')) {
      context.handle(_expertiseMeta,
          expertise.isAcceptableOrUnknown(data['expertise']!, _expertiseMeta));
    }
    if (data.containsKey('bio')) {
      context.handle(
          _bioMeta, bio.isAcceptableOrUnknown(data['bio']!, _bioMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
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
  Mentor map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Mentor(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      profileId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}profile_id']),
      expertise: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}expertise']),
      bio: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}bio']),
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $MentorsTable createAlias(String alias) {
    return $MentorsTable(attachedDatabase, alias);
  }
}

class Mentor extends DataClass implements Insertable<Mentor> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? profileId;
  final String? expertise;
  final String? bio;
  final bool isActive;
  final String? tenantId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const Mentor(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.profileId,
      this.expertise,
      this.bio,
      required this.isActive,
      this.tenantId,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || profileId != null) {
      map['profile_id'] = Variable<String>(profileId);
    }
    if (!nullToAbsent || expertise != null) {
      map['expertise'] = Variable<String>(expertise);
    }
    if (!nullToAbsent || bio != null) {
      map['bio'] = Variable<String>(bio);
    }
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  MentorsCompanion toCompanion(bool nullToAbsent) {
    return MentorsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      profileId: profileId == null && nullToAbsent
          ? const Value.absent()
          : Value(profileId),
      expertise: expertise == null && nullToAbsent
          ? const Value.absent()
          : Value(expertise),
      bio: bio == null && nullToAbsent ? const Value.absent() : Value(bio),
      isActive: Value(isActive),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory Mentor.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Mentor(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String?>(json['profileId']),
      expertise: serializer.fromJson<String?>(json['expertise']),
      bio: serializer.fromJson<String?>(json['bio']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String?>(profileId),
      'expertise': serializer.toJson<String?>(expertise),
      'bio': serializer.toJson<String?>(bio),
      'isActive': serializer.toJson<bool>(isActive),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  Mentor copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> profileId = const Value.absent(),
          Value<String?> expertise = const Value.absent(),
          Value<String?> bio = const Value.absent(),
          bool? isActive,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      Mentor(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        profileId: profileId.present ? profileId.value : this.profileId,
        expertise: expertise.present ? expertise.value : this.expertise,
        bio: bio.present ? bio.value : this.bio,
        isActive: isActive ?? this.isActive,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  Mentor copyWithCompanion(MentorsCompanion data) {
    return Mentor(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      expertise: data.expertise.present ? data.expertise.value : this.expertise,
      bio: data.bio.present ? data.bio.value : this.bio,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Mentor(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('expertise: $expertise, ')
          ..write('bio: $bio, ')
          ..write('isActive: $isActive, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, syncStatus, deletedAt, id, profileId,
      expertise, bio, isActive, tenantId, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Mentor &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.expertise == this.expertise &&
          other.bio == this.bio &&
          other.isActive == this.isActive &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MentorsCompanion extends UpdateCompanion<Mentor> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> profileId;
  final Value<String?> expertise;
  final Value<String?> bio;
  final Value<bool> isActive;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const MentorsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.expertise = const Value.absent(),
    this.bio = const Value.absent(),
    this.isActive = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MentorsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.profileId = const Value.absent(),
    this.expertise = const Value.absent(),
    this.bio = const Value.absent(),
    this.isActive = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Mentor> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<String>? expertise,
    Expression<String>? bio,
    Expression<bool>? isActive,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (expertise != null) 'expertise': expertise,
      if (bio != null) 'bio': bio,
      if (isActive != null) 'is_active': isActive,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MentorsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? profileId,
      Value<String?>? expertise,
      Value<String?>? bio,
      Value<bool>? isActive,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return MentorsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      expertise: expertise ?? this.expertise,
      bio: bio ?? this.bio,
      isActive: isActive ?? this.isActive,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (expertise.present) {
      map['expertise'] = Variable<String>(expertise.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('MentorsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('expertise: $expertise, ')
          ..write('bio: $bio, ')
          ..write('isActive: $isActive, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MentorshipRelationshipsTable extends MentorshipRelationships
    with TableInfo<$MentorshipRelationshipsTable, MentorshipRelationship> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MentorshipRelationshipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _mentorIdMeta =
      const VerificationMeta('mentorId');
  @override
  late final GeneratedColumn<String> mentorId = GeneratedColumn<String>(
      'mentor_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _menteeIdMeta =
      const VerificationMeta('menteeId');
  @override
  late final GeneratedColumn<String> menteeId = GeneratedColumn<String>(
      'mentee_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _topicsMeta = const VerificationMeta('topics');
  @override
  late final GeneratedColumn<String> topics = GeneratedColumn<String>(
      'topics', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _startDateMeta =
      const VerificationMeta('startDate');
  @override
  late final GeneratedColumn<DateTime> startDate = GeneratedColumn<DateTime>(
      'start_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _endDateMeta =
      const VerificationMeta('endDate');
  @override
  late final GeneratedColumn<DateTime> endDate = GeneratedColumn<DateTime>(
      'end_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        mentorId,
        menteeId,
        status,
        topics,
        startDate,
        endDate,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mentorship_relationships';
  @override
  VerificationContext validateIntegrity(
      Insertable<MentorshipRelationship> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('mentor_id')) {
      context.handle(_mentorIdMeta,
          mentorId.isAcceptableOrUnknown(data['mentor_id']!, _mentorIdMeta));
    }
    if (data.containsKey('mentee_id')) {
      context.handle(_menteeIdMeta,
          menteeId.isAcceptableOrUnknown(data['mentee_id']!, _menteeIdMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('topics')) {
      context.handle(_topicsMeta,
          topics.isAcceptableOrUnknown(data['topics']!, _topicsMeta));
    }
    if (data.containsKey('start_date')) {
      context.handle(_startDateMeta,
          startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta));
    }
    if (data.containsKey('end_date')) {
      context.handle(_endDateMeta,
          endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta));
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
  MentorshipRelationship map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MentorshipRelationship(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      mentorId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mentor_id']),
      menteeId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}mentee_id']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      topics: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}topics']),
      startDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}start_date']),
      endDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}end_date']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $MentorshipRelationshipsTable createAlias(String alias) {
    return $MentorshipRelationshipsTable(attachedDatabase, alias);
  }
}

class MentorshipRelationship extends DataClass
    implements Insertable<MentorshipRelationship> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? mentorId;
  final String? menteeId;
  final String status;
  final String? topics;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const MentorshipRelationship(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.mentorId,
      this.menteeId,
      required this.status,
      this.topics,
      this.startDate,
      this.endDate,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || mentorId != null) {
      map['mentor_id'] = Variable<String>(mentorId);
    }
    if (!nullToAbsent || menteeId != null) {
      map['mentee_id'] = Variable<String>(menteeId);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || topics != null) {
      map['topics'] = Variable<String>(topics);
    }
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<DateTime>(startDate);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<DateTime>(endDate);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  MentorshipRelationshipsCompanion toCompanion(bool nullToAbsent) {
    return MentorshipRelationshipsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      mentorId: mentorId == null && nullToAbsent
          ? const Value.absent()
          : Value(mentorId),
      menteeId: menteeId == null && nullToAbsent
          ? const Value.absent()
          : Value(menteeId),
      status: Value(status),
      topics:
          topics == null && nullToAbsent ? const Value.absent() : Value(topics),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory MentorshipRelationship.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MentorshipRelationship(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      mentorId: serializer.fromJson<String?>(json['mentorId']),
      menteeId: serializer.fromJson<String?>(json['menteeId']),
      status: serializer.fromJson<String>(json['status']),
      topics: serializer.fromJson<String?>(json['topics']),
      startDate: serializer.fromJson<DateTime?>(json['startDate']),
      endDate: serializer.fromJson<DateTime?>(json['endDate']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'mentorId': serializer.toJson<String?>(mentorId),
      'menteeId': serializer.toJson<String?>(menteeId),
      'status': serializer.toJson<String>(status),
      'topics': serializer.toJson<String?>(topics),
      'startDate': serializer.toJson<DateTime?>(startDate),
      'endDate': serializer.toJson<DateTime?>(endDate),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  MentorshipRelationship copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> mentorId = const Value.absent(),
          Value<String?> menteeId = const Value.absent(),
          String? status,
          Value<String?> topics = const Value.absent(),
          Value<DateTime?> startDate = const Value.absent(),
          Value<DateTime?> endDate = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      MentorshipRelationship(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        mentorId: mentorId.present ? mentorId.value : this.mentorId,
        menteeId: menteeId.present ? menteeId.value : this.menteeId,
        status: status ?? this.status,
        topics: topics.present ? topics.value : this.topics,
        startDate: startDate.present ? startDate.value : this.startDate,
        endDate: endDate.present ? endDate.value : this.endDate,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  MentorshipRelationship copyWithCompanion(
      MentorshipRelationshipsCompanion data) {
    return MentorshipRelationship(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      mentorId: data.mentorId.present ? data.mentorId.value : this.mentorId,
      menteeId: data.menteeId.present ? data.menteeId.value : this.menteeId,
      status: data.status.present ? data.status.value : this.status,
      topics: data.topics.present ? data.topics.value : this.topics,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MentorshipRelationship(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('mentorId: $mentorId, ')
          ..write('menteeId: $menteeId, ')
          ..write('status: $status, ')
          ..write('topics: $topics, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, syncStatus, deletedAt, id, mentorId,
      menteeId, status, topics, startDate, endDate, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MentorshipRelationship &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.mentorId == this.mentorId &&
          other.menteeId == this.menteeId &&
          other.status == this.status &&
          other.topics == this.topics &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MentorshipRelationshipsCompanion
    extends UpdateCompanion<MentorshipRelationship> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> mentorId;
  final Value<String?> menteeId;
  final Value<String> status;
  final Value<String?> topics;
  final Value<DateTime?> startDate;
  final Value<DateTime?> endDate;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<int> rowid;
  const MentorshipRelationshipsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.mentorId = const Value.absent(),
    this.menteeId = const Value.absent(),
    this.status = const Value.absent(),
    this.topics = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MentorshipRelationshipsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.mentorId = const Value.absent(),
    this.menteeId = const Value.absent(),
    this.status = const Value.absent(),
    this.topics = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<MentorshipRelationship> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? mentorId,
    Expression<String>? menteeId,
    Expression<String>? status,
    Expression<String>? topics,
    Expression<DateTime>? startDate,
    Expression<DateTime>? endDate,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (mentorId != null) 'mentor_id': mentorId,
      if (menteeId != null) 'mentee_id': menteeId,
      if (status != null) 'status': status,
      if (topics != null) 'topics': topics,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MentorshipRelationshipsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? mentorId,
      Value<String?>? menteeId,
      Value<String>? status,
      Value<String?>? topics,
      Value<DateTime?>? startDate,
      Value<DateTime?>? endDate,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt,
      Value<int>? rowid}) {
    return MentorshipRelationshipsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      mentorId: mentorId ?? this.mentorId,
      menteeId: menteeId ?? this.menteeId,
      status: status ?? this.status,
      topics: topics ?? this.topics,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (mentorId.present) {
      map['mentor_id'] = Variable<String>(mentorId.value);
    }
    if (menteeId.present) {
      map['mentee_id'] = Variable<String>(menteeId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (topics.present) {
      map['topics'] = Variable<String>(topics.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<DateTime>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<DateTime>(endDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('MentorshipRelationshipsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('mentorId: $mentorId, ')
          ..write('menteeId: $menteeId, ')
          ..write('status: $status, ')
          ..write('topics: $topics, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTable extends Notifications
    with TableInfo<$NotificationsTable, Notification> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _linkUrlMeta =
      const VerificationMeta('linkUrl');
  @override
  late final GeneratedColumn<String> linkUrl = GeneratedColumn<String>(
      'link_url', aliasedName, true,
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
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        userId,
        type,
        title,
        body,
        linkUrl,
        isRead,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(Insertable<Notification> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    }
    if (data.containsKey('link_url')) {
      context.handle(_linkUrlMeta,
          linkUrl.isAcceptableOrUnknown(data['link_url']!, _linkUrlMeta));
    }
    if (data.containsKey('is_read')) {
      context.handle(_isReadMeta,
          isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Notification map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Notification(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type']),
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title']),
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body']),
      linkUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}link_url']),
      isRead: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_read'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $NotificationsTable createAlias(String alias) {
    return $NotificationsTable(attachedDatabase, alias);
  }
}

class Notification extends DataClass implements Insertable<Notification> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? userId;
  final String? type;
  final String? title;
  final String? body;
  final String? linkUrl;
  final bool isRead;
  final DateTime? createdAt;
  const Notification(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.userId,
      this.type,
      this.title,
      this.body,
      this.linkUrl,
      required this.isRead,
      this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    if (!nullToAbsent || type != null) {
      map['type'] = Variable<String>(type);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    if (!nullToAbsent || linkUrl != null) {
      map['link_url'] = Variable<String>(linkUrl);
    }
    map['is_read'] = Variable<bool>(isRead);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  NotificationsCompanion toCompanion(bool nullToAbsent) {
    return NotificationsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      userId:
          userId == null && nullToAbsent ? const Value.absent() : Value(userId),
      type: type == null && nullToAbsent ? const Value.absent() : Value(type),
      title:
          title == null && nullToAbsent ? const Value.absent() : Value(title),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      linkUrl: linkUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(linkUrl),
      isRead: Value(isRead),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory Notification.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Notification(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String?>(json['userId']),
      type: serializer.fromJson<String?>(json['type']),
      title: serializer.fromJson<String?>(json['title']),
      body: serializer.fromJson<String?>(json['body']),
      linkUrl: serializer.fromJson<String?>(json['linkUrl']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String?>(userId),
      'type': serializer.toJson<String?>(type),
      'title': serializer.toJson<String?>(title),
      'body': serializer.toJson<String?>(body),
      'linkUrl': serializer.toJson<String?>(linkUrl),
      'isRead': serializer.toJson<bool>(isRead),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  Notification copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> userId = const Value.absent(),
          Value<String?> type = const Value.absent(),
          Value<String?> title = const Value.absent(),
          Value<String?> body = const Value.absent(),
          Value<String?> linkUrl = const Value.absent(),
          bool? isRead,
          Value<DateTime?> createdAt = const Value.absent()}) =>
      Notification(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        userId: userId.present ? userId.value : this.userId,
        type: type.present ? type.value : this.type,
        title: title.present ? title.value : this.title,
        body: body.present ? body.value : this.body,
        linkUrl: linkUrl.present ? linkUrl.value : this.linkUrl,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
      );
  Notification copyWithCompanion(NotificationsCompanion data) {
    return Notification(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      linkUrl: data.linkUrl.present ? data.linkUrl.value : this.linkUrl,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Notification(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('linkUrl: $linkUrl, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, syncStatus, deletedAt, id, userId,
      type, title, body, linkUrl, isRead, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Notification &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.type == this.type &&
          other.title == this.title &&
          other.body == this.body &&
          other.linkUrl == this.linkUrl &&
          other.isRead == this.isRead &&
          other.createdAt == this.createdAt);
}

class NotificationsCompanion extends UpdateCompanion<Notification> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> userId;
  final Value<String?> type;
  final Value<String?> title;
  final Value<String?> body;
  final Value<String?> linkUrl;
  final Value<bool> isRead;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const NotificationsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.linkUrl = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.userId = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.linkUrl = const Value.absent(),
    this.isRead = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Notification> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? linkUrl,
    Expression<bool>? isRead,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (linkUrl != null) 'link_url': linkUrl,
      if (isRead != null) 'is_read': isRead,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? userId,
      Value<String?>? type,
      Value<String?>? title,
      Value<String?>? body,
      Value<String?>? linkUrl,
      Value<bool>? isRead,
      Value<DateTime?>? createdAt,
      Value<int>? rowid}) {
    return NotificationsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      linkUrl: linkUrl ?? this.linkUrl,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (linkUrl.present) {
      map['link_url'] = Variable<String>(linkUrl.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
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
    return (StringBuffer('NotificationsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('linkUrl: $linkUrl, ')
          ..write('isRead: $isRead, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CompaniesTable extends Companies
    with TableInfo<$CompaniesTable, Company> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CompaniesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _industryMeta =
      const VerificationMeta('industry');
  @override
  late final GeneratedColumn<String> industry = GeneratedColumn<String>(
      'industry', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _websiteMeta =
      const VerificationMeta('website');
  @override
  late final GeneratedColumn<String> website = GeneratedColumn<String>(
      'website', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _linkedinUrlMeta =
      const VerificationMeta('linkedinUrl');
  @override
  late final GeneratedColumn<String> linkedinUrl = GeneratedColumn<String>(
      'linkedin_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _logoUrlMeta =
      const VerificationMeta('logoUrl');
  @override
  late final GeneratedColumn<String> logoUrl = GeneratedColumn<String>(
      'logo_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _verificationStatusMeta =
      const VerificationMeta('verificationStatus');
  @override
  late final GeneratedColumn<String> verificationStatus =
      GeneratedColumn<String>('verification_status', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _relationshipStatusMeta =
      const VerificationMeta('relationshipStatus');
  @override
  late final GeneratedColumn<String> relationshipStatus =
      GeneratedColumn<String>('relationship_status', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdByMeta =
      const VerificationMeta('createdBy');
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
      'created_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isPublicMeta =
      const VerificationMeta('isPublic');
  @override
  late final GeneratedColumn<bool> isPublic = GeneratedColumn<bool>(
      'is_public', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_public" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        name,
        industry,
        location,
        website,
        linkedinUrl,
        logoUrl,
        verificationStatus,
        relationshipStatus,
        createdBy,
        isPublic,
        tenantId,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'companies';
  @override
  VerificationContext validateIntegrity(Insertable<Company> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('industry')) {
      context.handle(_industryMeta,
          industry.isAcceptableOrUnknown(data['industry']!, _industryMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('website')) {
      context.handle(_websiteMeta,
          website.isAcceptableOrUnknown(data['website']!, _websiteMeta));
    }
    if (data.containsKey('linkedin_url')) {
      context.handle(
          _linkedinUrlMeta,
          linkedinUrl.isAcceptableOrUnknown(
              data['linkedin_url']!, _linkedinUrlMeta));
    }
    if (data.containsKey('logo_url')) {
      context.handle(_logoUrlMeta,
          logoUrl.isAcceptableOrUnknown(data['logo_url']!, _logoUrlMeta));
    }
    if (data.containsKey('verification_status')) {
      context.handle(
          _verificationStatusMeta,
          verificationStatus.isAcceptableOrUnknown(
              data['verification_status']!, _verificationStatusMeta));
    }
    if (data.containsKey('relationship_status')) {
      context.handle(
          _relationshipStatusMeta,
          relationshipStatus.isAcceptableOrUnknown(
              data['relationship_status']!, _relationshipStatusMeta));
    }
    if (data.containsKey('created_by')) {
      context.handle(_createdByMeta,
          createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta));
    }
    if (data.containsKey('is_public')) {
      context.handle(_isPublicMeta,
          isPublic.isAcceptableOrUnknown(data['is_public']!, _isPublicMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Company map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Company(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name']),
      industry: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}industry']),
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location']),
      website: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}website']),
      linkedinUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}linkedin_url']),
      logoUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}logo_url']),
      verificationStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}verification_status']),
      relationshipStatus: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}relationship_status']),
      createdBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_by']),
      isPublic: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_public'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $CompaniesTable createAlias(String alias) {
    return $CompaniesTable(attachedDatabase, alias);
  }
}

class Company extends DataClass implements Insertable<Company> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? name;
  final String? industry;
  final String? location;
  final String? website;
  final String? linkedinUrl;
  final String? logoUrl;
  final String? verificationStatus;
  final String? relationshipStatus;
  final String? createdBy;
  final bool isPublic;
  final String? tenantId;
  final DateTime? createdAt;
  const Company(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.name,
      this.industry,
      this.location,
      this.website,
      this.linkedinUrl,
      this.logoUrl,
      this.verificationStatus,
      this.relationshipStatus,
      this.createdBy,
      required this.isPublic,
      this.tenantId,
      this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || industry != null) {
      map['industry'] = Variable<String>(industry);
    }
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    if (!nullToAbsent || website != null) {
      map['website'] = Variable<String>(website);
    }
    if (!nullToAbsent || linkedinUrl != null) {
      map['linkedin_url'] = Variable<String>(linkedinUrl);
    }
    if (!nullToAbsent || logoUrl != null) {
      map['logo_url'] = Variable<String>(logoUrl);
    }
    if (!nullToAbsent || verificationStatus != null) {
      map['verification_status'] = Variable<String>(verificationStatus);
    }
    if (!nullToAbsent || relationshipStatus != null) {
      map['relationship_status'] = Variable<String>(relationshipStatus);
    }
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    map['is_public'] = Variable<bool>(isPublic);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  CompaniesCompanion toCompanion(bool nullToAbsent) {
    return CompaniesCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      industry: industry == null && nullToAbsent
          ? const Value.absent()
          : Value(industry),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      website: website == null && nullToAbsent
          ? const Value.absent()
          : Value(website),
      linkedinUrl: linkedinUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedinUrl),
      logoUrl: logoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(logoUrl),
      verificationStatus: verificationStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(verificationStatus),
      relationshipStatus: relationshipStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(relationshipStatus),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      isPublic: Value(isPublic),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory Company.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Company(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      industry: serializer.fromJson<String?>(json['industry']),
      location: serializer.fromJson<String?>(json['location']),
      website: serializer.fromJson<String?>(json['website']),
      linkedinUrl: serializer.fromJson<String?>(json['linkedinUrl']),
      logoUrl: serializer.fromJson<String?>(json['logoUrl']),
      verificationStatus:
          serializer.fromJson<String?>(json['verificationStatus']),
      relationshipStatus:
          serializer.fromJson<String?>(json['relationshipStatus']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      isPublic: serializer.fromJson<bool>(json['isPublic']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String?>(name),
      'industry': serializer.toJson<String?>(industry),
      'location': serializer.toJson<String?>(location),
      'website': serializer.toJson<String?>(website),
      'linkedinUrl': serializer.toJson<String?>(linkedinUrl),
      'logoUrl': serializer.toJson<String?>(logoUrl),
      'verificationStatus': serializer.toJson<String?>(verificationStatus),
      'relationshipStatus': serializer.toJson<String?>(relationshipStatus),
      'createdBy': serializer.toJson<String?>(createdBy),
      'isPublic': serializer.toJson<bool>(isPublic),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  Company copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> name = const Value.absent(),
          Value<String?> industry = const Value.absent(),
          Value<String?> location = const Value.absent(),
          Value<String?> website = const Value.absent(),
          Value<String?> linkedinUrl = const Value.absent(),
          Value<String?> logoUrl = const Value.absent(),
          Value<String?> verificationStatus = const Value.absent(),
          Value<String?> relationshipStatus = const Value.absent(),
          Value<String?> createdBy = const Value.absent(),
          bool? isPublic,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent()}) =>
      Company(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        name: name.present ? name.value : this.name,
        industry: industry.present ? industry.value : this.industry,
        location: location.present ? location.value : this.location,
        website: website.present ? website.value : this.website,
        linkedinUrl: linkedinUrl.present ? linkedinUrl.value : this.linkedinUrl,
        logoUrl: logoUrl.present ? logoUrl.value : this.logoUrl,
        verificationStatus: verificationStatus.present
            ? verificationStatus.value
            : this.verificationStatus,
        relationshipStatus: relationshipStatus.present
            ? relationshipStatus.value
            : this.relationshipStatus,
        createdBy: createdBy.present ? createdBy.value : this.createdBy,
        isPublic: isPublic ?? this.isPublic,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
      );
  Company copyWithCompanion(CompaniesCompanion data) {
    return Company(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      industry: data.industry.present ? data.industry.value : this.industry,
      location: data.location.present ? data.location.value : this.location,
      website: data.website.present ? data.website.value : this.website,
      linkedinUrl:
          data.linkedinUrl.present ? data.linkedinUrl.value : this.linkedinUrl,
      logoUrl: data.logoUrl.present ? data.logoUrl.value : this.logoUrl,
      verificationStatus: data.verificationStatus.present
          ? data.verificationStatus.value
          : this.verificationStatus,
      relationshipStatus: data.relationshipStatus.present
          ? data.relationshipStatus.value
          : this.relationshipStatus,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      isPublic: data.isPublic.present ? data.isPublic.value : this.isPublic,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Company(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('industry: $industry, ')
          ..write('location: $location, ')
          ..write('website: $website, ')
          ..write('linkedinUrl: $linkedinUrl, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('relationshipStatus: $relationshipStatus, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPublic: $isPublic, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      name,
      industry,
      location,
      website,
      linkedinUrl,
      logoUrl,
      verificationStatus,
      relationshipStatus,
      createdBy,
      isPublic,
      tenantId,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Company &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.name == this.name &&
          other.industry == this.industry &&
          other.location == this.location &&
          other.website == this.website &&
          other.linkedinUrl == this.linkedinUrl &&
          other.logoUrl == this.logoUrl &&
          other.verificationStatus == this.verificationStatus &&
          other.relationshipStatus == this.relationshipStatus &&
          other.createdBy == this.createdBy &&
          other.isPublic == this.isPublic &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt);
}

class CompaniesCompanion extends UpdateCompanion<Company> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> name;
  final Value<String?> industry;
  final Value<String?> location;
  final Value<String?> website;
  final Value<String?> linkedinUrl;
  final Value<String?> logoUrl;
  final Value<String?> verificationStatus;
  final Value<String?> relationshipStatus;
  final Value<String?> createdBy;
  final Value<bool> isPublic;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const CompaniesCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.industry = const Value.absent(),
    this.location = const Value.absent(),
    this.website = const Value.absent(),
    this.linkedinUrl = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.relationshipStatus = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPublic = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CompaniesCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.name = const Value.absent(),
    this.industry = const Value.absent(),
    this.location = const Value.absent(),
    this.website = const Value.absent(),
    this.linkedinUrl = const Value.absent(),
    this.logoUrl = const Value.absent(),
    this.verificationStatus = const Value.absent(),
    this.relationshipStatus = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPublic = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<Company> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? industry,
    Expression<String>? location,
    Expression<String>? website,
    Expression<String>? linkedinUrl,
    Expression<String>? logoUrl,
    Expression<String>? verificationStatus,
    Expression<String>? relationshipStatus,
    Expression<String>? createdBy,
    Expression<bool>? isPublic,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (industry != null) 'industry': industry,
      if (location != null) 'location': location,
      if (website != null) 'website': website,
      if (linkedinUrl != null) 'linkedin_url': linkedinUrl,
      if (logoUrl != null) 'logo_url': logoUrl,
      if (verificationStatus != null) 'verification_status': verificationStatus,
      if (relationshipStatus != null) 'relationship_status': relationshipStatus,
      if (createdBy != null) 'created_by': createdBy,
      if (isPublic != null) 'is_public': isPublic,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CompaniesCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? name,
      Value<String?>? industry,
      Value<String?>? location,
      Value<String?>? website,
      Value<String?>? linkedinUrl,
      Value<String?>? logoUrl,
      Value<String?>? verificationStatus,
      Value<String?>? relationshipStatus,
      Value<String?>? createdBy,
      Value<bool>? isPublic,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<int>? rowid}) {
    return CompaniesCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      name: name ?? this.name,
      industry: industry ?? this.industry,
      location: location ?? this.location,
      website: website ?? this.website,
      linkedinUrl: linkedinUrl ?? this.linkedinUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      relationshipStatus: relationshipStatus ?? this.relationshipStatus,
      createdBy: createdBy ?? this.createdBy,
      isPublic: isPublic ?? this.isPublic,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (industry.present) {
      map['industry'] = Variable<String>(industry.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (website.present) {
      map['website'] = Variable<String>(website.value);
    }
    if (linkedinUrl.present) {
      map['linkedin_url'] = Variable<String>(linkedinUrl.value);
    }
    if (logoUrl.present) {
      map['logo_url'] = Variable<String>(logoUrl.value);
    }
    if (verificationStatus.present) {
      map['verification_status'] = Variable<String>(verificationStatus.value);
    }
    if (relationshipStatus.present) {
      map['relationship_status'] = Variable<String>(relationshipStatus.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (isPublic.present) {
      map['is_public'] = Variable<bool>(isPublic.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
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
    return (StringBuffer('CompaniesCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('industry: $industry, ')
          ..write('location: $location, ')
          ..write('website: $website, ')
          ..write('linkedinUrl: $linkedinUrl, ')
          ..write('logoUrl: $logoUrl, ')
          ..write('verificationStatus: $verificationStatus, ')
          ..write('relationshipStatus: $relationshipStatus, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPublic: $isPublic, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlacementDrivesTable extends PlacementDrives
    with TableInfo<$PlacementDrivesTable, PlacementDrive> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacementDrivesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _companyIdMeta =
      const VerificationMeta('companyId');
  @override
  late final GeneratedColumn<String> companyId = GeneratedColumn<String>(
      'company_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('scheduled'));
  static const VerificationMeta _driveDateMeta =
      const VerificationMeta('driveDate');
  @override
  late final GeneratedColumn<DateTime> driveDate = GeneratedColumn<DateTime>(
      'drive_date', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _locationMeta =
      const VerificationMeta('location');
  @override
  late final GeneratedColumn<String> location = GeneratedColumn<String>(
      'location', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _eligibleCountMeta =
      const VerificationMeta('eligibleCount');
  @override
  late final GeneratedColumn<int> eligibleCount = GeneratedColumn<int>(
      'eligible_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _placedCountMeta =
      const VerificationMeta('placedCount');
  @override
  late final GeneratedColumn<int> placedCount = GeneratedColumn<int>(
      'placed_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        companyId,
        title,
        description,
        status,
        driveDate,
        location,
        eligibleCount,
        placedCount,
        tenantId,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'placement_drives';
  @override
  VerificationContext validateIntegrity(Insertable<PlacementDrive> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('company_id')) {
      context.handle(_companyIdMeta,
          companyId.isAcceptableOrUnknown(data['company_id']!, _companyIdMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('drive_date')) {
      context.handle(_driveDateMeta,
          driveDate.isAcceptableOrUnknown(data['drive_date']!, _driveDateMeta));
    }
    if (data.containsKey('location')) {
      context.handle(_locationMeta,
          location.isAcceptableOrUnknown(data['location']!, _locationMeta));
    }
    if (data.containsKey('eligible_count')) {
      context.handle(
          _eligibleCountMeta,
          eligibleCount.isAcceptableOrUnknown(
              data['eligible_count']!, _eligibleCountMeta));
    }
    if (data.containsKey('placed_count')) {
      context.handle(
          _placedCountMeta,
          placedCount.isAcceptableOrUnknown(
              data['placed_count']!, _placedCountMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlacementDrive map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlacementDrive(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      companyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company_id']),
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title']),
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      driveDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}drive_date']),
      location: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}location']),
      eligibleCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}eligible_count'])!,
      placedCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}placed_count'])!,
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $PlacementDrivesTable createAlias(String alias) {
    return $PlacementDrivesTable(attachedDatabase, alias);
  }
}

class PlacementDrive extends DataClass implements Insertable<PlacementDrive> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? companyId;
  final String? title;
  final String? description;
  final String status;
  final DateTime? driveDate;
  final String? location;
  final int eligibleCount;
  final int placedCount;
  final String? tenantId;
  final DateTime? createdAt;
  const PlacementDrive(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.companyId,
      this.title,
      this.description,
      required this.status,
      this.driveDate,
      this.location,
      required this.eligibleCount,
      required this.placedCount,
      this.tenantId,
      this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || companyId != null) {
      map['company_id'] = Variable<String>(companyId);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || driveDate != null) {
      map['drive_date'] = Variable<DateTime>(driveDate);
    }
    if (!nullToAbsent || location != null) {
      map['location'] = Variable<String>(location);
    }
    map['eligible_count'] = Variable<int>(eligibleCount);
    map['placed_count'] = Variable<int>(placedCount);
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  PlacementDrivesCompanion toCompanion(bool nullToAbsent) {
    return PlacementDrivesCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      companyId: companyId == null && nullToAbsent
          ? const Value.absent()
          : Value(companyId),
      title:
          title == null && nullToAbsent ? const Value.absent() : Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      status: Value(status),
      driveDate: driveDate == null && nullToAbsent
          ? const Value.absent()
          : Value(driveDate),
      location: location == null && nullToAbsent
          ? const Value.absent()
          : Value(location),
      eligibleCount: Value(eligibleCount),
      placedCount: Value(placedCount),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory PlacementDrive.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlacementDrive(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      companyId: serializer.fromJson<String?>(json['companyId']),
      title: serializer.fromJson<String?>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      status: serializer.fromJson<String>(json['status']),
      driveDate: serializer.fromJson<DateTime?>(json['driveDate']),
      location: serializer.fromJson<String?>(json['location']),
      eligibleCount: serializer.fromJson<int>(json['eligibleCount']),
      placedCount: serializer.fromJson<int>(json['placedCount']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'companyId': serializer.toJson<String?>(companyId),
      'title': serializer.toJson<String?>(title),
      'description': serializer.toJson<String?>(description),
      'status': serializer.toJson<String>(status),
      'driveDate': serializer.toJson<DateTime?>(driveDate),
      'location': serializer.toJson<String?>(location),
      'eligibleCount': serializer.toJson<int>(eligibleCount),
      'placedCount': serializer.toJson<int>(placedCount),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  PlacementDrive copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> companyId = const Value.absent(),
          Value<String?> title = const Value.absent(),
          Value<String?> description = const Value.absent(),
          String? status,
          Value<DateTime?> driveDate = const Value.absent(),
          Value<String?> location = const Value.absent(),
          int? eligibleCount,
          int? placedCount,
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent()}) =>
      PlacementDrive(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        companyId: companyId.present ? companyId.value : this.companyId,
        title: title.present ? title.value : this.title,
        description: description.present ? description.value : this.description,
        status: status ?? this.status,
        driveDate: driveDate.present ? driveDate.value : this.driveDate,
        location: location.present ? location.value : this.location,
        eligibleCount: eligibleCount ?? this.eligibleCount,
        placedCount: placedCount ?? this.placedCount,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
      );
  PlacementDrive copyWithCompanion(PlacementDrivesCompanion data) {
    return PlacementDrive(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      companyId: data.companyId.present ? data.companyId.value : this.companyId,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      status: data.status.present ? data.status.value : this.status,
      driveDate: data.driveDate.present ? data.driveDate.value : this.driveDate,
      location: data.location.present ? data.location.value : this.location,
      eligibleCount: data.eligibleCount.present
          ? data.eligibleCount.value
          : this.eligibleCount,
      placedCount:
          data.placedCount.present ? data.placedCount.value : this.placedCount,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlacementDrive(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('driveDate: $driveDate, ')
          ..write('location: $location, ')
          ..write('eligibleCount: $eligibleCount, ')
          ..write('placedCount: $placedCount, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      companyId,
      title,
      description,
      status,
      driveDate,
      location,
      eligibleCount,
      placedCount,
      tenantId,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlacementDrive &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.companyId == this.companyId &&
          other.title == this.title &&
          other.description == this.description &&
          other.status == this.status &&
          other.driveDate == this.driveDate &&
          other.location == this.location &&
          other.eligibleCount == this.eligibleCount &&
          other.placedCount == this.placedCount &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt);
}

class PlacementDrivesCompanion extends UpdateCompanion<PlacementDrive> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> companyId;
  final Value<String?> title;
  final Value<String?> description;
  final Value<String> status;
  final Value<DateTime?> driveDate;
  final Value<String?> location;
  final Value<int> eligibleCount;
  final Value<int> placedCount;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const PlacementDrivesCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.companyId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.driveDate = const Value.absent(),
    this.location = const Value.absent(),
    this.eligibleCount = const Value.absent(),
    this.placedCount = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlacementDrivesCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.companyId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.status = const Value.absent(),
    this.driveDate = const Value.absent(),
    this.location = const Value.absent(),
    this.eligibleCount = const Value.absent(),
    this.placedCount = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PlacementDrive> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? companyId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? status,
    Expression<DateTime>? driveDate,
    Expression<String>? location,
    Expression<int>? eligibleCount,
    Expression<int>? placedCount,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (companyId != null) 'company_id': companyId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (status != null) 'status': status,
      if (driveDate != null) 'drive_date': driveDate,
      if (location != null) 'location': location,
      if (eligibleCount != null) 'eligible_count': eligibleCount,
      if (placedCount != null) 'placed_count': placedCount,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlacementDrivesCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? companyId,
      Value<String?>? title,
      Value<String?>? description,
      Value<String>? status,
      Value<DateTime?>? driveDate,
      Value<String?>? location,
      Value<int>? eligibleCount,
      Value<int>? placedCount,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<int>? rowid}) {
    return PlacementDrivesCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      driveDate: driveDate ?? this.driveDate,
      location: location ?? this.location,
      eligibleCount: eligibleCount ?? this.eligibleCount,
      placedCount: placedCount ?? this.placedCount,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (companyId.present) {
      map['company_id'] = Variable<String>(companyId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (driveDate.present) {
      map['drive_date'] = Variable<DateTime>(driveDate.value);
    }
    if (location.present) {
      map['location'] = Variable<String>(location.value);
    }
    if (eligibleCount.present) {
      map['eligible_count'] = Variable<int>(eligibleCount.value);
    }
    if (placedCount.present) {
      map['placed_count'] = Variable<int>(placedCount.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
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
    return (StringBuffer('PlacementDrivesCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('companyId: $companyId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('status: $status, ')
          ..write('driveDate: $driveDate, ')
          ..write('location: $location, ')
          ..write('eligibleCount: $eligibleCount, ')
          ..write('placedCount: $placedCount, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AlumniGivingContributionsTable extends AlumniGivingContributions
    with TableInfo<$AlumniGivingContributionsTable, AlumniGivingContribution> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlumniGivingContributionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta =
      const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
      'version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _syncStatusMeta =
      const VerificationMeta('syncStatus');
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
      'sync_status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('synced'));
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _campaignIdMeta =
      const VerificationMeta('campaignId');
  @override
  late final GeneratedColumn<String> campaignId = GeneratedColumn<String>(
      'campaign_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
      'amount', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('INR'));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _paymentMethodMeta =
      const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
      'payment_method', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _contributedAtMeta =
      const VerificationMeta('contributedAt');
  @override
  late final GeneratedColumn<DateTime> contributedAt =
      GeneratedColumn<DateTime>('contributed_at', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _tenantIdMeta =
      const VerificationMeta('tenantId');
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
      'tenant_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        version,
        syncStatus,
        deletedAt,
        id,
        userId,
        campaignId,
        amount,
        currency,
        status,
        paymentMethod,
        contributedAt,
        tenantId,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alumni_giving_contributions';
  @override
  VerificationContext validateIntegrity(
      Insertable<AlumniGivingContribution> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(_versionMeta,
          version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('sync_status')) {
      context.handle(
          _syncStatusMeta,
          syncStatus.isAcceptableOrUnknown(
              data['sync_status']!, _syncStatusMeta));
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    }
    if (data.containsKey('campaign_id')) {
      context.handle(
          _campaignIdMeta,
          campaignId.isAcceptableOrUnknown(
              data['campaign_id']!, _campaignIdMeta));
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta,
          amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('payment_method')) {
      context.handle(
          _paymentMethodMeta,
          paymentMethod.isAcceptableOrUnknown(
              data['payment_method']!, _paymentMethodMeta));
    }
    if (data.containsKey('contributed_at')) {
      context.handle(
          _contributedAtMeta,
          contributedAt.isAcceptableOrUnknown(
              data['contributed_at']!, _contributedAtMeta));
    }
    if (data.containsKey('tenant_id')) {
      context.handle(_tenantIdMeta,
          tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AlumniGivingContribution map(Map<String, dynamic> data,
      {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlumniGivingContribution(
      version: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      syncStatus: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sync_status'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}deleted_at']),
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id']),
      campaignId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}campaign_id']),
      amount: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}amount']),
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      paymentMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payment_method']),
      contributedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}contributed_at']),
      tenantId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tenant_id']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $AlumniGivingContributionsTable createAlias(String alias) {
    return $AlumniGivingContributionsTable(attachedDatabase, alias);
  }
}

class AlumniGivingContribution extends DataClass
    implements Insertable<AlumniGivingContribution> {
  /// Optimistic-concurrency version counter. Defaults to 1.
  final int version;

  /// Current sync state of the row. Defaults to [SyncStatus.synced]
  /// (stored as the literal string 'synced').
  final String syncStatus;

  /// Soft-delete timestamp. `null` means the row is active.
  final DateTime? deletedAt;
  final String id;
  final String? userId;
  final String? campaignId;
  final String? amount;
  final String currency;
  final String status;
  final String? paymentMethod;
  final DateTime? contributedAt;
  final String? tenantId;
  final DateTime? createdAt;
  const AlumniGivingContribution(
      {required this.version,
      required this.syncStatus,
      this.deletedAt,
      required this.id,
      this.userId,
      this.campaignId,
      this.amount,
      required this.currency,
      required this.status,
      this.paymentMethod,
      this.contributedAt,
      this.tenantId,
      this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<int>(version);
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    if (!nullToAbsent || campaignId != null) {
      map['campaign_id'] = Variable<String>(campaignId);
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<String>(amount);
    }
    map['currency'] = Variable<String>(currency);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    if (!nullToAbsent || contributedAt != null) {
      map['contributed_at'] = Variable<DateTime>(contributedAt);
    }
    if (!nullToAbsent || tenantId != null) {
      map['tenant_id'] = Variable<String>(tenantId);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    return map;
  }

  AlumniGivingContributionsCompanion toCompanion(bool nullToAbsent) {
    return AlumniGivingContributionsCompanion(
      version: Value(version),
      syncStatus: Value(syncStatus),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      id: Value(id),
      userId:
          userId == null && nullToAbsent ? const Value.absent() : Value(userId),
      campaignId: campaignId == null && nullToAbsent
          ? const Value.absent()
          : Value(campaignId),
      amount:
          amount == null && nullToAbsent ? const Value.absent() : Value(amount),
      currency: Value(currency),
      status: Value(status),
      paymentMethod: paymentMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMethod),
      contributedAt: contributedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(contributedAt),
      tenantId: tenantId == null && nullToAbsent
          ? const Value.absent()
          : Value(tenantId),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
    );
  }

  factory AlumniGivingContribution.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlumniGivingContribution(
      version: serializer.fromJson<int>(json['version']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String?>(json['userId']),
      campaignId: serializer.fromJson<String?>(json['campaignId']),
      amount: serializer.fromJson<String?>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      status: serializer.fromJson<String>(json['status']),
      paymentMethod: serializer.fromJson<String?>(json['paymentMethod']),
      contributedAt: serializer.fromJson<DateTime?>(json['contributedAt']),
      tenantId: serializer.fromJson<String?>(json['tenantId']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<int>(version),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String?>(userId),
      'campaignId': serializer.toJson<String?>(campaignId),
      'amount': serializer.toJson<String?>(amount),
      'currency': serializer.toJson<String>(currency),
      'status': serializer.toJson<String>(status),
      'paymentMethod': serializer.toJson<String?>(paymentMethod),
      'contributedAt': serializer.toJson<DateTime?>(contributedAt),
      'tenantId': serializer.toJson<String?>(tenantId),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
    };
  }

  AlumniGivingContribution copyWith(
          {int? version,
          String? syncStatus,
          Value<DateTime?> deletedAt = const Value.absent(),
          String? id,
          Value<String?> userId = const Value.absent(),
          Value<String?> campaignId = const Value.absent(),
          Value<String?> amount = const Value.absent(),
          String? currency,
          String? status,
          Value<String?> paymentMethod = const Value.absent(),
          Value<DateTime?> contributedAt = const Value.absent(),
          Value<String?> tenantId = const Value.absent(),
          Value<DateTime?> createdAt = const Value.absent()}) =>
      AlumniGivingContribution(
        version: version ?? this.version,
        syncStatus: syncStatus ?? this.syncStatus,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
        id: id ?? this.id,
        userId: userId.present ? userId.value : this.userId,
        campaignId: campaignId.present ? campaignId.value : this.campaignId,
        amount: amount.present ? amount.value : this.amount,
        currency: currency ?? this.currency,
        status: status ?? this.status,
        paymentMethod:
            paymentMethod.present ? paymentMethod.value : this.paymentMethod,
        contributedAt:
            contributedAt.present ? contributedAt.value : this.contributedAt,
        tenantId: tenantId.present ? tenantId.value : this.tenantId,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
      );
  AlumniGivingContribution copyWithCompanion(
      AlumniGivingContributionsCompanion data) {
    return AlumniGivingContribution(
      version: data.version.present ? data.version.value : this.version,
      syncStatus:
          data.syncStatus.present ? data.syncStatus.value : this.syncStatus,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      campaignId:
          data.campaignId.present ? data.campaignId.value : this.campaignId,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      status: data.status.present ? data.status.value : this.status,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      contributedAt: data.contributedAt.present
          ? data.contributedAt.value
          : this.contributedAt,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlumniGivingContribution(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('campaignId: $campaignId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('contributedAt: $contributedAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      version,
      syncStatus,
      deletedAt,
      id,
      userId,
      campaignId,
      amount,
      currency,
      status,
      paymentMethod,
      contributedAt,
      tenantId,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlumniGivingContribution &&
          other.version == this.version &&
          other.syncStatus == this.syncStatus &&
          other.deletedAt == this.deletedAt &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.campaignId == this.campaignId &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.status == this.status &&
          other.paymentMethod == this.paymentMethod &&
          other.contributedAt == this.contributedAt &&
          other.tenantId == this.tenantId &&
          other.createdAt == this.createdAt);
}

class AlumniGivingContributionsCompanion
    extends UpdateCompanion<AlumniGivingContribution> {
  final Value<int> version;
  final Value<String> syncStatus;
  final Value<DateTime?> deletedAt;
  final Value<String> id;
  final Value<String?> userId;
  final Value<String?> campaignId;
  final Value<String?> amount;
  final Value<String> currency;
  final Value<String> status;
  final Value<String?> paymentMethod;
  final Value<DateTime?> contributedAt;
  final Value<String?> tenantId;
  final Value<DateTime?> createdAt;
  final Value<int> rowid;
  const AlumniGivingContributionsCompanion({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.campaignId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.status = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.contributedAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AlumniGivingContributionsCompanion.insert({
    this.version = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.deletedAt = const Value.absent(),
    required String id,
    this.userId = const Value.absent(),
    this.campaignId = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.status = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.contributedAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<AlumniGivingContribution> custom({
    Expression<int>? version,
    Expression<String>? syncStatus,
    Expression<DateTime>? deletedAt,
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? campaignId,
    Expression<String>? amount,
    Expression<String>? currency,
    Expression<String>? status,
    Expression<String>? paymentMethod,
    Expression<DateTime>? contributedAt,
    Expression<String>? tenantId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (campaignId != null) 'campaign_id': campaignId,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (status != null) 'status': status,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (contributedAt != null) 'contributed_at': contributedAt,
      if (tenantId != null) 'tenant_id': tenantId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AlumniGivingContributionsCompanion copyWith(
      {Value<int>? version,
      Value<String>? syncStatus,
      Value<DateTime?>? deletedAt,
      Value<String>? id,
      Value<String?>? userId,
      Value<String?>? campaignId,
      Value<String?>? amount,
      Value<String>? currency,
      Value<String>? status,
      Value<String?>? paymentMethod,
      Value<DateTime?>? contributedAt,
      Value<String?>? tenantId,
      Value<DateTime?>? createdAt,
      Value<int>? rowid}) {
    return AlumniGivingContributionsCompanion(
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: deletedAt ?? this.deletedAt,
      id: id ?? this.id,
      userId: userId ?? this.userId,
      campaignId: campaignId ?? this.campaignId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      contributedAt: contributedAt ?? this.contributedAt,
      tenantId: tenantId ?? this.tenantId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (campaignId.present) {
      map['campaign_id'] = Variable<String>(campaignId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (contributedAt.present) {
      map['contributed_at'] = Variable<DateTime>(contributedAt.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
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
    return (StringBuffer('AlumniGivingContributionsCompanion(')
          ..write('version: $version, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('campaignId: $campaignId, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('status: $status, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('contributedAt: $contributedAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncMetadataTable extends SyncMetadata
    with TableInfo<$SyncMetadataTable, SyncMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetadataTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
      'entity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lastSyncedAtMeta =
      const VerificationMeta('lastSyncedAt');
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
      'last_synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _lastSyncedCursorMeta =
      const VerificationMeta('lastSyncedCursor');
  @override
  late final GeneratedColumn<String> lastSyncedCursor = GeneratedColumn<String>(
      'last_synced_cursor', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [entity, lastSyncedAt, lastSyncedCursor];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_metadata';
  @override
  VerificationContext validateIntegrity(Insertable<SyncMetadataData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entity')) {
      context.handle(_entityMeta,
          entity.isAcceptableOrUnknown(data['entity']!, _entityMeta));
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
          _lastSyncedAtMeta,
          lastSyncedAt.isAcceptableOrUnknown(
              data['last_synced_at']!, _lastSyncedAtMeta));
    }
    if (data.containsKey('last_synced_cursor')) {
      context.handle(
          _lastSyncedCursorMeta,
          lastSyncedCursor.isAcceptableOrUnknown(
              data['last_synced_cursor']!, _lastSyncedCursorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entity};
  @override
  SyncMetadataData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetadataData(
      entity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity'])!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_synced_at']),
      lastSyncedCursor: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}last_synced_cursor']),
    );
  }

  @override
  $SyncMetadataTable createAlias(String alias) {
    return $SyncMetadataTable(attachedDatabase, alias);
  }
}

class SyncMetadataData extends DataClass
    implements Insertable<SyncMetadataData> {
  final String entity;
  final DateTime? lastSyncedAt;
  final String? lastSyncedCursor;
  const SyncMetadataData(
      {required this.entity, this.lastSyncedAt, this.lastSyncedCursor});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entity'] = Variable<String>(entity);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    if (!nullToAbsent || lastSyncedCursor != null) {
      map['last_synced_cursor'] = Variable<String>(lastSyncedCursor);
    }
    return map;
  }

  SyncMetadataCompanion toCompanion(bool nullToAbsent) {
    return SyncMetadataCompanion(
      entity: Value(entity),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      lastSyncedCursor: lastSyncedCursor == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedCursor),
    );
  }

  factory SyncMetadataData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetadataData(
      entity: serializer.fromJson<String>(json['entity']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      lastSyncedCursor: serializer.fromJson<String?>(json['lastSyncedCursor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entity': serializer.toJson<String>(entity),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'lastSyncedCursor': serializer.toJson<String?>(lastSyncedCursor),
    };
  }

  SyncMetadataData copyWith(
          {String? entity,
          Value<DateTime?> lastSyncedAt = const Value.absent(),
          Value<String?> lastSyncedCursor = const Value.absent()}) =>
      SyncMetadataData(
        entity: entity ?? this.entity,
        lastSyncedAt:
            lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
        lastSyncedCursor: lastSyncedCursor.present
            ? lastSyncedCursor.value
            : this.lastSyncedCursor,
      );
  SyncMetadataData copyWithCompanion(SyncMetadataCompanion data) {
    return SyncMetadataData(
      entity: data.entity.present ? data.entity.value : this.entity,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      lastSyncedCursor: data.lastSyncedCursor.present
          ? data.lastSyncedCursor.value
          : this.lastSyncedCursor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataData(')
          ..write('entity: $entity, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastSyncedCursor: $lastSyncedCursor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(entity, lastSyncedAt, lastSyncedCursor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetadataData &&
          other.entity == this.entity &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.lastSyncedCursor == this.lastSyncedCursor);
}

class SyncMetadataCompanion extends UpdateCompanion<SyncMetadataData> {
  final Value<String> entity;
  final Value<DateTime?> lastSyncedAt;
  final Value<String?> lastSyncedCursor;
  final Value<int> rowid;
  const SyncMetadataCompanion({
    this.entity = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.lastSyncedCursor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetadataCompanion.insert({
    required String entity,
    this.lastSyncedAt = const Value.absent(),
    this.lastSyncedCursor = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entity = Value(entity);
  static Insertable<SyncMetadataData> custom({
    Expression<String>? entity,
    Expression<DateTime>? lastSyncedAt,
    Expression<String>? lastSyncedCursor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entity != null) 'entity': entity,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (lastSyncedCursor != null) 'last_synced_cursor': lastSyncedCursor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetadataCompanion copyWith(
      {Value<String>? entity,
      Value<DateTime?>? lastSyncedAt,
      Value<String?>? lastSyncedCursor,
      Value<int>? rowid}) {
    return SyncMetadataCompanion(
      entity: entity ?? this.entity,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastSyncedCursor: lastSyncedCursor ?? this.lastSyncedCursor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (lastSyncedCursor.present) {
      map['last_synced_cursor'] = Variable<String>(lastSyncedCursor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetadataCompanion(')
          ..write('entity: $entity, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('lastSyncedCursor: $lastSyncedCursor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueTable extends SyncQueue
    with TableInfo<$SyncQueueTable, SyncQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
      'entity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _operationMeta =
      const VerificationMeta('operation');
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
      'operation', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _recordIdMeta =
      const VerificationMeta('recordId');
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
      'record_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _payloadMeta =
      const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
      'payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _attemptsMeta =
      const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
      'attempts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _retryCountMeta =
      const VerificationMeta('retryCount');
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
      'retry_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _nextRunAtMeta =
      const VerificationMeta('nextRunAt');
  @override
  late final GeneratedColumn<DateTime> nextRunAt = GeneratedColumn<DateTime>(
      'next_run_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _conflictStrategyMeta =
      const VerificationMeta('conflictStrategy');
  @override
  late final GeneratedColumn<String> conflictStrategy = GeneratedColumn<String>(
      'conflict_strategy', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _priorityMeta =
      const VerificationMeta('priority');
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
      'priority', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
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
        entity,
        operation,
        recordId,
        payload,
        status,
        attempts,
        retryCount,
        nextRunAt,
        conflictStrategy,
        priority,
        lastError,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue';
  @override
  VerificationContext validateIntegrity(Insertable<SyncQueueData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(_entityMeta,
          entity.isAcceptableOrUnknown(data['entity']!, _entityMeta));
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(_operationMeta,
          operation.isAcceptableOrUnknown(data['operation']!, _operationMeta));
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(_recordIdMeta,
          recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta));
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta,
          payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta,
          attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    if (data.containsKey('retry_count')) {
      context.handle(
          _retryCountMeta,
          retryCount.isAcceptableOrUnknown(
              data['retry_count']!, _retryCountMeta));
    }
    if (data.containsKey('next_run_at')) {
      context.handle(
          _nextRunAtMeta,
          nextRunAt.isAcceptableOrUnknown(
              data['next_run_at']!, _nextRunAtMeta));
    }
    if (data.containsKey('conflict_strategy')) {
      context.handle(
          _conflictStrategyMeta,
          conflictStrategy.isAcceptableOrUnknown(
              data['conflict_strategy']!, _conflictStrategyMeta));
    }
    if (data.containsKey('priority')) {
      context.handle(_priorityMeta,
          priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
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
  SyncQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      entity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity'])!,
      operation: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}operation'])!,
      recordId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}record_id']),
      payload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      attempts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
      retryCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}retry_count'])!,
      nextRunAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}next_run_at']),
      conflictStrategy: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}conflict_strategy']),
      priority: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}priority'])!,
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $SyncQueueTable createAlias(String alias) {
    return $SyncQueueTable(attachedDatabase, alias);
  }
}

class SyncQueueData extends DataClass implements Insertable<SyncQueueData> {
  final String id;
  final String entity;
  final String operation;
  final String? recordId;
  final String payload;
  final String status;
  final int attempts;
  final int retryCount;
  final DateTime? nextRunAt;
  final String? conflictStrategy;
  final int priority;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SyncQueueData(
      {required this.id,
      required this.entity,
      required this.operation,
      this.recordId,
      required this.payload,
      required this.status,
      required this.attempts,
      required this.retryCount,
      this.nextRunAt,
      this.conflictStrategy,
      required this.priority,
      this.lastError,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entity'] = Variable<String>(entity);
    map['operation'] = Variable<String>(operation);
    if (!nullToAbsent || recordId != null) {
      map['record_id'] = Variable<String>(recordId);
    }
    map['payload'] = Variable<String>(payload);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextRunAt != null) {
      map['next_run_at'] = Variable<DateTime>(nextRunAt);
    }
    if (!nullToAbsent || conflictStrategy != null) {
      map['conflict_strategy'] = Variable<String>(conflictStrategy);
    }
    map['priority'] = Variable<int>(priority);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SyncQueueCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueCompanion(
      id: Value(id),
      entity: Value(entity),
      operation: Value(operation),
      recordId: recordId == null && nullToAbsent
          ? const Value.absent()
          : Value(recordId),
      payload: Value(payload),
      status: Value(status),
      attempts: Value(attempts),
      retryCount: Value(retryCount),
      nextRunAt: nextRunAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRunAt),
      conflictStrategy: conflictStrategy == null && nullToAbsent
          ? const Value.absent()
          : Value(conflictStrategy),
      priority: Value(priority),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncQueueData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueData(
      id: serializer.fromJson<String>(json['id']),
      entity: serializer.fromJson<String>(json['entity']),
      operation: serializer.fromJson<String>(json['operation']),
      recordId: serializer.fromJson<String?>(json['recordId']),
      payload: serializer.fromJson<String>(json['payload']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRunAt: serializer.fromJson<DateTime?>(json['nextRunAt']),
      conflictStrategy: serializer.fromJson<String?>(json['conflictStrategy']),
      priority: serializer.fromJson<int>(json['priority']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entity': serializer.toJson<String>(entity),
      'operation': serializer.toJson<String>(operation),
      'recordId': serializer.toJson<String?>(recordId),
      'payload': serializer.toJson<String>(payload),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRunAt': serializer.toJson<DateTime?>(nextRunAt),
      'conflictStrategy': serializer.toJson<String?>(conflictStrategy),
      'priority': serializer.toJson<int>(priority),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SyncQueueData copyWith(
          {String? id,
          String? entity,
          String? operation,
          Value<String?> recordId = const Value.absent(),
          String? payload,
          String? status,
          int? attempts,
          int? retryCount,
          Value<DateTime?> nextRunAt = const Value.absent(),
          Value<String?> conflictStrategy = const Value.absent(),
          int? priority,
          Value<String?> lastError = const Value.absent(),
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      SyncQueueData(
        id: id ?? this.id,
        entity: entity ?? this.entity,
        operation: operation ?? this.operation,
        recordId: recordId.present ? recordId.value : this.recordId,
        payload: payload ?? this.payload,
        status: status ?? this.status,
        attempts: attempts ?? this.attempts,
        retryCount: retryCount ?? this.retryCount,
        nextRunAt: nextRunAt.present ? nextRunAt.value : this.nextRunAt,
        conflictStrategy: conflictStrategy.present
            ? conflictStrategy.value
            : this.conflictStrategy,
        priority: priority ?? this.priority,
        lastError: lastError.present ? lastError.value : this.lastError,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SyncQueueData copyWithCompanion(SyncQueueCompanion data) {
    return SyncQueueData(
      id: data.id.present ? data.id.value : this.id,
      entity: data.entity.present ? data.entity.value : this.entity,
      operation: data.operation.present ? data.operation.value : this.operation,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      payload: data.payload.present ? data.payload.value : this.payload,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      retryCount:
          data.retryCount.present ? data.retryCount.value : this.retryCount,
      nextRunAt: data.nextRunAt.present ? data.nextRunAt.value : this.nextRunAt,
      conflictStrategy: data.conflictStrategy.present
          ? data.conflictStrategy.value
          : this.conflictStrategy,
      priority: data.priority.present ? data.priority.value : this.priority,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueData(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('operation: $operation, ')
          ..write('recordId: $recordId, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('priority: $priority, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      entity,
      operation,
      recordId,
      payload,
      status,
      attempts,
      retryCount,
      nextRunAt,
      conflictStrategy,
      priority,
      lastError,
      createdAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueData &&
          other.id == this.id &&
          other.entity == this.entity &&
          other.operation == this.operation &&
          other.recordId == this.recordId &&
          other.payload == this.payload &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.retryCount == this.retryCount &&
          other.nextRunAt == this.nextRunAt &&
          other.conflictStrategy == this.conflictStrategy &&
          other.priority == this.priority &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SyncQueueCompanion extends UpdateCompanion<SyncQueueData> {
  final Value<String> id;
  final Value<String> entity;
  final Value<String> operation;
  final Value<String?> recordId;
  final Value<String> payload;
  final Value<String> status;
  final Value<int> attempts;
  final Value<int> retryCount;
  final Value<DateTime?> nextRunAt;
  final Value<String?> conflictStrategy;
  final Value<int> priority;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SyncQueueCompanion({
    this.id = const Value.absent(),
    this.entity = const Value.absent(),
    this.operation = const Value.absent(),
    this.recordId = const Value.absent(),
    this.payload = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRunAt = const Value.absent(),
    this.conflictStrategy = const Value.absent(),
    this.priority = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncQueueCompanion.insert({
    required String id,
    required String entity,
    required String operation,
    this.recordId = const Value.absent(),
    required String payload,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRunAt = const Value.absent(),
    this.conflictStrategy = const Value.absent(),
    this.priority = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        entity = Value(entity),
        operation = Value(operation),
        payload = Value(payload);
  static Insertable<SyncQueueData> custom({
    Expression<String>? id,
    Expression<String>? entity,
    Expression<String>? operation,
    Expression<String>? recordId,
    Expression<String>? payload,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<int>? retryCount,
    Expression<DateTime>? nextRunAt,
    Expression<String>? conflictStrategy,
    Expression<int>? priority,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entity != null) 'entity': entity,
      if (operation != null) 'operation': operation,
      if (recordId != null) 'record_id': recordId,
      if (payload != null) 'payload': payload,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRunAt != null) 'next_run_at': nextRunAt,
      if (conflictStrategy != null) 'conflict_strategy': conflictStrategy,
      if (priority != null) 'priority': priority,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncQueueCompanion copyWith(
      {Value<String>? id,
      Value<String>? entity,
      Value<String>? operation,
      Value<String?>? recordId,
      Value<String>? payload,
      Value<String>? status,
      Value<int>? attempts,
      Value<int>? retryCount,
      Value<DateTime?>? nextRunAt,
      Value<String?>? conflictStrategy,
      Value<int>? priority,
      Value<String?>? lastError,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return SyncQueueCompanion(
      id: id ?? this.id,
      entity: entity ?? this.entity,
      operation: operation ?? this.operation,
      recordId: recordId ?? this.recordId,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      retryCount: retryCount ?? this.retryCount,
      nextRunAt: nextRunAt ?? this.nextRunAt,
      conflictStrategy: conflictStrategy ?? this.conflictStrategy,
      priority: priority ?? this.priority,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRunAt.present) {
      map['next_run_at'] = Variable<DateTime>(nextRunAt.value);
    }
    if (conflictStrategy.present) {
      map['conflict_strategy'] = Variable<String>(conflictStrategy.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('SyncQueueCompanion(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('operation: $operation, ')
          ..write('recordId: $recordId, ')
          ..write('payload: $payload, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('priority: $priority, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncConflictsTable extends SyncConflicts
    with TableInfo<$SyncConflictsTable, SyncConflict> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _queueEntryIdMeta =
      const VerificationMeta('queueEntryId');
  @override
  late final GeneratedColumn<String> queueEntryId = GeneratedColumn<String>(
      'queue_entry_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
      'entity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _recordIdMeta =
      const VerificationMeta('recordId');
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
      'record_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _clientPayloadMeta =
      const VerificationMeta('clientPayload');
  @override
  late final GeneratedColumn<String> clientPayload = GeneratedColumn<String>(
      'client_payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _serverPayloadMeta =
      const VerificationMeta('serverPayload');
  @override
  late final GeneratedColumn<String> serverPayload = GeneratedColumn<String>(
      'server_payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _conflictStrategyMeta =
      const VerificationMeta('conflictStrategy');
  @override
  late final GeneratedColumn<String> conflictStrategy = GeneratedColumn<String>(
      'conflict_strategy', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _resolutionMeta =
      const VerificationMeta('resolution');
  @override
  late final GeneratedColumn<String> resolution = GeneratedColumn<String>(
      'resolution', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _resolvedPayloadMeta =
      const VerificationMeta('resolvedPayload');
  @override
  late final GeneratedColumn<String> resolvedPayload = GeneratedColumn<String>(
      'resolved_payload', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _resolvedAtMeta =
      const VerificationMeta('resolvedAt');
  @override
  late final GeneratedColumn<DateTime> resolvedAt = GeneratedColumn<DateTime>(
      'resolved_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        queueEntryId,
        entity,
        recordId,
        clientPayload,
        serverPayload,
        conflictStrategy,
        resolution,
        resolvedPayload,
        createdAt,
        resolvedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_conflicts';
  @override
  VerificationContext validateIntegrity(Insertable<SyncConflict> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('queue_entry_id')) {
      context.handle(
          _queueEntryIdMeta,
          queueEntryId.isAcceptableOrUnknown(
              data['queue_entry_id']!, _queueEntryIdMeta));
    } else if (isInserting) {
      context.missing(_queueEntryIdMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(_entityMeta,
          entity.isAcceptableOrUnknown(data['entity']!, _entityMeta));
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(_recordIdMeta,
          recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta));
    }
    if (data.containsKey('client_payload')) {
      context.handle(
          _clientPayloadMeta,
          clientPayload.isAcceptableOrUnknown(
              data['client_payload']!, _clientPayloadMeta));
    } else if (isInserting) {
      context.missing(_clientPayloadMeta);
    }
    if (data.containsKey('server_payload')) {
      context.handle(
          _serverPayloadMeta,
          serverPayload.isAcceptableOrUnknown(
              data['server_payload']!, _serverPayloadMeta));
    } else if (isInserting) {
      context.missing(_serverPayloadMeta);
    }
    if (data.containsKey('conflict_strategy')) {
      context.handle(
          _conflictStrategyMeta,
          conflictStrategy.isAcceptableOrUnknown(
              data['conflict_strategy']!, _conflictStrategyMeta));
    } else if (isInserting) {
      context.missing(_conflictStrategyMeta);
    }
    if (data.containsKey('resolution')) {
      context.handle(
          _resolutionMeta,
          resolution.isAcceptableOrUnknown(
              data['resolution']!, _resolutionMeta));
    }
    if (data.containsKey('resolved_payload')) {
      context.handle(
          _resolvedPayloadMeta,
          resolvedPayload.isAcceptableOrUnknown(
              data['resolved_payload']!, _resolvedPayloadMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('resolved_at')) {
      context.handle(
          _resolvedAtMeta,
          resolvedAt.isAcceptableOrUnknown(
              data['resolved_at']!, _resolvedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncConflict map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncConflict(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      queueEntryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}queue_entry_id'])!,
      entity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity'])!,
      recordId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}record_id']),
      clientPayload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}client_payload'])!,
      serverPayload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}server_payload'])!,
      conflictStrategy: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}conflict_strategy'])!,
      resolution: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}resolution'])!,
      resolvedPayload: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}resolved_payload']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      resolvedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}resolved_at']),
    );
  }

  @override
  $SyncConflictsTable createAlias(String alias) {
    return $SyncConflictsTable(attachedDatabase, alias);
  }
}

class SyncConflict extends DataClass implements Insertable<SyncConflict> {
  final String id;
  final String queueEntryId;
  final String entity;
  final String? recordId;
  final String clientPayload;
  final String serverPayload;
  final String conflictStrategy;
  final String resolution;
  final String? resolvedPayload;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  const SyncConflict(
      {required this.id,
      required this.queueEntryId,
      required this.entity,
      this.recordId,
      required this.clientPayload,
      required this.serverPayload,
      required this.conflictStrategy,
      required this.resolution,
      this.resolvedPayload,
      required this.createdAt,
      this.resolvedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['queue_entry_id'] = Variable<String>(queueEntryId);
    map['entity'] = Variable<String>(entity);
    if (!nullToAbsent || recordId != null) {
      map['record_id'] = Variable<String>(recordId);
    }
    map['client_payload'] = Variable<String>(clientPayload);
    map['server_payload'] = Variable<String>(serverPayload);
    map['conflict_strategy'] = Variable<String>(conflictStrategy);
    map['resolution'] = Variable<String>(resolution);
    if (!nullToAbsent || resolvedPayload != null) {
      map['resolved_payload'] = Variable<String>(resolvedPayload);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || resolvedAt != null) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt);
    }
    return map;
  }

  SyncConflictsCompanion toCompanion(bool nullToAbsent) {
    return SyncConflictsCompanion(
      id: Value(id),
      queueEntryId: Value(queueEntryId),
      entity: Value(entity),
      recordId: recordId == null && nullToAbsent
          ? const Value.absent()
          : Value(recordId),
      clientPayload: Value(clientPayload),
      serverPayload: Value(serverPayload),
      conflictStrategy: Value(conflictStrategy),
      resolution: Value(resolution),
      resolvedPayload: resolvedPayload == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedPayload),
      createdAt: Value(createdAt),
      resolvedAt: resolvedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAt),
    );
  }

  factory SyncConflict.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncConflict(
      id: serializer.fromJson<String>(json['id']),
      queueEntryId: serializer.fromJson<String>(json['queueEntryId']),
      entity: serializer.fromJson<String>(json['entity']),
      recordId: serializer.fromJson<String?>(json['recordId']),
      clientPayload: serializer.fromJson<String>(json['clientPayload']),
      serverPayload: serializer.fromJson<String>(json['serverPayload']),
      conflictStrategy: serializer.fromJson<String>(json['conflictStrategy']),
      resolution: serializer.fromJson<String>(json['resolution']),
      resolvedPayload: serializer.fromJson<String?>(json['resolvedPayload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      resolvedAt: serializer.fromJson<DateTime?>(json['resolvedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'queueEntryId': serializer.toJson<String>(queueEntryId),
      'entity': serializer.toJson<String>(entity),
      'recordId': serializer.toJson<String?>(recordId),
      'clientPayload': serializer.toJson<String>(clientPayload),
      'serverPayload': serializer.toJson<String>(serverPayload),
      'conflictStrategy': serializer.toJson<String>(conflictStrategy),
      'resolution': serializer.toJson<String>(resolution),
      'resolvedPayload': serializer.toJson<String?>(resolvedPayload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'resolvedAt': serializer.toJson<DateTime?>(resolvedAt),
    };
  }

  SyncConflict copyWith(
          {String? id,
          String? queueEntryId,
          String? entity,
          Value<String?> recordId = const Value.absent(),
          String? clientPayload,
          String? serverPayload,
          String? conflictStrategy,
          String? resolution,
          Value<String?> resolvedPayload = const Value.absent(),
          DateTime? createdAt,
          Value<DateTime?> resolvedAt = const Value.absent()}) =>
      SyncConflict(
        id: id ?? this.id,
        queueEntryId: queueEntryId ?? this.queueEntryId,
        entity: entity ?? this.entity,
        recordId: recordId.present ? recordId.value : this.recordId,
        clientPayload: clientPayload ?? this.clientPayload,
        serverPayload: serverPayload ?? this.serverPayload,
        conflictStrategy: conflictStrategy ?? this.conflictStrategy,
        resolution: resolution ?? this.resolution,
        resolvedPayload: resolvedPayload.present
            ? resolvedPayload.value
            : this.resolvedPayload,
        createdAt: createdAt ?? this.createdAt,
        resolvedAt: resolvedAt.present ? resolvedAt.value : this.resolvedAt,
      );
  SyncConflict copyWithCompanion(SyncConflictsCompanion data) {
    return SyncConflict(
      id: data.id.present ? data.id.value : this.id,
      queueEntryId: data.queueEntryId.present
          ? data.queueEntryId.value
          : this.queueEntryId,
      entity: data.entity.present ? data.entity.value : this.entity,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      clientPayload: data.clientPayload.present
          ? data.clientPayload.value
          : this.clientPayload,
      serverPayload: data.serverPayload.present
          ? data.serverPayload.value
          : this.serverPayload,
      conflictStrategy: data.conflictStrategy.present
          ? data.conflictStrategy.value
          : this.conflictStrategy,
      resolution:
          data.resolution.present ? data.resolution.value : this.resolution,
      resolvedPayload: data.resolvedPayload.present
          ? data.resolvedPayload.value
          : this.resolvedPayload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      resolvedAt:
          data.resolvedAt.present ? data.resolvedAt.value : this.resolvedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflict(')
          ..write('id: $id, ')
          ..write('queueEntryId: $queueEntryId, ')
          ..write('entity: $entity, ')
          ..write('recordId: $recordId, ')
          ..write('clientPayload: $clientPayload, ')
          ..write('serverPayload: $serverPayload, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedPayload: $resolvedPayload, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      queueEntryId,
      entity,
      recordId,
      clientPayload,
      serverPayload,
      conflictStrategy,
      resolution,
      resolvedPayload,
      createdAt,
      resolvedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncConflict &&
          other.id == this.id &&
          other.queueEntryId == this.queueEntryId &&
          other.entity == this.entity &&
          other.recordId == this.recordId &&
          other.clientPayload == this.clientPayload &&
          other.serverPayload == this.serverPayload &&
          other.conflictStrategy == this.conflictStrategy &&
          other.resolution == this.resolution &&
          other.resolvedPayload == this.resolvedPayload &&
          other.createdAt == this.createdAt &&
          other.resolvedAt == this.resolvedAt);
}

class SyncConflictsCompanion extends UpdateCompanion<SyncConflict> {
  final Value<String> id;
  final Value<String> queueEntryId;
  final Value<String> entity;
  final Value<String?> recordId;
  final Value<String> clientPayload;
  final Value<String> serverPayload;
  final Value<String> conflictStrategy;
  final Value<String> resolution;
  final Value<String?> resolvedPayload;
  final Value<DateTime> createdAt;
  final Value<DateTime?> resolvedAt;
  final Value<int> rowid;
  const SyncConflictsCompanion({
    this.id = const Value.absent(),
    this.queueEntryId = const Value.absent(),
    this.entity = const Value.absent(),
    this.recordId = const Value.absent(),
    this.clientPayload = const Value.absent(),
    this.serverPayload = const Value.absent(),
    this.conflictStrategy = const Value.absent(),
    this.resolution = const Value.absent(),
    this.resolvedPayload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncConflictsCompanion.insert({
    required String id,
    required String queueEntryId,
    required String entity,
    this.recordId = const Value.absent(),
    required String clientPayload,
    required String serverPayload,
    required String conflictStrategy,
    this.resolution = const Value.absent(),
    this.resolvedPayload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        queueEntryId = Value(queueEntryId),
        entity = Value(entity),
        clientPayload = Value(clientPayload),
        serverPayload = Value(serverPayload),
        conflictStrategy = Value(conflictStrategy);
  static Insertable<SyncConflict> custom({
    Expression<String>? id,
    Expression<String>? queueEntryId,
    Expression<String>? entity,
    Expression<String>? recordId,
    Expression<String>? clientPayload,
    Expression<String>? serverPayload,
    Expression<String>? conflictStrategy,
    Expression<String>? resolution,
    Expression<String>? resolvedPayload,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? resolvedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (queueEntryId != null) 'queue_entry_id': queueEntryId,
      if (entity != null) 'entity': entity,
      if (recordId != null) 'record_id': recordId,
      if (clientPayload != null) 'client_payload': clientPayload,
      if (serverPayload != null) 'server_payload': serverPayload,
      if (conflictStrategy != null) 'conflict_strategy': conflictStrategy,
      if (resolution != null) 'resolution': resolution,
      if (resolvedPayload != null) 'resolved_payload': resolvedPayload,
      if (createdAt != null) 'created_at': createdAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncConflictsCompanion copyWith(
      {Value<String>? id,
      Value<String>? queueEntryId,
      Value<String>? entity,
      Value<String?>? recordId,
      Value<String>? clientPayload,
      Value<String>? serverPayload,
      Value<String>? conflictStrategy,
      Value<String>? resolution,
      Value<String?>? resolvedPayload,
      Value<DateTime>? createdAt,
      Value<DateTime?>? resolvedAt,
      Value<int>? rowid}) {
    return SyncConflictsCompanion(
      id: id ?? this.id,
      queueEntryId: queueEntryId ?? this.queueEntryId,
      entity: entity ?? this.entity,
      recordId: recordId ?? this.recordId,
      clientPayload: clientPayload ?? this.clientPayload,
      serverPayload: serverPayload ?? this.serverPayload,
      conflictStrategy: conflictStrategy ?? this.conflictStrategy,
      resolution: resolution ?? this.resolution,
      resolvedPayload: resolvedPayload ?? this.resolvedPayload,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (queueEntryId.present) {
      map['queue_entry_id'] = Variable<String>(queueEntryId.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (clientPayload.present) {
      map['client_payload'] = Variable<String>(clientPayload.value);
    }
    if (serverPayload.present) {
      map['server_payload'] = Variable<String>(serverPayload.value);
    }
    if (conflictStrategy.present) {
      map['conflict_strategy'] = Variable<String>(conflictStrategy.value);
    }
    if (resolution.present) {
      map['resolution'] = Variable<String>(resolution.value);
    }
    if (resolvedPayload.present) {
      map['resolved_payload'] = Variable<String>(resolvedPayload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(resolvedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncConflictsCompanion(')
          ..write('id: $id, ')
          ..write('queueEntryId: $queueEntryId, ')
          ..write('entity: $entity, ')
          ..write('recordId: $recordId, ')
          ..write('clientPayload: $clientPayload, ')
          ..write('serverPayload: $serverPayload, ')
          ..write('conflictStrategy: $conflictStrategy, ')
          ..write('resolution: $resolution, ')
          ..write('resolvedPayload: $resolvedPayload, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $TenantsTable tenants = $TenantsTable(this);
  late final $JobsTable jobs = $JobsTable(this);
  late final $JobApplicationsTable jobApplications =
      $JobApplicationsTable(this);
  late final $EventsTable events = $EventsTable(this);
  late final $GroupsTable groups = $GroupsTable(this);
  late final $GroupPostsTable groupPosts = $GroupPostsTable(this);
  late final $ConnectionsTable connections = $ConnectionsTable(this);
  late final $DmMessagesTable dmMessages = $DmMessagesTable(this);
  late final $MentorsTable mentors = $MentorsTable(this);
  late final $MentorshipRelationshipsTable mentorshipRelationships =
      $MentorshipRelationshipsTable(this);
  late final $NotificationsTable notifications = $NotificationsTable(this);
  late final $CompaniesTable companies = $CompaniesTable(this);
  late final $PlacementDrivesTable placementDrives =
      $PlacementDrivesTable(this);
  late final $AlumniGivingContributionsTable alumniGivingContributions =
      $AlumniGivingContributionsTable(this);
  late final $SyncMetadataTable syncMetadata = $SyncMetadataTable(this);
  late final $SyncQueueTable syncQueue = $SyncQueueTable(this);
  late final $SyncConflictsTable syncConflicts = $SyncConflictsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        profiles,
        tenants,
        jobs,
        jobApplications,
        events,
        groups,
        groupPosts,
        connections,
        dmMessages,
        mentors,
        mentorshipRelationships,
        notifications,
        companies,
        placementDrives,
        alumniGivingContributions,
        syncMetadata,
        syncQueue,
        syncConflicts
      ];
}

typedef $$ProfilesTableCreateCompanionBuilder = ProfilesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String email,
  Value<String?> firstName,
  Value<String?> lastName,
  Value<String?> fullName,
  Value<String?> avatarUrl,
  Value<int?> graduationYear,
  Value<String?> degree,
  Value<String?> major,
  Value<String?> currentCompany,
  Value<String?> currentPosition,
  Value<String?> location,
  Value<String?> bio,
  Value<String?> linkedinUrl,
  Value<String?> websiteUrl,
  Value<bool> isVerified,
  Value<bool> isMentor,
  Value<String?> mentorTopics,
  Value<String> mentorStatus,
  Value<String?> department,
  Value<String?> skills,
  Value<String?> accountType,
  Value<String?> tenantId,
  Value<String?> preferredLocale,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$ProfilesTableUpdateCompanionBuilder = ProfilesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> email,
  Value<String?> firstName,
  Value<String?> lastName,
  Value<String?> fullName,
  Value<String?> avatarUrl,
  Value<int?> graduationYear,
  Value<String?> degree,
  Value<String?> major,
  Value<String?> currentCompany,
  Value<String?> currentPosition,
  Value<String?> location,
  Value<String?> bio,
  Value<String?> linkedinUrl,
  Value<String?> websiteUrl,
  Value<bool> isVerified,
  Value<bool> isMentor,
  Value<String?> mentorTopics,
  Value<String> mentorStatus,
  Value<String?> department,
  Value<String?> skills,
  Value<String?> accountType,
  Value<String?> tenantId,
  Value<String?> preferredLocale,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get email => $composableBuilder(
      column: $table.email, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get firstName => $composableBuilder(
      column: $table.firstName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastName => $composableBuilder(
      column: $table.lastName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fullName => $composableBuilder(
      column: $table.fullName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get avatarUrl => $composableBuilder(
      column: $table.avatarUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get graduationYear => $composableBuilder(
      column: $table.graduationYear,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get degree => $composableBuilder(
      column: $table.degree, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get major => $composableBuilder(
      column: $table.major, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currentCompany => $composableBuilder(
      column: $table.currentCompany,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currentPosition => $composableBuilder(
      column: $table.currentPosition,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bio => $composableBuilder(
      column: $table.bio, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get websiteUrl => $composableBuilder(
      column: $table.websiteUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isMentor => $composableBuilder(
      column: $table.isMentor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mentorTopics => $composableBuilder(
      column: $table.mentorTopics, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mentorStatus => $composableBuilder(
      column: $table.mentorStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get department => $composableBuilder(
      column: $table.department, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get skills => $composableBuilder(
      column: $table.skills, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get preferredLocale => $composableBuilder(
      column: $table.preferredLocale,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get email => $composableBuilder(
      column: $table.email, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get firstName => $composableBuilder(
      column: $table.firstName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastName => $composableBuilder(
      column: $table.lastName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fullName => $composableBuilder(
      column: $table.fullName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get avatarUrl => $composableBuilder(
      column: $table.avatarUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get graduationYear => $composableBuilder(
      column: $table.graduationYear,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get degree => $composableBuilder(
      column: $table.degree, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get major => $composableBuilder(
      column: $table.major, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currentCompany => $composableBuilder(
      column: $table.currentCompany,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currentPosition => $composableBuilder(
      column: $table.currentPosition,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bio => $composableBuilder(
      column: $table.bio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get websiteUrl => $composableBuilder(
      column: $table.websiteUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isMentor => $composableBuilder(
      column: $table.isMentor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mentorTopics => $composableBuilder(
      column: $table.mentorTopics,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mentorStatus => $composableBuilder(
      column: $table.mentorStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get department => $composableBuilder(
      column: $table.department, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get skills => $composableBuilder(
      column: $table.skills, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get preferredLocale => $composableBuilder(
      column: $table.preferredLocale,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get firstName =>
      $composableBuilder(column: $table.firstName, builder: (column) => column);

  GeneratedColumn<String> get lastName =>
      $composableBuilder(column: $table.lastName, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => column);

  GeneratedColumn<int> get graduationYear => $composableBuilder(
      column: $table.graduationYear, builder: (column) => column);

  GeneratedColumn<String> get degree =>
      $composableBuilder(column: $table.degree, builder: (column) => column);

  GeneratedColumn<String> get major =>
      $composableBuilder(column: $table.major, builder: (column) => column);

  GeneratedColumn<String> get currentCompany => $composableBuilder(
      column: $table.currentCompany, builder: (column) => column);

  GeneratedColumn<String> get currentPosition => $composableBuilder(
      column: $table.currentPosition, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => column);

  GeneratedColumn<String> get websiteUrl => $composableBuilder(
      column: $table.websiteUrl, builder: (column) => column);

  GeneratedColumn<bool> get isVerified => $composableBuilder(
      column: $table.isVerified, builder: (column) => column);

  GeneratedColumn<bool> get isMentor =>
      $composableBuilder(column: $table.isMentor, builder: (column) => column);

  GeneratedColumn<String> get mentorTopics => $composableBuilder(
      column: $table.mentorTopics, builder: (column) => column);

  GeneratedColumn<String> get mentorStatus => $composableBuilder(
      column: $table.mentorStatus, builder: (column) => column);

  GeneratedColumn<String> get department => $composableBuilder(
      column: $table.department, builder: (column) => column);

  GeneratedColumn<String> get skills =>
      $composableBuilder(column: $table.skills, builder: (column) => column);

  GeneratedColumn<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get preferredLocale => $composableBuilder(
      column: $table.preferredLocale, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfilesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ProfilesTable,
    Profile,
    $$ProfilesTableFilterComposer,
    $$ProfilesTableOrderingComposer,
    $$ProfilesTableAnnotationComposer,
    $$ProfilesTableCreateCompanionBuilder,
    $$ProfilesTableUpdateCompanionBuilder,
    (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
    Profile,
    PrefetchHooks Function()> {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> email = const Value.absent(),
            Value<String?> firstName = const Value.absent(),
            Value<String?> lastName = const Value.absent(),
            Value<String?> fullName = const Value.absent(),
            Value<String?> avatarUrl = const Value.absent(),
            Value<int?> graduationYear = const Value.absent(),
            Value<String?> degree = const Value.absent(),
            Value<String?> major = const Value.absent(),
            Value<String?> currentCompany = const Value.absent(),
            Value<String?> currentPosition = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<String?> bio = const Value.absent(),
            Value<String?> linkedinUrl = const Value.absent(),
            Value<String?> websiteUrl = const Value.absent(),
            Value<bool> isVerified = const Value.absent(),
            Value<bool> isMentor = const Value.absent(),
            Value<String?> mentorTopics = const Value.absent(),
            Value<String> mentorStatus = const Value.absent(),
            Value<String?> department = const Value.absent(),
            Value<String?> skills = const Value.absent(),
            Value<String?> accountType = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<String?> preferredLocale = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfilesCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            email: email,
            firstName: firstName,
            lastName: lastName,
            fullName: fullName,
            avatarUrl: avatarUrl,
            graduationYear: graduationYear,
            degree: degree,
            major: major,
            currentCompany: currentCompany,
            currentPosition: currentPosition,
            location: location,
            bio: bio,
            linkedinUrl: linkedinUrl,
            websiteUrl: websiteUrl,
            isVerified: isVerified,
            isMentor: isMentor,
            mentorTopics: mentorTopics,
            mentorStatus: mentorStatus,
            department: department,
            skills: skills,
            accountType: accountType,
            tenantId: tenantId,
            preferredLocale: preferredLocale,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String email,
            Value<String?> firstName = const Value.absent(),
            Value<String?> lastName = const Value.absent(),
            Value<String?> fullName = const Value.absent(),
            Value<String?> avatarUrl = const Value.absent(),
            Value<int?> graduationYear = const Value.absent(),
            Value<String?> degree = const Value.absent(),
            Value<String?> major = const Value.absent(),
            Value<String?> currentCompany = const Value.absent(),
            Value<String?> currentPosition = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<String?> bio = const Value.absent(),
            Value<String?> linkedinUrl = const Value.absent(),
            Value<String?> websiteUrl = const Value.absent(),
            Value<bool> isVerified = const Value.absent(),
            Value<bool> isMentor = const Value.absent(),
            Value<String?> mentorTopics = const Value.absent(),
            Value<String> mentorStatus = const Value.absent(),
            Value<String?> department = const Value.absent(),
            Value<String?> skills = const Value.absent(),
            Value<String?> accountType = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<String?> preferredLocale = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfilesCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            email: email,
            firstName: firstName,
            lastName: lastName,
            fullName: fullName,
            avatarUrl: avatarUrl,
            graduationYear: graduationYear,
            degree: degree,
            major: major,
            currentCompany: currentCompany,
            currentPosition: currentPosition,
            location: location,
            bio: bio,
            linkedinUrl: linkedinUrl,
            websiteUrl: websiteUrl,
            isVerified: isVerified,
            isMentor: isMentor,
            mentorTopics: mentorTopics,
            mentorStatus: mentorStatus,
            department: department,
            skills: skills,
            accountType: accountType,
            tenantId: tenantId,
            preferredLocale: preferredLocale,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProfilesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ProfilesTable,
    Profile,
    $$ProfilesTableFilterComposer,
    $$ProfilesTableOrderingComposer,
    $$ProfilesTableAnnotationComposer,
    $$ProfilesTableCreateCompanionBuilder,
    $$ProfilesTableUpdateCompanionBuilder,
    (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
    Profile,
    PrefetchHooks Function()>;
typedef $$TenantsTableCreateCompanionBuilder = TenantsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String slug,
  required String name,
  Value<String?> domain,
  Value<String?> logoUrl,
  Value<String> primaryColor,
  Value<String> plan,
  Value<bool> isActive,
  Value<String?> settings,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$TenantsTableUpdateCompanionBuilder = TenantsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> slug,
  Value<String> name,
  Value<String?> domain,
  Value<String?> logoUrl,
  Value<String> primaryColor,
  Value<String> plan,
  Value<bool> isActive,
  Value<String?> settings,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$TenantsTableFilterComposer
    extends Composer<_$AppDatabase, $TenantsTable> {
  $$TenantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get slug => $composableBuilder(
      column: $table.slug, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get logoUrl => $composableBuilder(
      column: $table.logoUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get primaryColor => $composableBuilder(
      column: $table.primaryColor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get plan => $composableBuilder(
      column: $table.plan, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get settings => $composableBuilder(
      column: $table.settings, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TenantsTableOrderingComposer
    extends Composer<_$AppDatabase, $TenantsTable> {
  $$TenantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get slug => $composableBuilder(
      column: $table.slug, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get domain => $composableBuilder(
      column: $table.domain, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get logoUrl => $composableBuilder(
      column: $table.logoUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get primaryColor => $composableBuilder(
      column: $table.primaryColor,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get plan => $composableBuilder(
      column: $table.plan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get settings => $composableBuilder(
      column: $table.settings, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TenantsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TenantsTable> {
  $$TenantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get slug =>
      $composableBuilder(column: $table.slug, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get domain =>
      $composableBuilder(column: $table.domain, builder: (column) => column);

  GeneratedColumn<String> get logoUrl =>
      $composableBuilder(column: $table.logoUrl, builder: (column) => column);

  GeneratedColumn<String> get primaryColor => $composableBuilder(
      column: $table.primaryColor, builder: (column) => column);

  GeneratedColumn<String> get plan =>
      $composableBuilder(column: $table.plan, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get settings =>
      $composableBuilder(column: $table.settings, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TenantsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TenantsTable,
    Tenant,
    $$TenantsTableFilterComposer,
    $$TenantsTableOrderingComposer,
    $$TenantsTableAnnotationComposer,
    $$TenantsTableCreateCompanionBuilder,
    $$TenantsTableUpdateCompanionBuilder,
    (Tenant, BaseReferences<_$AppDatabase, $TenantsTable, Tenant>),
    Tenant,
    PrefetchHooks Function()> {
  $$TenantsTableTableManager(_$AppDatabase db, $TenantsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TenantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TenantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TenantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> slug = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> domain = const Value.absent(),
            Value<String?> logoUrl = const Value.absent(),
            Value<String> primaryColor = const Value.absent(),
            Value<String> plan = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<String?> settings = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TenantsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            slug: slug,
            name: name,
            domain: domain,
            logoUrl: logoUrl,
            primaryColor: primaryColor,
            plan: plan,
            isActive: isActive,
            settings: settings,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String slug,
            required String name,
            Value<String?> domain = const Value.absent(),
            Value<String?> logoUrl = const Value.absent(),
            Value<String> primaryColor = const Value.absent(),
            Value<String> plan = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<String?> settings = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              TenantsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            slug: slug,
            name: name,
            domain: domain,
            logoUrl: logoUrl,
            primaryColor: primaryColor,
            plan: plan,
            isActive: isActive,
            settings: settings,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TenantsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TenantsTable,
    Tenant,
    $$TenantsTableFilterComposer,
    $$TenantsTableOrderingComposer,
    $$TenantsTableAnnotationComposer,
    $$TenantsTableCreateCompanionBuilder,
    $$TenantsTableUpdateCompanionBuilder,
    (Tenant, BaseReferences<_$AppDatabase, $TenantsTable, Tenant>),
    Tenant,
    PrefetchHooks Function()>;
typedef $$JobsTableCreateCompanionBuilder = JobsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String title,
  Value<String?> companyName,
  required String location,
  Value<String?> jobType,
  Value<String?> description,
  Value<String?> requirements,
  Value<String?> salaryRange,
  Value<String?> applicationUrl,
  Value<String?> contactEmail,
  Value<DateTime?> expiresAt,
  Value<String?> postedBy,
  Value<bool> isActive,
  Value<bool> isApproved,
  Value<String> approvalStatus,
  Value<String?> industry,
  Value<String?> experienceLevel,
  Value<String?> educationRequired,
  Value<String?> tenantId,
  Value<DateTime?> deadline,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<bool> isBookmarked,
  Value<int> rowid,
});
typedef $$JobsTableUpdateCompanionBuilder = JobsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> title,
  Value<String?> companyName,
  Value<String> location,
  Value<String?> jobType,
  Value<String?> description,
  Value<String?> requirements,
  Value<String?> salaryRange,
  Value<String?> applicationUrl,
  Value<String?> contactEmail,
  Value<DateTime?> expiresAt,
  Value<String?> postedBy,
  Value<bool> isActive,
  Value<bool> isApproved,
  Value<String> approvalStatus,
  Value<String?> industry,
  Value<String?> experienceLevel,
  Value<String?> educationRequired,
  Value<String?> tenantId,
  Value<DateTime?> deadline,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<bool> isBookmarked,
  Value<int> rowid,
});

class $$JobsTableFilterComposer extends Composer<_$AppDatabase, $JobsTable> {
  $$JobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyName => $composableBuilder(
      column: $table.companyName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jobType => $composableBuilder(
      column: $table.jobType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get requirements => $composableBuilder(
      column: $table.requirements, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get salaryRange => $composableBuilder(
      column: $table.salaryRange, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get applicationUrl => $composableBuilder(
      column: $table.applicationUrl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contactEmail => $composableBuilder(
      column: $table.contactEmail, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
      column: $table.expiresAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get postedBy => $composableBuilder(
      column: $table.postedBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get industry => $composableBuilder(
      column: $table.industry, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get experienceLevel => $composableBuilder(
      column: $table.experienceLevel,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get educationRequired => $composableBuilder(
      column: $table.educationRequired,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deadline => $composableBuilder(
      column: $table.deadline, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isBookmarked => $composableBuilder(
      column: $table.isBookmarked, builder: (column) => ColumnFilters(column));
}

class $$JobsTableOrderingComposer extends Composer<_$AppDatabase, $JobsTable> {
  $$JobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyName => $composableBuilder(
      column: $table.companyName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jobType => $composableBuilder(
      column: $table.jobType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get requirements => $composableBuilder(
      column: $table.requirements,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get salaryRange => $composableBuilder(
      column: $table.salaryRange, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get applicationUrl => $composableBuilder(
      column: $table.applicationUrl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contactEmail => $composableBuilder(
      column: $table.contactEmail,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
      column: $table.expiresAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get postedBy => $composableBuilder(
      column: $table.postedBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get industry => $composableBuilder(
      column: $table.industry, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get experienceLevel => $composableBuilder(
      column: $table.experienceLevel,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get educationRequired => $composableBuilder(
      column: $table.educationRequired,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deadline => $composableBuilder(
      column: $table.deadline, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isBookmarked => $composableBuilder(
      column: $table.isBookmarked,
      builder: (column) => ColumnOrderings(column));
}

class $$JobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $JobsTable> {
  $$JobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get companyName => $composableBuilder(
      column: $table.companyName, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get jobType =>
      $composableBuilder(column: $table.jobType, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get requirements => $composableBuilder(
      column: $table.requirements, builder: (column) => column);

  GeneratedColumn<String> get salaryRange => $composableBuilder(
      column: $table.salaryRange, builder: (column) => column);

  GeneratedColumn<String> get applicationUrl => $composableBuilder(
      column: $table.applicationUrl, builder: (column) => column);

  GeneratedColumn<String> get contactEmail => $composableBuilder(
      column: $table.contactEmail, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get postedBy =>
      $composableBuilder(column: $table.postedBy, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => column);

  GeneratedColumn<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus, builder: (column) => column);

  GeneratedColumn<String> get industry =>
      $composableBuilder(column: $table.industry, builder: (column) => column);

  GeneratedColumn<String> get experienceLevel => $composableBuilder(
      column: $table.experienceLevel, builder: (column) => column);

  GeneratedColumn<String> get educationRequired => $composableBuilder(
      column: $table.educationRequired, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get isBookmarked => $composableBuilder(
      column: $table.isBookmarked, builder: (column) => column);
}

class $$JobsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $JobsTable,
    Job,
    $$JobsTableFilterComposer,
    $$JobsTableOrderingComposer,
    $$JobsTableAnnotationComposer,
    $$JobsTableCreateCompanionBuilder,
    $$JobsTableUpdateCompanionBuilder,
    (Job, BaseReferences<_$AppDatabase, $JobsTable, Job>),
    Job,
    PrefetchHooks Function()> {
  $$JobsTableTableManager(_$AppDatabase db, $JobsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> companyName = const Value.absent(),
            Value<String> location = const Value.absent(),
            Value<String?> jobType = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> requirements = const Value.absent(),
            Value<String?> salaryRange = const Value.absent(),
            Value<String?> applicationUrl = const Value.absent(),
            Value<String?> contactEmail = const Value.absent(),
            Value<DateTime?> expiresAt = const Value.absent(),
            Value<String?> postedBy = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<bool> isApproved = const Value.absent(),
            Value<String> approvalStatus = const Value.absent(),
            Value<String?> industry = const Value.absent(),
            Value<String?> experienceLevel = const Value.absent(),
            Value<String?> educationRequired = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> deadline = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<bool> isBookmarked = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              JobsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            title: title,
            companyName: companyName,
            location: location,
            jobType: jobType,
            description: description,
            requirements: requirements,
            salaryRange: salaryRange,
            applicationUrl: applicationUrl,
            contactEmail: contactEmail,
            expiresAt: expiresAt,
            postedBy: postedBy,
            isActive: isActive,
            isApproved: isApproved,
            approvalStatus: approvalStatus,
            industry: industry,
            experienceLevel: experienceLevel,
            educationRequired: educationRequired,
            tenantId: tenantId,
            deadline: deadline,
            createdAt: createdAt,
            updatedAt: updatedAt,
            isBookmarked: isBookmarked,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String title,
            Value<String?> companyName = const Value.absent(),
            required String location,
            Value<String?> jobType = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> requirements = const Value.absent(),
            Value<String?> salaryRange = const Value.absent(),
            Value<String?> applicationUrl = const Value.absent(),
            Value<String?> contactEmail = const Value.absent(),
            Value<DateTime?> expiresAt = const Value.absent(),
            Value<String?> postedBy = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<bool> isApproved = const Value.absent(),
            Value<String> approvalStatus = const Value.absent(),
            Value<String?> industry = const Value.absent(),
            Value<String?> experienceLevel = const Value.absent(),
            Value<String?> educationRequired = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> deadline = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<bool> isBookmarked = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              JobsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            title: title,
            companyName: companyName,
            location: location,
            jobType: jobType,
            description: description,
            requirements: requirements,
            salaryRange: salaryRange,
            applicationUrl: applicationUrl,
            contactEmail: contactEmail,
            expiresAt: expiresAt,
            postedBy: postedBy,
            isActive: isActive,
            isApproved: isApproved,
            approvalStatus: approvalStatus,
            industry: industry,
            experienceLevel: experienceLevel,
            educationRequired: educationRequired,
            tenantId: tenantId,
            deadline: deadline,
            createdAt: createdAt,
            updatedAt: updatedAt,
            isBookmarked: isBookmarked,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$JobsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $JobsTable,
    Job,
    $$JobsTableFilterComposer,
    $$JobsTableOrderingComposer,
    $$JobsTableAnnotationComposer,
    $$JobsTableCreateCompanionBuilder,
    $$JobsTableUpdateCompanionBuilder,
    (Job, BaseReferences<_$AppDatabase, $JobsTable, Job>),
    Job,
    PrefetchHooks Function()>;
typedef $$JobApplicationsTableCreateCompanionBuilder = JobApplicationsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> jobId,
  Value<String?> applicantId,
  Value<String?> resumeUrl,
  Value<String?> coverLetter,
  Value<String> status,
  Value<String> placementStatus,
  Value<String?> rejectionReason,
  Value<DateTime?> interviewScheduledAt,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<DateTime?> lastStatusChangedAt,
  Value<int> rowid,
});
typedef $$JobApplicationsTableUpdateCompanionBuilder = JobApplicationsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> jobId,
  Value<String?> applicantId,
  Value<String?> resumeUrl,
  Value<String?> coverLetter,
  Value<String> status,
  Value<String> placementStatus,
  Value<String?> rejectionReason,
  Value<DateTime?> interviewScheduledAt,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<DateTime?> lastStatusChangedAt,
  Value<int> rowid,
});

class $$JobApplicationsTableFilterComposer
    extends Composer<_$AppDatabase, $JobApplicationsTable> {
  $$JobApplicationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get jobId => $composableBuilder(
      column: $table.jobId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get applicantId => $composableBuilder(
      column: $table.applicantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resumeUrl => $composableBuilder(
      column: $table.resumeUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coverLetter => $composableBuilder(
      column: $table.coverLetter, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get placementStatus => $composableBuilder(
      column: $table.placementStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rejectionReason => $composableBuilder(
      column: $table.rejectionReason,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get interviewScheduledAt => $composableBuilder(
      column: $table.interviewScheduledAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastStatusChangedAt => $composableBuilder(
      column: $table.lastStatusChangedAt,
      builder: (column) => ColumnFilters(column));
}

class $$JobApplicationsTableOrderingComposer
    extends Composer<_$AppDatabase, $JobApplicationsTable> {
  $$JobApplicationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get jobId => $composableBuilder(
      column: $table.jobId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get applicantId => $composableBuilder(
      column: $table.applicantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resumeUrl => $composableBuilder(
      column: $table.resumeUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coverLetter => $composableBuilder(
      column: $table.coverLetter, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get placementStatus => $composableBuilder(
      column: $table.placementStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rejectionReason => $composableBuilder(
      column: $table.rejectionReason,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get interviewScheduledAt => $composableBuilder(
      column: $table.interviewScheduledAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastStatusChangedAt => $composableBuilder(
      column: $table.lastStatusChangedAt,
      builder: (column) => ColumnOrderings(column));
}

class $$JobApplicationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $JobApplicationsTable> {
  $$JobApplicationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get jobId =>
      $composableBuilder(column: $table.jobId, builder: (column) => column);

  GeneratedColumn<String> get applicantId => $composableBuilder(
      column: $table.applicantId, builder: (column) => column);

  GeneratedColumn<String> get resumeUrl =>
      $composableBuilder(column: $table.resumeUrl, builder: (column) => column);

  GeneratedColumn<String> get coverLetter => $composableBuilder(
      column: $table.coverLetter, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get placementStatus => $composableBuilder(
      column: $table.placementStatus, builder: (column) => column);

  GeneratedColumn<String> get rejectionReason => $composableBuilder(
      column: $table.rejectionReason, builder: (column) => column);

  GeneratedColumn<DateTime> get interviewScheduledAt => $composableBuilder(
      column: $table.interviewScheduledAt, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastStatusChangedAt => $composableBuilder(
      column: $table.lastStatusChangedAt, builder: (column) => column);
}

class $$JobApplicationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $JobApplicationsTable,
    JobApplication,
    $$JobApplicationsTableFilterComposer,
    $$JobApplicationsTableOrderingComposer,
    $$JobApplicationsTableAnnotationComposer,
    $$JobApplicationsTableCreateCompanionBuilder,
    $$JobApplicationsTableUpdateCompanionBuilder,
    (
      JobApplication,
      BaseReferences<_$AppDatabase, $JobApplicationsTable, JobApplication>
    ),
    JobApplication,
    PrefetchHooks Function()> {
  $$JobApplicationsTableTableManager(
      _$AppDatabase db, $JobApplicationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JobApplicationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JobApplicationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JobApplicationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> jobId = const Value.absent(),
            Value<String?> applicantId = const Value.absent(),
            Value<String?> resumeUrl = const Value.absent(),
            Value<String?> coverLetter = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> placementStatus = const Value.absent(),
            Value<String?> rejectionReason = const Value.absent(),
            Value<DateTime?> interviewScheduledAt = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<DateTime?> lastStatusChangedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              JobApplicationsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            jobId: jobId,
            applicantId: applicantId,
            resumeUrl: resumeUrl,
            coverLetter: coverLetter,
            status: status,
            placementStatus: placementStatus,
            rejectionReason: rejectionReason,
            interviewScheduledAt: interviewScheduledAt,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            lastStatusChangedAt: lastStatusChangedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> jobId = const Value.absent(),
            Value<String?> applicantId = const Value.absent(),
            Value<String?> resumeUrl = const Value.absent(),
            Value<String?> coverLetter = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> placementStatus = const Value.absent(),
            Value<String?> rejectionReason = const Value.absent(),
            Value<DateTime?> interviewScheduledAt = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<DateTime?> lastStatusChangedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              JobApplicationsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            jobId: jobId,
            applicantId: applicantId,
            resumeUrl: resumeUrl,
            coverLetter: coverLetter,
            status: status,
            placementStatus: placementStatus,
            rejectionReason: rejectionReason,
            interviewScheduledAt: interviewScheduledAt,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            lastStatusChangedAt: lastStatusChangedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$JobApplicationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $JobApplicationsTable,
    JobApplication,
    $$JobApplicationsTableFilterComposer,
    $$JobApplicationsTableOrderingComposer,
    $$JobApplicationsTableAnnotationComposer,
    $$JobApplicationsTableCreateCompanionBuilder,
    $$JobApplicationsTableUpdateCompanionBuilder,
    (
      JobApplication,
      BaseReferences<_$AppDatabase, $JobApplicationsTable, JobApplication>
    ),
    JobApplication,
    PrefetchHooks Function()>;
typedef $$EventsTableCreateCompanionBuilder = EventsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String title,
  Value<String?> description,
  required DateTime startDate,
  required DateTime endDate,
  Value<String?> venue,
  Value<bool> isVirtual,
  Value<String?> virtualLink,
  Value<String?> organizerId,
  Value<String?> featuredImageUrl,
  Value<bool> isFeatured,
  Value<String> category,
  Value<int?> maxAttendees,
  Value<bool> isPublished,
  Value<String?> slug,
  Value<String> eventType,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$EventsTableUpdateCompanionBuilder = EventsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> title,
  Value<String?> description,
  Value<DateTime> startDate,
  Value<DateTime> endDate,
  Value<String?> venue,
  Value<bool> isVirtual,
  Value<String?> virtualLink,
  Value<String?> organizerId,
  Value<String?> featuredImageUrl,
  Value<bool> isFeatured,
  Value<String> category,
  Value<int?> maxAttendees,
  Value<bool> isPublished,
  Value<String?> slug,
  Value<String> eventType,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get venue => $composableBuilder(
      column: $table.venue, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isVirtual => $composableBuilder(
      column: $table.isVirtual, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get virtualLink => $composableBuilder(
      column: $table.virtualLink, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get organizerId => $composableBuilder(
      column: $table.organizerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get featuredImageUrl => $composableBuilder(
      column: $table.featuredImageUrl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFeatured => $composableBuilder(
      column: $table.isFeatured, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get maxAttendees => $composableBuilder(
      column: $table.maxAttendees, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPublished => $composableBuilder(
      column: $table.isPublished, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get slug => $composableBuilder(
      column: $table.slug, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get eventType => $composableBuilder(
      column: $table.eventType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get venue => $composableBuilder(
      column: $table.venue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isVirtual => $composableBuilder(
      column: $table.isVirtual, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get virtualLink => $composableBuilder(
      column: $table.virtualLink, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get organizerId => $composableBuilder(
      column: $table.organizerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get featuredImageUrl => $composableBuilder(
      column: $table.featuredImageUrl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFeatured => $composableBuilder(
      column: $table.isFeatured, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get maxAttendees => $composableBuilder(
      column: $table.maxAttendees,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPublished => $composableBuilder(
      column: $table.isPublished, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get slug => $composableBuilder(
      column: $table.slug, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get eventType => $composableBuilder(
      column: $table.eventType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<String> get venue =>
      $composableBuilder(column: $table.venue, builder: (column) => column);

  GeneratedColumn<bool> get isVirtual =>
      $composableBuilder(column: $table.isVirtual, builder: (column) => column);

  GeneratedColumn<String> get virtualLink => $composableBuilder(
      column: $table.virtualLink, builder: (column) => column);

  GeneratedColumn<String> get organizerId => $composableBuilder(
      column: $table.organizerId, builder: (column) => column);

  GeneratedColumn<String> get featuredImageUrl => $composableBuilder(
      column: $table.featuredImageUrl, builder: (column) => column);

  GeneratedColumn<bool> get isFeatured => $composableBuilder(
      column: $table.isFeatured, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get maxAttendees => $composableBuilder(
      column: $table.maxAttendees, builder: (column) => column);

  GeneratedColumn<bool> get isPublished => $composableBuilder(
      column: $table.isPublished, builder: (column) => column);

  GeneratedColumn<String> get slug =>
      $composableBuilder(column: $table.slug, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EventsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $EventsTable,
    Event,
    $$EventsTableFilterComposer,
    $$EventsTableOrderingComposer,
    $$EventsTableAnnotationComposer,
    $$EventsTableCreateCompanionBuilder,
    $$EventsTableUpdateCompanionBuilder,
    (Event, BaseReferences<_$AppDatabase, $EventsTable, Event>),
    Event,
    PrefetchHooks Function()> {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<DateTime> startDate = const Value.absent(),
            Value<DateTime> endDate = const Value.absent(),
            Value<String?> venue = const Value.absent(),
            Value<bool> isVirtual = const Value.absent(),
            Value<String?> virtualLink = const Value.absent(),
            Value<String?> organizerId = const Value.absent(),
            Value<String?> featuredImageUrl = const Value.absent(),
            Value<bool> isFeatured = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<int?> maxAttendees = const Value.absent(),
            Value<bool> isPublished = const Value.absent(),
            Value<String?> slug = const Value.absent(),
            Value<String> eventType = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              EventsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            title: title,
            description: description,
            startDate: startDate,
            endDate: endDate,
            venue: venue,
            isVirtual: isVirtual,
            virtualLink: virtualLink,
            organizerId: organizerId,
            featuredImageUrl: featuredImageUrl,
            isFeatured: isFeatured,
            category: category,
            maxAttendees: maxAttendees,
            isPublished: isPublished,
            slug: slug,
            eventType: eventType,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String title,
            Value<String?> description = const Value.absent(),
            required DateTime startDate,
            required DateTime endDate,
            Value<String?> venue = const Value.absent(),
            Value<bool> isVirtual = const Value.absent(),
            Value<String?> virtualLink = const Value.absent(),
            Value<String?> organizerId = const Value.absent(),
            Value<String?> featuredImageUrl = const Value.absent(),
            Value<bool> isFeatured = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<int?> maxAttendees = const Value.absent(),
            Value<bool> isPublished = const Value.absent(),
            Value<String?> slug = const Value.absent(),
            Value<String> eventType = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              EventsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            title: title,
            description: description,
            startDate: startDate,
            endDate: endDate,
            venue: venue,
            isVirtual: isVirtual,
            virtualLink: virtualLink,
            organizerId: organizerId,
            featuredImageUrl: featuredImageUrl,
            isFeatured: isFeatured,
            category: category,
            maxAttendees: maxAttendees,
            isPublished: isPublished,
            slug: slug,
            eventType: eventType,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$EventsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $EventsTable,
    Event,
    $$EventsTableFilterComposer,
    $$EventsTableOrderingComposer,
    $$EventsTableAnnotationComposer,
    $$EventsTableCreateCompanionBuilder,
    $$EventsTableUpdateCompanionBuilder,
    (Event, BaseReferences<_$AppDatabase, $EventsTable, Event>),
    Event,
    PrefetchHooks Function()>;
typedef $$GroupsTableCreateCompanionBuilder = GroupsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String name,
  Value<String?> description,
  Value<String?> createdBy,
  Value<bool> isPrivate,
  Value<String?> groupAvatarUrl,
  Value<bool> isApproved,
  Value<String> approvalStatus,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$GroupsTableUpdateCompanionBuilder = GroupsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> name,
  Value<String?> description,
  Value<String?> createdBy,
  Value<bool> isPrivate,
  Value<String?> groupAvatarUrl,
  Value<bool> isApproved,
  Value<String> approvalStatus,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$GroupsTableFilterComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy => $composableBuilder(
      column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPrivate => $composableBuilder(
      column: $table.isPrivate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupAvatarUrl => $composableBuilder(
      column: $table.groupAvatarUrl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$GroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy => $composableBuilder(
      column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPrivate => $composableBuilder(
      column: $table.isPrivate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupAvatarUrl => $composableBuilder(
      column: $table.groupAvatarUrl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$GroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<bool> get isPrivate =>
      $composableBuilder(column: $table.isPrivate, builder: (column) => column);

  GeneratedColumn<String> get groupAvatarUrl => $composableBuilder(
      column: $table.groupAvatarUrl, builder: (column) => column);

  GeneratedColumn<bool> get isApproved => $composableBuilder(
      column: $table.isApproved, builder: (column) => column);

  GeneratedColumn<String> get approvalStatus => $composableBuilder(
      column: $table.approvalStatus, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$GroupsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $GroupsTable,
    Group,
    $$GroupsTableFilterComposer,
    $$GroupsTableOrderingComposer,
    $$GroupsTableAnnotationComposer,
    $$GroupsTableCreateCompanionBuilder,
    $$GroupsTableUpdateCompanionBuilder,
    (Group, BaseReferences<_$AppDatabase, $GroupsTable, Group>),
    Group,
    PrefetchHooks Function()> {
  $$GroupsTableTableManager(_$AppDatabase db, $GroupsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String?> createdBy = const Value.absent(),
            Value<bool> isPrivate = const Value.absent(),
            Value<String?> groupAvatarUrl = const Value.absent(),
            Value<bool> isApproved = const Value.absent(),
            Value<String> approvalStatus = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            name: name,
            description: description,
            createdBy: createdBy,
            isPrivate: isPrivate,
            groupAvatarUrl: groupAvatarUrl,
            isApproved: isApproved,
            approvalStatus: approvalStatus,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String name,
            Value<String?> description = const Value.absent(),
            Value<String?> createdBy = const Value.absent(),
            Value<bool> isPrivate = const Value.absent(),
            Value<String?> groupAvatarUrl = const Value.absent(),
            Value<bool> isApproved = const Value.absent(),
            Value<String> approvalStatus = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            name: name,
            description: description,
            createdBy: createdBy,
            isPrivate: isPrivate,
            groupAvatarUrl: groupAvatarUrl,
            isApproved: isApproved,
            approvalStatus: approvalStatus,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$GroupsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $GroupsTable,
    Group,
    $$GroupsTableFilterComposer,
    $$GroupsTableOrderingComposer,
    $$GroupsTableAnnotationComposer,
    $$GroupsTableCreateCompanionBuilder,
    $$GroupsTableUpdateCompanionBuilder,
    (Group, BaseReferences<_$AppDatabase, $GroupsTable, Group>),
    Group,
    PrefetchHooks Function()>;
typedef $$GroupPostsTableCreateCompanionBuilder = GroupPostsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  required String groupId,
  Value<String?> authorId,
  Value<String?> authorName,
  Value<String?> authorAvatarUrl,
  Value<String?> parentPostId,
  required String title,
  Value<String?> content,
  Value<String> visibility,
  Value<bool> isPinned,
  Value<String> status,
  Value<int> commentCount,
  Value<int> likeCount,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$GroupPostsTableUpdateCompanionBuilder = GroupPostsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String> groupId,
  Value<String?> authorId,
  Value<String?> authorName,
  Value<String?> authorAvatarUrl,
  Value<String?> parentPostId,
  Value<String> title,
  Value<String?> content,
  Value<String> visibility,
  Value<bool> isPinned,
  Value<String> status,
  Value<int> commentCount,
  Value<int> likeCount,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$GroupPostsTableFilterComposer
    extends Composer<_$AppDatabase, $GroupPostsTable> {
  $$GroupPostsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupId => $composableBuilder(
      column: $table.groupId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorName => $composableBuilder(
      column: $table.authorName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get authorAvatarUrl => $composableBuilder(
      column: $table.authorAvatarUrl,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get parentPostId => $composableBuilder(
      column: $table.parentPostId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get visibility => $composableBuilder(
      column: $table.visibility, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get commentCount => $composableBuilder(
      column: $table.commentCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get likeCount => $composableBuilder(
      column: $table.likeCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$GroupPostsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupPostsTable> {
  $$GroupPostsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupId => $composableBuilder(
      column: $table.groupId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorId => $composableBuilder(
      column: $table.authorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorName => $composableBuilder(
      column: $table.authorName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get authorAvatarUrl => $composableBuilder(
      column: $table.authorAvatarUrl,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get parentPostId => $composableBuilder(
      column: $table.parentPostId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get content => $composableBuilder(
      column: $table.content, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get visibility => $composableBuilder(
      column: $table.visibility, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPinned => $composableBuilder(
      column: $table.isPinned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get commentCount => $composableBuilder(
      column: $table.commentCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get likeCount => $composableBuilder(
      column: $table.likeCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$GroupPostsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupPostsTable> {
  $$GroupPostsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get authorName => $composableBuilder(
      column: $table.authorName, builder: (column) => column);

  GeneratedColumn<String> get authorAvatarUrl => $composableBuilder(
      column: $table.authorAvatarUrl, builder: (column) => column);

  GeneratedColumn<String> get parentPostId => $composableBuilder(
      column: $table.parentPostId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get visibility => $composableBuilder(
      column: $table.visibility, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get commentCount => $composableBuilder(
      column: $table.commentCount, builder: (column) => column);

  GeneratedColumn<int> get likeCount =>
      $composableBuilder(column: $table.likeCount, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$GroupPostsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $GroupPostsTable,
    GroupPost,
    $$GroupPostsTableFilterComposer,
    $$GroupPostsTableOrderingComposer,
    $$GroupPostsTableAnnotationComposer,
    $$GroupPostsTableCreateCompanionBuilder,
    $$GroupPostsTableUpdateCompanionBuilder,
    (GroupPost, BaseReferences<_$AppDatabase, $GroupPostsTable, GroupPost>),
    GroupPost,
    PrefetchHooks Function()> {
  $$GroupPostsTableTableManager(_$AppDatabase db, $GroupPostsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupPostsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupPostsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupPostsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String> groupId = const Value.absent(),
            Value<String?> authorId = const Value.absent(),
            Value<String?> authorName = const Value.absent(),
            Value<String?> authorAvatarUrl = const Value.absent(),
            Value<String?> parentPostId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String?> content = const Value.absent(),
            Value<String> visibility = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<int> commentCount = const Value.absent(),
            Value<int> likeCount = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupPostsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            groupId: groupId,
            authorId: authorId,
            authorName: authorName,
            authorAvatarUrl: authorAvatarUrl,
            parentPostId: parentPostId,
            title: title,
            content: content,
            visibility: visibility,
            isPinned: isPinned,
            status: status,
            commentCount: commentCount,
            likeCount: likeCount,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            required String groupId,
            Value<String?> authorId = const Value.absent(),
            Value<String?> authorName = const Value.absent(),
            Value<String?> authorAvatarUrl = const Value.absent(),
            Value<String?> parentPostId = const Value.absent(),
            required String title,
            Value<String?> content = const Value.absent(),
            Value<String> visibility = const Value.absent(),
            Value<bool> isPinned = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<int> commentCount = const Value.absent(),
            Value<int> likeCount = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              GroupPostsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            groupId: groupId,
            authorId: authorId,
            authorName: authorName,
            authorAvatarUrl: authorAvatarUrl,
            parentPostId: parentPostId,
            title: title,
            content: content,
            visibility: visibility,
            isPinned: isPinned,
            status: status,
            commentCount: commentCount,
            likeCount: likeCount,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$GroupPostsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $GroupPostsTable,
    GroupPost,
    $$GroupPostsTableFilterComposer,
    $$GroupPostsTableOrderingComposer,
    $$GroupPostsTableAnnotationComposer,
    $$GroupPostsTableCreateCompanionBuilder,
    $$GroupPostsTableUpdateCompanionBuilder,
    (GroupPost, BaseReferences<_$AppDatabase, $GroupPostsTable, GroupPost>),
    GroupPost,
    PrefetchHooks Function()>;
typedef $$ConnectionsTableCreateCompanionBuilder = ConnectionsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> requesterId,
  Value<String?> addresseeId,
  Value<String> status,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$ConnectionsTableUpdateCompanionBuilder = ConnectionsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> requesterId,
  Value<String?> addresseeId,
  Value<String> status,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$ConnectionsTableFilterComposer
    extends Composer<_$AppDatabase, $ConnectionsTable> {
  $$ConnectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get requesterId => $composableBuilder(
      column: $table.requesterId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get addresseeId => $composableBuilder(
      column: $table.addresseeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ConnectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConnectionsTable> {
  $$ConnectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get requesterId => $composableBuilder(
      column: $table.requesterId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get addresseeId => $composableBuilder(
      column: $table.addresseeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ConnectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConnectionsTable> {
  $$ConnectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get requesterId => $composableBuilder(
      column: $table.requesterId, builder: (column) => column);

  GeneratedColumn<String> get addresseeId => $composableBuilder(
      column: $table.addresseeId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ConnectionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ConnectionsTable,
    Connection,
    $$ConnectionsTableFilterComposer,
    $$ConnectionsTableOrderingComposer,
    $$ConnectionsTableAnnotationComposer,
    $$ConnectionsTableCreateCompanionBuilder,
    $$ConnectionsTableUpdateCompanionBuilder,
    (Connection, BaseReferences<_$AppDatabase, $ConnectionsTable, Connection>),
    Connection,
    PrefetchHooks Function()> {
  $$ConnectionsTableTableManager(_$AppDatabase db, $ConnectionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConnectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConnectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConnectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> requesterId = const Value.absent(),
            Value<String?> addresseeId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConnectionsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            requesterId: requesterId,
            addresseeId: addresseeId,
            status: status,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> requesterId = const Value.absent(),
            Value<String?> addresseeId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConnectionsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            requesterId: requesterId,
            addresseeId: addresseeId,
            status: status,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ConnectionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ConnectionsTable,
    Connection,
    $$ConnectionsTableFilterComposer,
    $$ConnectionsTableOrderingComposer,
    $$ConnectionsTableAnnotationComposer,
    $$ConnectionsTableCreateCompanionBuilder,
    $$ConnectionsTableUpdateCompanionBuilder,
    (Connection, BaseReferences<_$AppDatabase, $ConnectionsTable, Connection>),
    Connection,
    PrefetchHooks Function()>;
typedef $$DmMessagesTableCreateCompanionBuilder = DmMessagesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> senderId,
  Value<String?> recipientId,
  Value<String?> body,
  Value<bool> isRead,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});
typedef $$DmMessagesTableUpdateCompanionBuilder = DmMessagesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> senderId,
  Value<String?> recipientId,
  Value<String?> body,
  Value<bool> isRead,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});

class $$DmMessagesTableFilterComposer
    extends Composer<_$AppDatabase, $DmMessagesTable> {
  $$DmMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get senderId => $composableBuilder(
      column: $table.senderId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get recipientId => $composableBuilder(
      column: $table.recipientId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$DmMessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $DmMessagesTable> {
  $$DmMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get senderId => $composableBuilder(
      column: $table.senderId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get recipientId => $composableBuilder(
      column: $table.recipientId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$DmMessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DmMessagesTable> {
  $$DmMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<String> get recipientId => $composableBuilder(
      column: $table.recipientId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DmMessagesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DmMessagesTable,
    DmMessage,
    $$DmMessagesTableFilterComposer,
    $$DmMessagesTableOrderingComposer,
    $$DmMessagesTableAnnotationComposer,
    $$DmMessagesTableCreateCompanionBuilder,
    $$DmMessagesTableUpdateCompanionBuilder,
    (DmMessage, BaseReferences<_$AppDatabase, $DmMessagesTable, DmMessage>),
    DmMessage,
    PrefetchHooks Function()> {
  $$DmMessagesTableTableManager(_$AppDatabase db, $DmMessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DmMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DmMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DmMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> senderId = const Value.absent(),
            Value<String?> recipientId = const Value.absent(),
            Value<String?> body = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              DmMessagesCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            senderId: senderId,
            recipientId: recipientId,
            body: body,
            isRead: isRead,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> senderId = const Value.absent(),
            Value<String?> recipientId = const Value.absent(),
            Value<String?> body = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              DmMessagesCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            senderId: senderId,
            recipientId: recipientId,
            body: body,
            isRead: isRead,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DmMessagesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DmMessagesTable,
    DmMessage,
    $$DmMessagesTableFilterComposer,
    $$DmMessagesTableOrderingComposer,
    $$DmMessagesTableAnnotationComposer,
    $$DmMessagesTableCreateCompanionBuilder,
    $$DmMessagesTableUpdateCompanionBuilder,
    (DmMessage, BaseReferences<_$AppDatabase, $DmMessagesTable, DmMessage>),
    DmMessage,
    PrefetchHooks Function()>;
typedef $$MentorsTableCreateCompanionBuilder = MentorsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> profileId,
  Value<String?> expertise,
  Value<String?> bio,
  Value<bool> isActive,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$MentorsTableUpdateCompanionBuilder = MentorsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> profileId,
  Value<String?> expertise,
  Value<String?> bio,
  Value<bool> isActive,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$MentorsTableFilterComposer
    extends Composer<_$AppDatabase, $MentorsTable> {
  $$MentorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get profileId => $composableBuilder(
      column: $table.profileId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expertise => $composableBuilder(
      column: $table.expertise, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bio => $composableBuilder(
      column: $table.bio, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MentorsTableOrderingComposer
    extends Composer<_$AppDatabase, $MentorsTable> {
  $$MentorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get profileId => $composableBuilder(
      column: $table.profileId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expertise => $composableBuilder(
      column: $table.expertise, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bio => $composableBuilder(
      column: $table.bio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MentorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MentorsTable> {
  $$MentorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get profileId =>
      $composableBuilder(column: $table.profileId, builder: (column) => column);

  GeneratedColumn<String> get expertise =>
      $composableBuilder(column: $table.expertise, builder: (column) => column);

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MentorsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MentorsTable,
    Mentor,
    $$MentorsTableFilterComposer,
    $$MentorsTableOrderingComposer,
    $$MentorsTableAnnotationComposer,
    $$MentorsTableCreateCompanionBuilder,
    $$MentorsTableUpdateCompanionBuilder,
    (Mentor, BaseReferences<_$AppDatabase, $MentorsTable, Mentor>),
    Mentor,
    PrefetchHooks Function()> {
  $$MentorsTableTableManager(_$AppDatabase db, $MentorsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MentorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MentorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MentorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> profileId = const Value.absent(),
            Value<String?> expertise = const Value.absent(),
            Value<String?> bio = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MentorsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            profileId: profileId,
            expertise: expertise,
            bio: bio,
            isActive: isActive,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> profileId = const Value.absent(),
            Value<String?> expertise = const Value.absent(),
            Value<String?> bio = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MentorsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            profileId: profileId,
            expertise: expertise,
            bio: bio,
            isActive: isActive,
            tenantId: tenantId,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MentorsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MentorsTable,
    Mentor,
    $$MentorsTableFilterComposer,
    $$MentorsTableOrderingComposer,
    $$MentorsTableAnnotationComposer,
    $$MentorsTableCreateCompanionBuilder,
    $$MentorsTableUpdateCompanionBuilder,
    (Mentor, BaseReferences<_$AppDatabase, $MentorsTable, Mentor>),
    Mentor,
    PrefetchHooks Function()>;
typedef $$MentorshipRelationshipsTableCreateCompanionBuilder
    = MentorshipRelationshipsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> mentorId,
  Value<String?> menteeId,
  Value<String> status,
  Value<String?> topics,
  Value<DateTime?> startDate,
  Value<DateTime?> endDate,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});
typedef $$MentorshipRelationshipsTableUpdateCompanionBuilder
    = MentorshipRelationshipsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> mentorId,
  Value<String?> menteeId,
  Value<String> status,
  Value<String?> topics,
  Value<DateTime?> startDate,
  Value<DateTime?> endDate,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
  Value<int> rowid,
});

class $$MentorshipRelationshipsTableFilterComposer
    extends Composer<_$AppDatabase, $MentorshipRelationshipsTable> {
  $$MentorshipRelationshipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mentorId => $composableBuilder(
      column: $table.mentorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get menteeId => $composableBuilder(
      column: $table.menteeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get topics => $composableBuilder(
      column: $table.topics, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MentorshipRelationshipsTableOrderingComposer
    extends Composer<_$AppDatabase, $MentorshipRelationshipsTable> {
  $$MentorshipRelationshipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mentorId => $composableBuilder(
      column: $table.mentorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get menteeId => $composableBuilder(
      column: $table.menteeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get topics => $composableBuilder(
      column: $table.topics, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startDate => $composableBuilder(
      column: $table.startDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MentorshipRelationshipsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MentorshipRelationshipsTable> {
  $$MentorshipRelationshipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mentorId =>
      $composableBuilder(column: $table.mentorId, builder: (column) => column);

  GeneratedColumn<String> get menteeId =>
      $composableBuilder(column: $table.menteeId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get topics =>
      $composableBuilder(column: $table.topics, builder: (column) => column);

  GeneratedColumn<DateTime> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MentorshipRelationshipsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MentorshipRelationshipsTable,
    MentorshipRelationship,
    $$MentorshipRelationshipsTableFilterComposer,
    $$MentorshipRelationshipsTableOrderingComposer,
    $$MentorshipRelationshipsTableAnnotationComposer,
    $$MentorshipRelationshipsTableCreateCompanionBuilder,
    $$MentorshipRelationshipsTableUpdateCompanionBuilder,
    (
      MentorshipRelationship,
      BaseReferences<_$AppDatabase, $MentorshipRelationshipsTable,
          MentorshipRelationship>
    ),
    MentorshipRelationship,
    PrefetchHooks Function()> {
  $$MentorshipRelationshipsTableTableManager(
      _$AppDatabase db, $MentorshipRelationshipsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MentorshipRelationshipsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$MentorshipRelationshipsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MentorshipRelationshipsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> mentorId = const Value.absent(),
            Value<String?> menteeId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> topics = const Value.absent(),
            Value<DateTime?> startDate = const Value.absent(),
            Value<DateTime?> endDate = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MentorshipRelationshipsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            mentorId: mentorId,
            menteeId: menteeId,
            status: status,
            topics: topics,
            startDate: startDate,
            endDate: endDate,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> mentorId = const Value.absent(),
            Value<String?> menteeId = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> topics = const Value.absent(),
            Value<DateTime?> startDate = const Value.absent(),
            Value<DateTime?> endDate = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MentorshipRelationshipsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            mentorId: mentorId,
            menteeId: menteeId,
            status: status,
            topics: topics,
            startDate: startDate,
            endDate: endDate,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MentorshipRelationshipsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $MentorshipRelationshipsTable,
        MentorshipRelationship,
        $$MentorshipRelationshipsTableFilterComposer,
        $$MentorshipRelationshipsTableOrderingComposer,
        $$MentorshipRelationshipsTableAnnotationComposer,
        $$MentorshipRelationshipsTableCreateCompanionBuilder,
        $$MentorshipRelationshipsTableUpdateCompanionBuilder,
        (
          MentorshipRelationship,
          BaseReferences<_$AppDatabase, $MentorshipRelationshipsTable,
              MentorshipRelationship>
        ),
        MentorshipRelationship,
        PrefetchHooks Function()>;
typedef $$NotificationsTableCreateCompanionBuilder = NotificationsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> userId,
  Value<String?> type,
  Value<String?> title,
  Value<String?> body,
  Value<String?> linkUrl,
  Value<bool> isRead,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});
typedef $$NotificationsTableUpdateCompanionBuilder = NotificationsCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> userId,
  Value<String?> type,
  Value<String?> title,
  Value<String?> body,
  Value<String?> linkUrl,
  Value<bool> isRead,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});

class $$NotificationsTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get linkUrl => $composableBuilder(
      column: $table.linkUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$NotificationsTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get linkUrl => $composableBuilder(
      column: $table.linkUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isRead => $composableBuilder(
      column: $table.isRead, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$NotificationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationsTable> {
  $$NotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get linkUrl =>
      $composableBuilder(column: $table.linkUrl, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$NotificationsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $NotificationsTable,
    Notification,
    $$NotificationsTableFilterComposer,
    $$NotificationsTableOrderingComposer,
    $$NotificationsTableAnnotationComposer,
    $$NotificationsTableCreateCompanionBuilder,
    $$NotificationsTableUpdateCompanionBuilder,
    (
      Notification,
      BaseReferences<_$AppDatabase, $NotificationsTable, Notification>
    ),
    Notification,
    PrefetchHooks Function()> {
  $$NotificationsTableTableManager(_$AppDatabase db, $NotificationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> userId = const Value.absent(),
            Value<String?> type = const Value.absent(),
            Value<String?> title = const Value.absent(),
            Value<String?> body = const Value.absent(),
            Value<String?> linkUrl = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              NotificationsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            userId: userId,
            type: type,
            title: title,
            body: body,
            linkUrl: linkUrl,
            isRead: isRead,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> userId = const Value.absent(),
            Value<String?> type = const Value.absent(),
            Value<String?> title = const Value.absent(),
            Value<String?> body = const Value.absent(),
            Value<String?> linkUrl = const Value.absent(),
            Value<bool> isRead = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              NotificationsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            userId: userId,
            type: type,
            title: title,
            body: body,
            linkUrl: linkUrl,
            isRead: isRead,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$NotificationsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $NotificationsTable,
    Notification,
    $$NotificationsTableFilterComposer,
    $$NotificationsTableOrderingComposer,
    $$NotificationsTableAnnotationComposer,
    $$NotificationsTableCreateCompanionBuilder,
    $$NotificationsTableUpdateCompanionBuilder,
    (
      Notification,
      BaseReferences<_$AppDatabase, $NotificationsTable, Notification>
    ),
    Notification,
    PrefetchHooks Function()>;
typedef $$CompaniesTableCreateCompanionBuilder = CompaniesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> name,
  Value<String?> industry,
  Value<String?> location,
  Value<String?> website,
  Value<String?> linkedinUrl,
  Value<String?> logoUrl,
  Value<String?> verificationStatus,
  Value<String?> relationshipStatus,
  Value<String?> createdBy,
  Value<bool> isPublic,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});
typedef $$CompaniesTableUpdateCompanionBuilder = CompaniesCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> name,
  Value<String?> industry,
  Value<String?> location,
  Value<String?> website,
  Value<String?> linkedinUrl,
  Value<String?> logoUrl,
  Value<String?> verificationStatus,
  Value<String?> relationshipStatus,
  Value<String?> createdBy,
  Value<bool> isPublic,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});

class $$CompaniesTableFilterComposer
    extends Composer<_$AppDatabase, $CompaniesTable> {
  $$CompaniesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get industry => $composableBuilder(
      column: $table.industry, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get website => $composableBuilder(
      column: $table.website, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get logoUrl => $composableBuilder(
      column: $table.logoUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relationshipStatus => $composableBuilder(
      column: $table.relationshipStatus,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdBy => $composableBuilder(
      column: $table.createdBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPublic => $composableBuilder(
      column: $table.isPublic, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$CompaniesTableOrderingComposer
    extends Composer<_$AppDatabase, $CompaniesTable> {
  $$CompaniesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get industry => $composableBuilder(
      column: $table.industry, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get website => $composableBuilder(
      column: $table.website, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get logoUrl => $composableBuilder(
      column: $table.logoUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relationshipStatus => $composableBuilder(
      column: $table.relationshipStatus,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdBy => $composableBuilder(
      column: $table.createdBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPublic => $composableBuilder(
      column: $table.isPublic, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$CompaniesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CompaniesTable> {
  $$CompaniesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get industry =>
      $composableBuilder(column: $table.industry, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<String> get website =>
      $composableBuilder(column: $table.website, builder: (column) => column);

  GeneratedColumn<String> get linkedinUrl => $composableBuilder(
      column: $table.linkedinUrl, builder: (column) => column);

  GeneratedColumn<String> get logoUrl =>
      $composableBuilder(column: $table.logoUrl, builder: (column) => column);

  GeneratedColumn<String> get verificationStatus => $composableBuilder(
      column: $table.verificationStatus, builder: (column) => column);

  GeneratedColumn<String> get relationshipStatus => $composableBuilder(
      column: $table.relationshipStatus, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<bool> get isPublic =>
      $composableBuilder(column: $table.isPublic, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CompaniesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CompaniesTable,
    Company,
    $$CompaniesTableFilterComposer,
    $$CompaniesTableOrderingComposer,
    $$CompaniesTableAnnotationComposer,
    $$CompaniesTableCreateCompanionBuilder,
    $$CompaniesTableUpdateCompanionBuilder,
    (Company, BaseReferences<_$AppDatabase, $CompaniesTable, Company>),
    Company,
    PrefetchHooks Function()> {
  $$CompaniesTableTableManager(_$AppDatabase db, $CompaniesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CompaniesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CompaniesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CompaniesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> name = const Value.absent(),
            Value<String?> industry = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<String?> website = const Value.absent(),
            Value<String?> linkedinUrl = const Value.absent(),
            Value<String?> logoUrl = const Value.absent(),
            Value<String?> verificationStatus = const Value.absent(),
            Value<String?> relationshipStatus = const Value.absent(),
            Value<String?> createdBy = const Value.absent(),
            Value<bool> isPublic = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CompaniesCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            name: name,
            industry: industry,
            location: location,
            website: website,
            linkedinUrl: linkedinUrl,
            logoUrl: logoUrl,
            verificationStatus: verificationStatus,
            relationshipStatus: relationshipStatus,
            createdBy: createdBy,
            isPublic: isPublic,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> name = const Value.absent(),
            Value<String?> industry = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<String?> website = const Value.absent(),
            Value<String?> linkedinUrl = const Value.absent(),
            Value<String?> logoUrl = const Value.absent(),
            Value<String?> verificationStatus = const Value.absent(),
            Value<String?> relationshipStatus = const Value.absent(),
            Value<String?> createdBy = const Value.absent(),
            Value<bool> isPublic = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CompaniesCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            name: name,
            industry: industry,
            location: location,
            website: website,
            linkedinUrl: linkedinUrl,
            logoUrl: logoUrl,
            verificationStatus: verificationStatus,
            relationshipStatus: relationshipStatus,
            createdBy: createdBy,
            isPublic: isPublic,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CompaniesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CompaniesTable,
    Company,
    $$CompaniesTableFilterComposer,
    $$CompaniesTableOrderingComposer,
    $$CompaniesTableAnnotationComposer,
    $$CompaniesTableCreateCompanionBuilder,
    $$CompaniesTableUpdateCompanionBuilder,
    (Company, BaseReferences<_$AppDatabase, $CompaniesTable, Company>),
    Company,
    PrefetchHooks Function()>;
typedef $$PlacementDrivesTableCreateCompanionBuilder = PlacementDrivesCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> companyId,
  Value<String?> title,
  Value<String?> description,
  Value<String> status,
  Value<DateTime?> driveDate,
  Value<String?> location,
  Value<int> eligibleCount,
  Value<int> placedCount,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});
typedef $$PlacementDrivesTableUpdateCompanionBuilder = PlacementDrivesCompanion
    Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> companyId,
  Value<String?> title,
  Value<String?> description,
  Value<String> status,
  Value<DateTime?> driveDate,
  Value<String?> location,
  Value<int> eligibleCount,
  Value<int> placedCount,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});

class $$PlacementDrivesTableFilterComposer
    extends Composer<_$AppDatabase, $PlacementDrivesTable> {
  $$PlacementDrivesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get driveDate => $composableBuilder(
      column: $table.driveDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get eligibleCount => $composableBuilder(
      column: $table.eligibleCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get placedCount => $composableBuilder(
      column: $table.placedCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$PlacementDrivesTableOrderingComposer
    extends Composer<_$AppDatabase, $PlacementDrivesTable> {
  $$PlacementDrivesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get companyId => $composableBuilder(
      column: $table.companyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get driveDate => $composableBuilder(
      column: $table.driveDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get location => $composableBuilder(
      column: $table.location, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get eligibleCount => $composableBuilder(
      column: $table.eligibleCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get placedCount => $composableBuilder(
      column: $table.placedCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$PlacementDrivesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlacementDrivesTable> {
  $$PlacementDrivesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get companyId =>
      $composableBuilder(column: $table.companyId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get driveDate =>
      $composableBuilder(column: $table.driveDate, builder: (column) => column);

  GeneratedColumn<String> get location =>
      $composableBuilder(column: $table.location, builder: (column) => column);

  GeneratedColumn<int> get eligibleCount => $composableBuilder(
      column: $table.eligibleCount, builder: (column) => column);

  GeneratedColumn<int> get placedCount => $composableBuilder(
      column: $table.placedCount, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PlacementDrivesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PlacementDrivesTable,
    PlacementDrive,
    $$PlacementDrivesTableFilterComposer,
    $$PlacementDrivesTableOrderingComposer,
    $$PlacementDrivesTableAnnotationComposer,
    $$PlacementDrivesTableCreateCompanionBuilder,
    $$PlacementDrivesTableUpdateCompanionBuilder,
    (
      PlacementDrive,
      BaseReferences<_$AppDatabase, $PlacementDrivesTable, PlacementDrive>
    ),
    PlacementDrive,
    PrefetchHooks Function()> {
  $$PlacementDrivesTableTableManager(
      _$AppDatabase db, $PlacementDrivesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlacementDrivesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlacementDrivesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlacementDrivesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> companyId = const Value.absent(),
            Value<String?> title = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> driveDate = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<int> eligibleCount = const Value.absent(),
            Value<int> placedCount = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlacementDrivesCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            companyId: companyId,
            title: title,
            description: description,
            status: status,
            driveDate: driveDate,
            location: location,
            eligibleCount: eligibleCount,
            placedCount: placedCount,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> companyId = const Value.absent(),
            Value<String?> title = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<DateTime?> driveDate = const Value.absent(),
            Value<String?> location = const Value.absent(),
            Value<int> eligibleCount = const Value.absent(),
            Value<int> placedCount = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PlacementDrivesCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            companyId: companyId,
            title: title,
            description: description,
            status: status,
            driveDate: driveDate,
            location: location,
            eligibleCount: eligibleCount,
            placedCount: placedCount,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PlacementDrivesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PlacementDrivesTable,
    PlacementDrive,
    $$PlacementDrivesTableFilterComposer,
    $$PlacementDrivesTableOrderingComposer,
    $$PlacementDrivesTableAnnotationComposer,
    $$PlacementDrivesTableCreateCompanionBuilder,
    $$PlacementDrivesTableUpdateCompanionBuilder,
    (
      PlacementDrive,
      BaseReferences<_$AppDatabase, $PlacementDrivesTable, PlacementDrive>
    ),
    PlacementDrive,
    PrefetchHooks Function()>;
typedef $$AlumniGivingContributionsTableCreateCompanionBuilder
    = AlumniGivingContributionsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  required String id,
  Value<String?> userId,
  Value<String?> campaignId,
  Value<String?> amount,
  Value<String> currency,
  Value<String> status,
  Value<String?> paymentMethod,
  Value<DateTime?> contributedAt,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});
typedef $$AlumniGivingContributionsTableUpdateCompanionBuilder
    = AlumniGivingContributionsCompanion Function({
  Value<int> version,
  Value<String> syncStatus,
  Value<DateTime?> deletedAt,
  Value<String> id,
  Value<String?> userId,
  Value<String?> campaignId,
  Value<String?> amount,
  Value<String> currency,
  Value<String> status,
  Value<String?> paymentMethod,
  Value<DateTime?> contributedAt,
  Value<String?> tenantId,
  Value<DateTime?> createdAt,
  Value<int> rowid,
});

class $$AlumniGivingContributionsTableFilterComposer
    extends Composer<_$AppDatabase, $AlumniGivingContributionsTable> {
  $$AlumniGivingContributionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get campaignId => $composableBuilder(
      column: $table.campaignId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get contributedAt => $composableBuilder(
      column: $table.contributedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$AlumniGivingContributionsTableOrderingComposer
    extends Composer<_$AppDatabase, $AlumniGivingContributionsTable> {
  $$AlumniGivingContributionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get version => $composableBuilder(
      column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get campaignId => $composableBuilder(
      column: $table.campaignId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get contributedAt => $composableBuilder(
      column: $table.contributedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tenantId => $composableBuilder(
      column: $table.tenantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$AlumniGivingContributionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlumniGivingContributionsTable> {
  $$AlumniGivingContributionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
      column: $table.syncStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get campaignId => $composableBuilder(
      column: $table.campaignId, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<DateTime> get contributedAt => $composableBuilder(
      column: $table.contributedAt, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$AlumniGivingContributionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AlumniGivingContributionsTable,
    AlumniGivingContribution,
    $$AlumniGivingContributionsTableFilterComposer,
    $$AlumniGivingContributionsTableOrderingComposer,
    $$AlumniGivingContributionsTableAnnotationComposer,
    $$AlumniGivingContributionsTableCreateCompanionBuilder,
    $$AlumniGivingContributionsTableUpdateCompanionBuilder,
    (
      AlumniGivingContribution,
      BaseReferences<_$AppDatabase, $AlumniGivingContributionsTable,
          AlumniGivingContribution>
    ),
    AlumniGivingContribution,
    PrefetchHooks Function()> {
  $$AlumniGivingContributionsTableTableManager(
      _$AppDatabase db, $AlumniGivingContributionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlumniGivingContributionsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$AlumniGivingContributionsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlumniGivingContributionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            Value<String> id = const Value.absent(),
            Value<String?> userId = const Value.absent(),
            Value<String?> campaignId = const Value.absent(),
            Value<String?> amount = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> paymentMethod = const Value.absent(),
            Value<DateTime?> contributedAt = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AlumniGivingContributionsCompanion(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            userId: userId,
            campaignId: campaignId,
            amount: amount,
            currency: currency,
            status: status,
            paymentMethod: paymentMethod,
            contributedAt: contributedAt,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<int> version = const Value.absent(),
            Value<String> syncStatus = const Value.absent(),
            Value<DateTime?> deletedAt = const Value.absent(),
            required String id,
            Value<String?> userId = const Value.absent(),
            Value<String?> campaignId = const Value.absent(),
            Value<String?> amount = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> paymentMethod = const Value.absent(),
            Value<DateTime?> contributedAt = const Value.absent(),
            Value<String?> tenantId = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AlumniGivingContributionsCompanion.insert(
            version: version,
            syncStatus: syncStatus,
            deletedAt: deletedAt,
            id: id,
            userId: userId,
            campaignId: campaignId,
            amount: amount,
            currency: currency,
            status: status,
            paymentMethod: paymentMethod,
            contributedAt: contributedAt,
            tenantId: tenantId,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AlumniGivingContributionsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $AlumniGivingContributionsTable,
        AlumniGivingContribution,
        $$AlumniGivingContributionsTableFilterComposer,
        $$AlumniGivingContributionsTableOrderingComposer,
        $$AlumniGivingContributionsTableAnnotationComposer,
        $$AlumniGivingContributionsTableCreateCompanionBuilder,
        $$AlumniGivingContributionsTableUpdateCompanionBuilder,
        (
          AlumniGivingContribution,
          BaseReferences<_$AppDatabase, $AlumniGivingContributionsTable,
              AlumniGivingContribution>
        ),
        AlumniGivingContribution,
        PrefetchHooks Function()>;
typedef $$SyncMetadataTableCreateCompanionBuilder = SyncMetadataCompanion
    Function({
  required String entity,
  Value<DateTime?> lastSyncedAt,
  Value<String?> lastSyncedCursor,
  Value<int> rowid,
});
typedef $$SyncMetadataTableUpdateCompanionBuilder = SyncMetadataCompanion
    Function({
  Value<String> entity,
  Value<DateTime?> lastSyncedAt,
  Value<String?> lastSyncedCursor,
  Value<int> rowid,
});

class $$SyncMetadataTableFilterComposer
    extends Composer<_$AppDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastSyncedCursor => $composableBuilder(
      column: $table.lastSyncedCursor,
      builder: (column) => ColumnFilters(column));
}

class $$SyncMetadataTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastSyncedCursor => $composableBuilder(
      column: $table.lastSyncedCursor,
      builder: (column) => ColumnOrderings(column));
}

class $$SyncMetadataTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncMetadataTable> {
  $$SyncMetadataTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
      column: $table.lastSyncedAt, builder: (column) => column);

  GeneratedColumn<String> get lastSyncedCursor => $composableBuilder(
      column: $table.lastSyncedCursor, builder: (column) => column);
}

class $$SyncMetadataTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncMetadataTable,
    SyncMetadataData,
    $$SyncMetadataTableFilterComposer,
    $$SyncMetadataTableOrderingComposer,
    $$SyncMetadataTableAnnotationComposer,
    $$SyncMetadataTableCreateCompanionBuilder,
    $$SyncMetadataTableUpdateCompanionBuilder,
    (
      SyncMetadataData,
      BaseReferences<_$AppDatabase, $SyncMetadataTable, SyncMetadataData>
    ),
    SyncMetadataData,
    PrefetchHooks Function()> {
  $$SyncMetadataTableTableManager(_$AppDatabase db, $SyncMetadataTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetadataTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetadataTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetadataTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> entity = const Value.absent(),
            Value<DateTime?> lastSyncedAt = const Value.absent(),
            Value<String?> lastSyncedCursor = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetadataCompanion(
            entity: entity,
            lastSyncedAt: lastSyncedAt,
            lastSyncedCursor: lastSyncedCursor,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String entity,
            Value<DateTime?> lastSyncedAt = const Value.absent(),
            Value<String?> lastSyncedCursor = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetadataCompanion.insert(
            entity: entity,
            lastSyncedAt: lastSyncedAt,
            lastSyncedCursor: lastSyncedCursor,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncMetadataTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncMetadataTable,
    SyncMetadataData,
    $$SyncMetadataTableFilterComposer,
    $$SyncMetadataTableOrderingComposer,
    $$SyncMetadataTableAnnotationComposer,
    $$SyncMetadataTableCreateCompanionBuilder,
    $$SyncMetadataTableUpdateCompanionBuilder,
    (
      SyncMetadataData,
      BaseReferences<_$AppDatabase, $SyncMetadataTable, SyncMetadataData>
    ),
    SyncMetadataData,
    PrefetchHooks Function()>;
typedef $$SyncQueueTableCreateCompanionBuilder = SyncQueueCompanion Function({
  required String id,
  required String entity,
  required String operation,
  Value<String?> recordId,
  required String payload,
  Value<String> status,
  Value<int> attempts,
  Value<int> retryCount,
  Value<DateTime?> nextRunAt,
  Value<String?> conflictStrategy,
  Value<int> priority,
  Value<String?> lastError,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$SyncQueueTableUpdateCompanionBuilder = SyncQueueCompanion Function({
  Value<String> id,
  Value<String> entity,
  Value<String> operation,
  Value<String?> recordId,
  Value<String> payload,
  Value<String> status,
  Value<int> attempts,
  Value<int> retryCount,
  Value<DateTime?> nextRunAt,
  Value<String?> conflictStrategy,
  Value<int> priority,
  Value<String?> lastError,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$SyncQueueTableFilterComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get operation => $composableBuilder(
      column: $table.operation, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get recordId => $composableBuilder(
      column: $table.recordId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get nextRunAt => $composableBuilder(
      column: $table.nextRunAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get operation => $composableBuilder(
      column: $table.operation, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get recordId => $composableBuilder(
      column: $table.recordId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get nextRunAt => $composableBuilder(
      column: $table.nextRunAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get priority => $composableBuilder(
      column: $table.priority, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
      column: $table.retryCount, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRunAt =>
      $composableBuilder(column: $table.nextRunAt, builder: (column) => column);

  GeneratedColumn<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncQueueTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncQueueTable,
    SyncQueueData,
    $$SyncQueueTableFilterComposer,
    $$SyncQueueTableOrderingComposer,
    $$SyncQueueTableAnnotationComposer,
    $$SyncQueueTableCreateCompanionBuilder,
    $$SyncQueueTableUpdateCompanionBuilder,
    (
      SyncQueueData,
      BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueData>
    ),
    SyncQueueData,
    PrefetchHooks Function()> {
  $$SyncQueueTableTableManager(_$AppDatabase db, $SyncQueueTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> entity = const Value.absent(),
            Value<String> operation = const Value.absent(),
            Value<String?> recordId = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<int> retryCount = const Value.absent(),
            Value<DateTime?> nextRunAt = const Value.absent(),
            Value<String?> conflictStrategy = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncQueueCompanion(
            id: id,
            entity: entity,
            operation: operation,
            recordId: recordId,
            payload: payload,
            status: status,
            attempts: attempts,
            retryCount: retryCount,
            nextRunAt: nextRunAt,
            conflictStrategy: conflictStrategy,
            priority: priority,
            lastError: lastError,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String entity,
            required String operation,
            Value<String?> recordId = const Value.absent(),
            required String payload,
            Value<String> status = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<int> retryCount = const Value.absent(),
            Value<DateTime?> nextRunAt = const Value.absent(),
            Value<String?> conflictStrategy = const Value.absent(),
            Value<int> priority = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncQueueCompanion.insert(
            id: id,
            entity: entity,
            operation: operation,
            recordId: recordId,
            payload: payload,
            status: status,
            attempts: attempts,
            retryCount: retryCount,
            nextRunAt: nextRunAt,
            conflictStrategy: conflictStrategy,
            priority: priority,
            lastError: lastError,
            createdAt: createdAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncQueueTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncQueueTable,
    SyncQueueData,
    $$SyncQueueTableFilterComposer,
    $$SyncQueueTableOrderingComposer,
    $$SyncQueueTableAnnotationComposer,
    $$SyncQueueTableCreateCompanionBuilder,
    $$SyncQueueTableUpdateCompanionBuilder,
    (
      SyncQueueData,
      BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueData>
    ),
    SyncQueueData,
    PrefetchHooks Function()>;
typedef $$SyncConflictsTableCreateCompanionBuilder = SyncConflictsCompanion
    Function({
  required String id,
  required String queueEntryId,
  required String entity,
  Value<String?> recordId,
  required String clientPayload,
  required String serverPayload,
  required String conflictStrategy,
  Value<String> resolution,
  Value<String?> resolvedPayload,
  Value<DateTime> createdAt,
  Value<DateTime?> resolvedAt,
  Value<int> rowid,
});
typedef $$SyncConflictsTableUpdateCompanionBuilder = SyncConflictsCompanion
    Function({
  Value<String> id,
  Value<String> queueEntryId,
  Value<String> entity,
  Value<String?> recordId,
  Value<String> clientPayload,
  Value<String> serverPayload,
  Value<String> conflictStrategy,
  Value<String> resolution,
  Value<String?> resolvedPayload,
  Value<DateTime> createdAt,
  Value<DateTime?> resolvedAt,
  Value<int> rowid,
});

class $$SyncConflictsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get queueEntryId => $composableBuilder(
      column: $table.queueEntryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get recordId => $composableBuilder(
      column: $table.recordId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get clientPayload => $composableBuilder(
      column: $table.clientPayload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get serverPayload => $composableBuilder(
      column: $table.serverPayload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resolution => $composableBuilder(
      column: $table.resolution, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get resolvedPayload => $composableBuilder(
      column: $table.resolvedPayload,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncConflictsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get queueEntryId => $composableBuilder(
      column: $table.queueEntryId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get recordId => $composableBuilder(
      column: $table.recordId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get clientPayload => $composableBuilder(
      column: $table.clientPayload,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get serverPayload => $composableBuilder(
      column: $table.serverPayload,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolution => $composableBuilder(
      column: $table.resolution, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolvedPayload => $composableBuilder(
      column: $table.resolvedPayload,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncConflictsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncConflictsTable> {
  $$SyncConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get queueEntryId => $composableBuilder(
      column: $table.queueEntryId, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get clientPayload => $composableBuilder(
      column: $table.clientPayload, builder: (column) => column);

  GeneratedColumn<String> get serverPayload => $composableBuilder(
      column: $table.serverPayload, builder: (column) => column);

  GeneratedColumn<String> get conflictStrategy => $composableBuilder(
      column: $table.conflictStrategy, builder: (column) => column);

  GeneratedColumn<String> get resolution => $composableBuilder(
      column: $table.resolution, builder: (column) => column);

  GeneratedColumn<String> get resolvedPayload => $composableBuilder(
      column: $table.resolvedPayload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get resolvedAt => $composableBuilder(
      column: $table.resolvedAt, builder: (column) => column);
}

class $$SyncConflictsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncConflictsTable,
    SyncConflict,
    $$SyncConflictsTableFilterComposer,
    $$SyncConflictsTableOrderingComposer,
    $$SyncConflictsTableAnnotationComposer,
    $$SyncConflictsTableCreateCompanionBuilder,
    $$SyncConflictsTableUpdateCompanionBuilder,
    (
      SyncConflict,
      BaseReferences<_$AppDatabase, $SyncConflictsTable, SyncConflict>
    ),
    SyncConflict,
    PrefetchHooks Function()> {
  $$SyncConflictsTableTableManager(_$AppDatabase db, $SyncConflictsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> queueEntryId = const Value.absent(),
            Value<String> entity = const Value.absent(),
            Value<String?> recordId = const Value.absent(),
            Value<String> clientPayload = const Value.absent(),
            Value<String> serverPayload = const Value.absent(),
            Value<String> conflictStrategy = const Value.absent(),
            Value<String> resolution = const Value.absent(),
            Value<String?> resolvedPayload = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> resolvedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncConflictsCompanion(
            id: id,
            queueEntryId: queueEntryId,
            entity: entity,
            recordId: recordId,
            clientPayload: clientPayload,
            serverPayload: serverPayload,
            conflictStrategy: conflictStrategy,
            resolution: resolution,
            resolvedPayload: resolvedPayload,
            createdAt: createdAt,
            resolvedAt: resolvedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String queueEntryId,
            required String entity,
            Value<String?> recordId = const Value.absent(),
            required String clientPayload,
            required String serverPayload,
            required String conflictStrategy,
            Value<String> resolution = const Value.absent(),
            Value<String?> resolvedPayload = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> resolvedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncConflictsCompanion.insert(
            id: id,
            queueEntryId: queueEntryId,
            entity: entity,
            recordId: recordId,
            clientPayload: clientPayload,
            serverPayload: serverPayload,
            conflictStrategy: conflictStrategy,
            resolution: resolution,
            resolvedPayload: resolvedPayload,
            createdAt: createdAt,
            resolvedAt: resolvedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncConflictsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncConflictsTable,
    SyncConflict,
    $$SyncConflictsTableFilterComposer,
    $$SyncConflictsTableOrderingComposer,
    $$SyncConflictsTableAnnotationComposer,
    $$SyncConflictsTableCreateCompanionBuilder,
    $$SyncConflictsTableUpdateCompanionBuilder,
    (
      SyncConflict,
      BaseReferences<_$AppDatabase, $SyncConflictsTable, SyncConflict>
    ),
    SyncConflict,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$TenantsTableTableManager get tenants =>
      $$TenantsTableTableManager(_db, _db.tenants);
  $$JobsTableTableManager get jobs => $$JobsTableTableManager(_db, _db.jobs);
  $$JobApplicationsTableTableManager get jobApplications =>
      $$JobApplicationsTableTableManager(_db, _db.jobApplications);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$GroupsTableTableManager get groups =>
      $$GroupsTableTableManager(_db, _db.groups);
  $$GroupPostsTableTableManager get groupPosts =>
      $$GroupPostsTableTableManager(_db, _db.groupPosts);
  $$ConnectionsTableTableManager get connections =>
      $$ConnectionsTableTableManager(_db, _db.connections);
  $$DmMessagesTableTableManager get dmMessages =>
      $$DmMessagesTableTableManager(_db, _db.dmMessages);
  $$MentorsTableTableManager get mentors =>
      $$MentorsTableTableManager(_db, _db.mentors);
  $$MentorshipRelationshipsTableTableManager get mentorshipRelationships =>
      $$MentorshipRelationshipsTableTableManager(
          _db, _db.mentorshipRelationships);
  $$NotificationsTableTableManager get notifications =>
      $$NotificationsTableTableManager(_db, _db.notifications);
  $$CompaniesTableTableManager get companies =>
      $$CompaniesTableTableManager(_db, _db.companies);
  $$PlacementDrivesTableTableManager get placementDrives =>
      $$PlacementDrivesTableTableManager(_db, _db.placementDrives);
  $$AlumniGivingContributionsTableTableManager get alumniGivingContributions =>
      $$AlumniGivingContributionsTableTableManager(
          _db, _db.alumniGivingContributions);
  $$SyncMetadataTableTableManager get syncMetadata =>
      $$SyncMetadataTableTableManager(_db, _db.syncMetadata);
  $$SyncQueueTableTableManager get syncQueue =>
      $$SyncQueueTableTableManager(_db, _db.syncQueue);
  $$SyncConflictsTableTableManager get syncConflicts =>
      $$SyncConflictsTableTableManager(_db, _db.syncConflicts);
}
