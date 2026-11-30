import 'daily_logbook_entry.dart';
import 'github_settings.dart';
import 'maintenance_log.dart';
import 'network_entry.dart';
import 'project_entry.dart';

/// Complete local snapshot of all logbook entities and non-secret settings.
class LogbookBundle {
  const LogbookBundle({
    this.dailyLogs = const [],
    this.networks = const [],
    this.projects = const [],
    this.maintenanceLogs = const [],
    this.githubSettings = const GithubSettings(),
  });

  final List<DailyLogbookEntry> dailyLogs;
  final List<NetworkEntry> networks;
  final List<ProjectEntry> projects;
  final List<MaintenanceLog> maintenanceLogs;
  final GithubSettings githubSettings;

  Map<String, dynamic> toJson() {
    return {
      'dailyLogs': dailyLogs.map((e) => e.toJson()).toList(),
      'networks': networks.map((e) => e.toJson()).toList(),
      'projects': projects.map((e) => e.toJson()).toList(),
      'maintenanceLogs': maintenanceLogs.map((e) => e.toJson()).toList(),
      'githubSettings': githubSettings.toJson(),
    };
  }

  factory LogbookBundle.fromJson(Map<String, dynamic> json) {
    final rawDaily = json['dailyLogs'] as List<dynamic>? ?? [];
    final rawNetworks = json['networks'] as List<dynamic>? ?? [];
    final rawProjects = json['projects'] as List<dynamic>? ?? [];
    final rawMaintenance = json['maintenanceLogs'] as List<dynamic>? ?? [];
    final rawSettings = json['githubSettings'] as Map<String, dynamic>?;

    return LogbookBundle(
      dailyLogs: rawDaily
          .map((e) => DailyLogbookEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      networks: rawNetworks
          .map((e) => NetworkEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      projects: rawProjects
          .map((e) => ProjectEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      maintenanceLogs: rawMaintenance
          .map((e) => MaintenanceLog.fromJson(e as Map<String, dynamic>))
          .toList(),
      githubSettings: rawSettings != null
          ? GithubSettings.fromJson(rawSettings)
          : const GithubSettings(),
    );
  }
}
