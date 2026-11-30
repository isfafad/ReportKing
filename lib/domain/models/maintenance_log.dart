import 'sync_status.dart';

/// Category of maintenance performed.
enum MaintenanceType {
  preventive('Preventive (Berkala)'),
  corrective('Corrective (Perbaikan)'),
  incident('Incident / Darurat'),
  upgrade('Upgrade / Config');

  const MaintenanceType(this.label);
  final String label;

  static MaintenanceType fromNameOrDefault(String? name) {
    return MaintenanceType.values.firstWhere(
      (e) => e.name == name,
      orElse: () => MaintenanceType.preventive,
    );
  }
}

/// Resolution status after maintenance is completed.
enum MaintenanceOutcome {
  resolved('Selesai / Normal'),
  monitoring('Dalam Pemantauan'),
  needsFollowUp('Perlu Tindak Lanjut');

  const MaintenanceOutcome(this.label);
  final String label;

  static MaintenanceOutcome fromNameOrDefault(String? name) {
    return MaintenanceOutcome.values.firstWhere(
      (e) => e.name == name,
      orElse: () => MaintenanceOutcome.resolved,
    );
  }
}

/// Maintenance logbook record linked optionally to a network or project.
class MaintenanceLog {
  const MaintenanceLog({
    required this.id,
    required this.title,
    required this.type,
    this.networkId,
    this.projectId,
    this.siteName = '',
    required this.performedAt,
    required this.issueFound,
    required this.actionTaken,
    this.partsReplaced = '',
    this.outcome = MaintenanceOutcome.resolved,
    this.nextDueDate,
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String title;
  final MaintenanceType type;
  final String? networkId;
  final String? projectId;
  final String siteName;
  final DateTime performedAt;
  final String issueFound;
  final String actionTaken;
  final String partsReplaced;
  final MaintenanceOutcome outcome;
  final DateTime? nextDueDate;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  MaintenanceLog copyWith({
    String? id,
    String? title,
    MaintenanceType? type,
    String? networkId,
    bool clearNetworkId = false,
    String? projectId,
    bool clearProjectId = false,
    String? siteName,
    DateTime? performedAt,
    String? issueFound,
    String? actionTaken,
    String? partsReplaced,
    MaintenanceOutcome? outcome,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return MaintenanceLog(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      networkId: clearNetworkId ? null : (networkId ?? this.networkId),
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      siteName: siteName ?? this.siteName,
      performedAt: performedAt ?? this.performedAt,
      issueFound: issueFound ?? this.issueFound,
      actionTaken: actionTaken ?? this.actionTaken,
      partsReplaced: partsReplaced ?? this.partsReplaced,
      outcome: outcome ?? this.outcome,
      nextDueDate: clearNextDueDate ? null : (nextDueDate ?? this.nextDueDate),
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'networkId': networkId,
      'projectId': projectId,
      'siteName': siteName,
      'performedAt': performedAt.toIso8601String(),
      'issueFound': issueFound,
      'actionTaken': actionTaken,
      'partsReplaced': partsReplaced,
      'outcome': outcome.name,
      'nextDueDate': nextDueDate?.toIso8601String(),
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory MaintenanceLog.fromJson(Map<String, dynamic> json) {
    final nextDueRaw = json['nextDueDate'] as String?;
    return MaintenanceLog(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      type: MaintenanceType.fromNameOrDefault(json['type'] as String?),
      networkId: json['networkId'] as String?,
      projectId: json['projectId'] as String?,
      siteName: json['siteName'] as String? ?? '',
      performedAt: DateTime.parse(json['performedAt'] as String),
      issueFound: json['issueFound'] as String? ?? '',
      actionTaken: json['actionTaken'] as String? ?? '',
      partsReplaced: json['partsReplaced'] as String? ?? '',
      outcome: MaintenanceOutcome.fromNameOrDefault(json['outcome'] as String?),
      nextDueDate: nextDueRaw != null ? DateTime.parse(nextDueRaw) : null,
      notes: json['notes'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      syncStatus: SyncStatus.fromNameOrDefault(json['syncStatus'] as String?),
    );
  }
}
