import 'sync_status.dart';

/// Lifecycle status of a documented project.
enum ProjectStatus {
  planned('Direncanakan'),
  inProgress('Berjalan'),
  completed('Selesai'),
  onHold('Ditunda');

  const ProjectStatus(this.label);
  final String label;

  static ProjectStatus fromNameOrDefault(String? name) {
    return ProjectStatus.values.firstWhere(
      (e) => e.name == name,
      orElse: () => ProjectStatus.inProgress,
    );
  }
}

/// Chronological log describing how a project progressed, blockers, and fixes.
class ProjectTimelineLog {
  const ProjectTimelineLog({
    required this.id,
    required this.date,
    required this.title,
    required this.description,
    this.blocker = '',
    this.resolution = '',
  });

  final String id;
  final DateTime date;
  final String title;
  final String description;
  final String blocker;
  final String resolution;

  ProjectTimelineLog copyWith({
    String? id,
    DateTime? date,
    String? title,
    String? description,
    String? blocker,
    String? resolution,
  }) {
    return ProjectTimelineLog(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      description: description ?? this.description,
      blocker: blocker ?? this.blocker,
      resolution: resolution ?? this.resolution,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'title': title,
      'description': description,
      'blocker': blocker,
      'resolution': resolution,
    };
  }

  factory ProjectTimelineLog.fromJson(Map<String, dynamic> json) {
    return ProjectTimelineLog(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      blocker: json['blocker'] as String? ?? '',
      resolution: json['resolution'] as String? ?? '',
    );
  }
}

/// Concrete deliverable or task accomplished by the user in a project.
class ProjectAccomplishment {
  const ProjectAccomplishment({
    required this.id,
    required this.title,
    this.notes = '',
    this.isDone = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final String notes;
  final bool isDone;
  final DateTime? completedAt;

  ProjectAccomplishment copyWith({
    String? id,
    String? title,
    String? notes,
    bool? isDone,
    DateTime? completedAt,
  }) {
    return ProjectAccomplishment(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isDone: isDone ?? this.isDone,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'notes': notes,
      'isDone': isDone,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory ProjectAccomplishment.fromJson(Map<String, dynamic> json) {
    final completedAtRaw = json['completedAt'] as String?;
    return ProjectAccomplishment(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      isDone: json['isDone'] as bool? ?? false,
      completedAt: completedAtRaw != null
          ? DateTime.parse(completedAtRaw)
          : null,
    );
  }
}

/// Project logbook entry covering status, execution timeline, and deliverables.
class ProjectEntry {
  const ProjectEntry({
    required this.id,
    required this.title,
    required this.clientOrSite,
    required this.category,
    required this.status,
    required this.startDate,
    this.endDate,
    this.summary = '',
    this.howItRanSummary = '',
    this.timelineLogs = const [],
    this.accomplishments = const [],
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String title;
  final String clientOrSite;
  final String category;
  final ProjectStatus status;
  final DateTime startDate;
  final DateTime? endDate;
  final String summary;
  final String howItRanSummary;
  final List<ProjectTimelineLog> timelineLogs;
  final List<ProjectAccomplishment> accomplishments;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  int get completedAccomplishmentsCount =>
      accomplishments.where((item) => item.isDone).length;

  ProjectEntry copyWith({
    String? id,
    String? title,
    String? clientOrSite,
    String? category,
    ProjectStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    String? summary,
    String? howItRanSummary,
    List<ProjectTimelineLog>? timelineLogs,
    List<ProjectAccomplishment>? accomplishments,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return ProjectEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      clientOrSite: clientOrSite ?? this.clientOrSite,
      category: category ?? this.category,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      summary: summary ?? this.summary,
      howItRanSummary: howItRanSummary ?? this.howItRanSummary,
      timelineLogs: timelineLogs ?? this.timelineLogs,
      accomplishments: accomplishments ?? this.accomplishments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'clientOrSite': clientOrSite,
      'category': category,
      'status': status.name,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'summary': summary,
      'howItRanSummary': howItRanSummary,
      'timelineLogs': timelineLogs.map((e) => e.toJson()).toList(),
      'accomplishments': accomplishments.map((e) => e.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory ProjectEntry.fromJson(Map<String, dynamic> json) {
    final endDateRaw = json['endDate'] as String?;
    final rawTimeline = json['timelineLogs'] as List<dynamic>? ?? [];
    final rawAccomplishments = json['accomplishments'] as List<dynamic>? ?? [];
    return ProjectEntry(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      clientOrSite: json['clientOrSite'] as String? ?? '',
      category: json['category'] as String? ?? 'Infrastruktur',
      status: ProjectStatus.fromNameOrDefault(json['status'] as String?),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: endDateRaw != null ? DateTime.parse(endDateRaw) : null,
      summary: json['summary'] as String? ?? '',
      howItRanSummary: json['howItRanSummary'] as String? ?? '',
      timelineLogs: rawTimeline
          .map((e) => ProjectTimelineLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      accomplishments: rawAccomplishments
          .map((e) => ProjectAccomplishment.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      syncStatus: SyncStatus.fromNameOrDefault(json['syncStatus'] as String?),
    );
  }
}
