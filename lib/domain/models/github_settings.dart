/// Non-secret GitHub synchronization configuration for Maganghub logbook.
class GithubSettings {
  const GithubSettings({
    this.owner = '',
    this.repo = '',
    this.branch = 'main',
    this.txtFilePath = 'Maganghub-logbook.txt',
    this.alsoGenerateMarkdown = true,
    this.mdFilePath = 'Maganghub-logbook.md',
    this.autoPush = false,
    this.lastSyncedAt,
    this.lastCommitSha,
  });

  final String owner;
  final String repo;
  final String branch;
  final String txtFilePath;
  final bool alsoGenerateMarkdown;
  final String mdFilePath;
  final bool autoPush;
  final DateTime? lastSyncedAt;
  final String? lastCommitSha;

  bool get isConfigured => owner.trim().isNotEmpty && repo.trim().isNotEmpty;

  GithubSettings copyWith({
    String? owner,
    String? repo,
    String? branch,
    String? txtFilePath,
    bool? alsoGenerateMarkdown,
    String? mdFilePath,
    bool? autoPush,
    DateTime? lastSyncedAt,
    String? lastCommitSha,
  }) {
    return GithubSettings(
      owner: owner ?? this.owner,
      repo: repo ?? this.repo,
      branch: branch ?? this.branch,
      txtFilePath: txtFilePath ?? this.txtFilePath,
      alsoGenerateMarkdown: alsoGenerateMarkdown ?? this.alsoGenerateMarkdown,
      mdFilePath: mdFilePath ?? this.mdFilePath,
      autoPush: autoPush ?? this.autoPush,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastCommitSha: lastCommitSha ?? this.lastCommitSha,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'owner': owner,
      'repo': repo,
      'branch': branch,
      'txtFilePath': txtFilePath,
      'alsoGenerateMarkdown': alsoGenerateMarkdown,
      'mdFilePath': mdFilePath,
      'autoPush': autoPush,
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'lastCommitSha': lastCommitSha,
    };
  }

  factory GithubSettings.fromJson(Map<String, dynamic> json) {
    final lastSyncedRaw = json['lastSyncedAt'] as String?;
    return GithubSettings(
      owner: json['owner'] as String? ?? '',
      repo: json['repo'] as String? ?? '',
      branch: json['branch'] as String? ?? 'main',
      txtFilePath:
          json['txtFilePath'] as String? ?? 'Maganghub-logbook.txt',
      alsoGenerateMarkdown: json['alsoGenerateMarkdown'] as bool? ?? true,
      mdFilePath: json['mdFilePath'] as String? ?? 'Maganghub-logbook.md',
      autoPush: json['autoPush'] as bool? ?? false,
      lastSyncedAt: lastSyncedRaw != null
          ? DateTime.parse(lastSyncedRaw)
          : null,
      lastCommitSha: json['lastCommitSha'] as String?,
    );
  }
}
