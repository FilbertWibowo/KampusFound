import '../core/uuid.dart';

class AppUser {
  final int id;
  final String nimNip;
  final String name;
  final String email;
  final String role;
  final String phone;

  const AppUser({
    required this.id,
    required this.nimNip,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
  });

  String get npm => nimNip;
  bool get isStaff => role == 'satpam' || role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: (j['id'] as num).toInt(),
        nimNip: (j['nim_nip'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        role: (j['role'] ?? 'mahasiswa') as String,
        phone: (j['phone'] ?? '') as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nim_nip': nimNip,
        'name': name,
        'email': email,
        'role': role,
        'phone': phone,
      };
}

class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String icon;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> j) => CategoryModel(
        id: (j['id'] as num).toInt(),
        name: (j['name'] ?? '') as String,
        slug: (j['slug'] ?? '') as String,
        icon: (j['icon'] ?? 'category') as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'icon': icon,
      };
}

class LocationModel {
  final int id;
  final String campusArea;
  final String buildingName;
  final String securityPostName;
  final String picName;

  const LocationModel({
    required this.id,
    required this.campusArea,
    required this.buildingName,
    required this.securityPostName,
    required this.picName,
  });

  String get displayName => '$buildingName ($campusArea)';

  factory LocationModel.fromJson(Map<String, dynamic> j) => LocationModel(
        id: (j['id'] as num).toInt(),
        campusArea: (j['campus_area'] ?? 'Tuguran') as String,
        buildingName: (j['building_name'] ?? '') as String,
        securityPostName: (j['security_post_name'] ?? '') as String,
        picName: (j['pic_name'] ?? '') as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'campus_area': campusArea,
        'building_name': buildingName,
        'security_post_name': securityPostName,
        'pic_name': picName,
      };
}

class FoundItem {
  final int id;
  final String itemCode;
  final String? clientRef;
  final int userId;
  final String reporterName;
  final int categoryId;
  final String categoryName;
  final String categorySlug;
  final int locationId;
  final String campusArea;
  final String buildingName;
  final String securityPostName;
  final String picName;
  final String title;
  final String description;
  final String specificSpot;
  final String verificationQuestion;
  final String custodyStatus;
  final String status;
  final String? photoUrl;
  final DateTime foundAt;

  const FoundItem({
    required this.id,
    required this.itemCode,
    this.clientRef,
    required this.userId,
    required this.reporterName,
    required this.categoryId,
    required this.categoryName,
    required this.categorySlug,
    required this.locationId,
    required this.campusArea,
    required this.buildingName,
    required this.securityPostName,
    required this.picName,
    required this.title,
    required this.description,
    required this.specificSpot,
    required this.verificationQuestion,
    required this.custodyStatus,
    required this.status,
    this.photoUrl,
    required this.foundAt,
  });

  String get campus => campusArea;
  String get custodianPost => securityPostName;
  String get locationName => buildingName;
  String get fullLocation => '$buildingName • $campusArea';

  factory FoundItem.fromJson(Map<String, dynamic> j) => FoundItem(
        id: (j['id'] as num).toInt(),
        itemCode: (j['item_code'] ?? '') as String,
        clientRef: j['client_ref'] as String?,
        userId: (j['user_id'] as num?)?.toInt() ?? 0,
        reporterName: (j['reporter_name'] ?? 'Petugas') as String,
        categoryId: (j['category_id'] as num?)?.toInt() ?? 1,
        categoryName: (j['category_name'] ?? 'Umum') as String,
        categorySlug: (j['category_slug'] ?? 'lainnya') as String,
        locationId: (j['location_id'] as num?)?.toInt() ?? 1,
        campusArea: (j['campus_area'] ?? 'Tuguran') as String,
        buildingName: (j['building_name'] ?? '') as String,
        securityPostName: (j['security_post_name'] ?? '') as String,
        picName: (j['pic_name'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        specificSpot: (j['specific_spot'] ?? '') as String,
        verificationQuestion: (j['verification_question'] ?? '') as String,
        custodyStatus: (j['custody_status'] ?? 'pos_satpam') as String,
        status: (j['status'] ?? 'available') as String,
        photoUrl: j['photo_url'] as String?,
        foundAt: DateTime.tryParse((j['found_at'] ?? '') as String) ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'item_code': itemCode,
        'client_ref': clientRef,
        'user_id': userId,
        'reporter_name': reporterName,
        'category_id': categoryId,
        'category_name': categoryName,
        'category_slug': categorySlug,
        'location_id': locationId,
        'campus_area': campusArea,
        'building_name': buildingName,
        'security_post_name': securityPostName,
        'pic_name': picName,
        'title': title,
        'description': description,
        'specific_spot': specificSpot,
        'verification_question': verificationQuestion,
        'custody_status': custodyStatus,
        'status': status,
        'photo_url': photoUrl,
        'found_at': foundAt.toIso8601String(),
      };
}

class LostItem {
  final int id;
  final String itemCode;
  final int userId;
  final String reporterName;
  final int categoryId;
  final String categoryName;
  final int locationId;
  final String campusArea;
  final String buildingName;
  final String title;
  final String description;
  final String specificSpot;
  final String status;
  final String? photoUrl;
  final DateTime lostAt;

  const LostItem({
    required this.id,
    required this.itemCode,
    required this.userId,
    required this.reporterName,
    required this.categoryId,
    required this.categoryName,
    required this.locationId,
    required this.campusArea,
    required this.buildingName,
    required this.title,
    required this.description,
    required this.specificSpot,
    required this.status,
    this.photoUrl,
    required this.lostAt,
  });

  factory LostItem.fromJson(Map<String, dynamic> j) => LostItem(
        id: (j['id'] as num).toInt(),
        itemCode: (j['item_code'] ?? '') as String,
        userId: (j['user_id'] as num?)?.toInt() ?? 0,
        reporterName: (j['reporter_name'] ?? '') as String,
        categoryId: (j['category_id'] as num?)?.toInt() ?? 0,
        categoryName: (j['category_name'] ?? 'Umum') as String,
        locationId: (j['location_id'] as num?)?.toInt() ?? 0,
        campusArea: (j['campus_area'] ?? 'Tuguran') as String,
        buildingName: (j['building_name'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        specificSpot: (j['specific_spot'] ?? '') as String,
        status: (j['status'] ?? 'searching') as String,
        photoUrl: j['photo_url'] as String?,
        lostAt: DateTime.tryParse((j['lost_at'] ?? '') as String) ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'item_code': itemCode,
        'user_id': userId,
        'reporter_name': reporterName,
        'category_id': categoryId,
        'category_name': categoryName,
        'location_id': locationId,
        'campus_area': campusArea,
        'building_name': buildingName,
        'title': title,
        'description': description,
        'specific_spot': specificSpot,
        'status': status,
        'photo_url': photoUrl,
        'lost_at': lostAt.toIso8601String(),
      };
}

class ClaimModel {
  final int id;
  final String ticketCode;
  final String? clientRef;
  final int foundItemId;
  final int claimantId;
  final String itemTitle;
  final String itemCode;
  final String claimantName;
  final String claimantNim;
  final String securityPostName;
  final String buildingName;
  final String campusArea;
  final String verificationAnswer;
  final String evidenceNote;
  final String status;
  final String? verificationNotes;
  final String? rejectionReason;
  final String? pickupQrCode;
  final String? contactWhatsapp;
  final DateTime createdAt;

  const ClaimModel({
    required this.id,
    required this.ticketCode,
    this.clientRef,
    required this.foundItemId,
    required this.claimantId,
    required this.itemTitle,
    required this.itemCode,
    required this.claimantName,
    required this.claimantNim,
    required this.securityPostName,
    required this.buildingName,
    required this.campusArea,
    required this.verificationAnswer,
    required this.evidenceNote,
    required this.status,
    this.verificationNotes,
    this.rejectionReason,
    this.pickupQrCode,
    this.contactWhatsapp,
    required this.createdAt,
  });

  String? get claimQrCode => pickupQrCode;
  String? get custodianPost => securityPostName;
  String? get satpamNotes => verificationNotes ?? rejectionReason;
  String get userName => claimantName;
  String get userNpm => claimantNim;
  String get ownershipProof => evidenceNote;

  factory ClaimModel.fromJson(Map<String, dynamic> j) => ClaimModel(
        id: (j['id'] as num).toInt(),
        ticketCode: (j['ticket_code'] ?? '') as String,
        clientRef: j['client_ref'] as String?,
        foundItemId: (j['found_item_id'] as num?)?.toInt() ?? 0,
        claimantId: (j['claimant_id'] as num?)?.toInt() ?? 0,
        itemTitle: (j['item_title'] ?? '') as String,
        itemCode: (j['item_code'] ?? '') as String,
        claimantName: (j['claimant_name'] ?? '') as String,
        claimantNim: (j['claimant_nim'] ?? '') as String,
        securityPostName: (j['security_post_name'] ?? '') as String,
        buildingName: (j['building_name'] ?? '') as String,
        campusArea: (j['campus_area'] ?? 'Tuguran') as String,
        verificationAnswer: (j['verification_answer'] ?? '') as String,
        evidenceNote: (j['evidence_note'] ?? '') as String,
        status: (j['status'] ?? 'pending') as String,
        verificationNotes: j['verification_notes'] as String?,
        rejectionReason: j['rejection_reason'] as String?,
        pickupQrCode: j['pickup_qr_code'] as String?,
        contactWhatsapp: j['contact_whatsapp'] as String?,
        createdAt: DateTime.tryParse((j['created_at'] ?? '') as String) ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ticket_code': ticketCode,
        'client_ref': clientRef,
        'found_item_id': foundItemId,
        'claimant_id': claimantId,
        'item_title': itemTitle,
        'item_code': itemCode,
        'claimant_name': claimantName,
        'claimant_nim': claimantNim,
        'security_post_name': securityPostName,
        'building_name': buildingName,
        'campus_area': campusArea,
        'verification_answer': verificationAnswer,
        'evidence_note': evidenceNote,
        'status': status,
        'verification_notes': verificationNotes,
        'rejection_reason': rejectionReason,
        'pickup_qr_code': pickupQrCode,
        'contact_whatsapp': contactWhatsapp,
        'created_at': createdAt.toIso8601String(),
      };
}

class ClaimDraft {
  final int foundItemId;
  final String itemTitle;
  final String itemCode;
  final String verificationAnswer;
  final String evidenceNote;
  final String? contactWhatsapp;
  final String clientRef;
  String? lastError;
  final DateTime createdAt;

  ClaimDraft({
    required this.foundItemId,
    this.itemTitle = '',
    this.itemCode = '',
    required this.verificationAnswer,
    required this.evidenceNote,
    this.contactWhatsapp,
    String? clientRef,
    this.lastError,
    DateTime? createdAt,
  })  : clientRef = clientRef ?? generateUuidV4(),
        createdAt = createdAt ?? DateTime.now();

  ClaimDraft copyWith({
    int? foundItemId,
    String? itemTitle,
    String? itemCode,
    String? verificationAnswer,
    String? evidenceNote,
    String? contactWhatsapp,
    String? clientRef,
    String? lastError,
  }) =>
      ClaimDraft(
        foundItemId: foundItemId ?? this.foundItemId,
        itemTitle: itemTitle ?? this.itemTitle,
        itemCode: itemCode ?? this.itemCode,
        verificationAnswer: verificationAnswer ?? this.verificationAnswer,
        evidenceNote: evidenceNote ?? this.evidenceNote,
        contactWhatsapp: contactWhatsapp ?? this.contactWhatsapp,
        clientRef: clientRef ?? this.clientRef,
        lastError: lastError ?? this.lastError,
        createdAt: createdAt,
      );

  Map<String, dynamic> toApi() => {
        'found_item_id': foundItemId,
        'verification_answer': verificationAnswer,
        'evidence_note': evidenceNote,
        'contact_whatsapp': contactWhatsapp,
        'client_ref': clientRef,
      };

  Map<String, dynamic> toJson() => {
        'found_item_id': foundItemId,
        'item_title': itemTitle,
        'item_code': itemCode,
        'verification_answer': verificationAnswer,
        'evidence_note': evidenceNote,
        'contact_whatsapp': contactWhatsapp,
        'client_ref': clientRef,
        'last_error': lastError,
        'created_at': createdAt.toIso8601String(),
      };

  factory ClaimDraft.fromJson(Map<String, dynamic> j) => ClaimDraft(
        foundItemId: (j['found_item_id'] as num).toInt(),
        itemTitle: (j['item_title'] ?? '') as String,
        itemCode: (j['item_code'] ?? '') as String,
        verificationAnswer: (j['verification_answer'] ?? '') as String,
        evidenceNote: (j['evidence_note'] ?? '') as String,
        contactWhatsapp: j['contact_whatsapp'] as String?,
        clientRef: j['client_ref'] as String?,
        lastError: j['last_error'] as String?,
        createdAt: DateTime.tryParse((j['created_at'] ?? '') as String),
      );
}

class Fetched<T> {
  final T data;
  final bool fromCache;
  final DateTime? savedAt;
  final String? staleWarning;

  const Fetched(
    this.data, {
    this.fromCache = false,
    this.savedAt,
    this.staleWarning,
  });

  bool get isFromCache => fromCache;
}

class SubmitOutcome {
  final bool isSuccess;
  final bool isQueuedOffline;
  final bool alreadyRecorded;
  final ClaimModel? claim;
  final String? message;
  final Map<String, List<String>> fieldErrors;

  const SubmitOutcome({
    required this.isSuccess,
    required this.isQueuedOffline,
    this.alreadyRecorded = false,
    this.claim,
    this.message,
    this.fieldErrors = const {},
  });
}

class SyncReport {
  int sent;
  int failed;
  int remaining;
  bool offline;

  SyncReport({
    this.sent = 0,
    this.failed = 0,
    this.remaining = 0,
    this.offline = false,
  });

  int get synced => sent;
  int get total => sent + failed + remaining;
}

class NotificationModel {
  final int id;
  final String type;
  final String title;
  final String body;
  final int? relatedItemId;
  final int? matchScore;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.relatedItemId,
    this.matchScore,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) => NotificationModel(
        id: (j['id'] as num).toInt(),
        type: (j['type'] ?? 'info') as String,
        title: (j['title'] ?? '') as String,
        body: (j['body'] ?? '') as String,
        relatedItemId: (j['related_item_id'] as num?)?.toInt(),
        matchScore: (j['match_score'] as num?)?.toInt(),
        isRead: j['is_read'] == true || j['is_read'] == 1,
        createdAt: DateTime.tryParse((j['created_at'] ?? '') as String) ?? DateTime.now(),
      );
}

class MonthlyReportModel {
  final int foundTotal;
  final int availableTotal;
  final int claimedTotal;
  final int handedOverTotal;
  final int expiredTotal;
  final int lostTotal;
  final int pendingClaims;
  final int approvedClaims;

  const MonthlyReportModel({
    required this.foundTotal,
    required this.availableTotal,
    required this.claimedTotal,
    required this.handedOverTotal,
    required this.expiredTotal,
    required this.lostTotal,
    required this.pendingClaims,
    required this.approvedClaims,
  });

  factory MonthlyReportModel.fromJson(Map<String, dynamic> j) => MonthlyReportModel(
        foundTotal: (j['found_total'] as num?)?.toInt() ?? 0,
        availableTotal: (j['available_total'] as num?)?.toInt() ?? 0,
        claimedTotal: (j['claimed_total'] as num?)?.toInt() ?? 0,
        handedOverTotal: (j['handed_over_total'] as num?)?.toInt() ?? 0,
        expiredTotal: (j['expired_total'] as num?)?.toInt() ?? 0,
        lostTotal: (j['lost_total'] as num?)?.toInt() ?? 0,
        pendingClaims: (j['pending_claims'] as num?)?.toInt() ?? 0,
        approvedClaims: (j['approved_claims'] as num?)?.toInt() ?? 0,
      );
}
