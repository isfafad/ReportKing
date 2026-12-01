import 'package:uuid/uuid.dart';

import '../../domain/models/daily_logbook_entry.dart';
import '../../domain/models/github_settings.dart';
import '../../domain/models/logbook_bundle.dart';
import '../../domain/models/maintenance_log.dart';
import '../../domain/models/network_entry.dart';
import '../../domain/models/project_entry.dart';
import '../../domain/models/sync_status.dart';
import '../services/github_api_service.dart';
import '../services/local_storage_service.dart';
import '../services/maganghub_formatter.dart';
import '../services/secure_storage_service.dart';

/// Single source of truth managing local storage and GitHub append-sync.
class LogbookRepository {
  LogbookRepository({
    required LogbookLocalStore localStore,
    required SecretStore secretStore,
    required GithubApiService githubApiService,
    MaganghubLogbookFormatter? formatter,
  }) : _localStore = localStore,
       _secretStore = secretStore,
       _githubApiService = githubApiService,
       _formatter = formatter ?? MaganghubLogbookFormatter();

  final LogbookLocalStore _localStore;
  final SecretStore _secretStore;
  final GithubApiService _githubApiService;
  final MaganghubLogbookFormatter _formatter;
  static const Uuid _uuid = Uuid();

  LogbookBundle _bundle = const LogbookBundle();
  LogbookBundle get bundle => _bundle;

  Future<LogbookBundle> load() async {
    _bundle = await _localStore.load();
    return _bundle;
  }

  Future<void> upsertDailyLog(DailyLogbookEntry entry) async {
    final now = DateTime.now();
    final updated = entry.copyWith(
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    final list = [..._bundle.dailyLogs];
    final index = list.indexWhere((e) => e.id == updated.id);
    if (index >= 0) {
      list[index] = updated;
    } else {
      list.insert(0, updated);
    }
    await _saveBundle(
      LogbookBundle(
        dailyLogs: list,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> deleteDailyLog(String id) async {
    final list = _bundle.dailyLogs.where((e) => e.id != id).toList();
    await _saveBundle(
      LogbookBundle(
        dailyLogs: list,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> upsertNetwork(NetworkEntry entry) async {
    final now = DateTime.now();
    final updatedEntry = entry.copyWith(
      updatedAt: now,
      syncStatus: SyncStatus.synced, // Local-only vault
    );
    final list = [..._bundle.networks];
    final index = list.indexWhere((e) => e.id == updatedEntry.id);
    if (index >= 0) {
      list[index] = updatedEntry;
    } else {
      list.insert(0, updatedEntry);
    }
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: list,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> deleteNetwork(String id) async {
    final list = _bundle.networks.where((e) => e.id != id).toList();
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: list,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> upsertProject(ProjectEntry entry) async {
    final now = DateTime.now();
    final updatedEntry = entry.copyWith(
      updatedAt: now,
      syncStatus: SyncStatus.synced,
    );
    final list = [..._bundle.projects];
    final index = list.indexWhere((e) => e.id == updatedEntry.id);
    if (index >= 0) {
      list[index] = updatedEntry;
    } else {
      list.insert(0, updatedEntry);
    }
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: list,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> deleteProject(String id) async {
    final list = _bundle.projects.where((e) => e.id != id).toList();
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: list,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> upsertMaintenanceLog(MaintenanceLog entry) async {
    final now = DateTime.now();
    final updatedEntry = entry.copyWith(
      updatedAt: now,
      syncStatus: SyncStatus.synced,
    );
    final list = [..._bundle.maintenanceLogs];
    final index = list.indexWhere((e) => e.id == updatedEntry.id);
    if (index >= 0) {
      list[index] = updatedEntry;
    } else {
      list.insert(0, updatedEntry);
    }
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: list,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> deleteMaintenanceLog(String id) async {
    final list = _bundle.maintenanceLogs.where((e) => e.id != id).toList();
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: list,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> saveGithubConfig({
    required GithubSettings settings,
    String? token,
  }) async {
    if (token != null) {
      final trimmed = token.trim();
      if (trimmed.isEmpty) {
        await _secretStore.deleteGithubToken();
      } else {
        await _secretStore.writeGithubToken(trimmed);
      }
    }

    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: settings,
      ),
    );
  }

  Future<String?> readGithubToken() => _secretStore.readGithubToken();

  Future<GithubRepoInfo> testGithubConnection() async {
    final settings = _bundle.githubSettings;
    if (!settings.isConfigured) {
      throw const GithubApiException(
        'Owner dan nama repository GitHub belum diisi.',
      );
    }
    final token = await _secretStore.readGithubToken();
    if (token == null || token.trim().isEmpty) {
      throw const GithubApiException('Personal Access Token GitHub belum diisi.');
    }

    return _githubApiService.checkRepository(
      owner: settings.owner.trim(),
      repo: settings.repo.trim(),
      token: token.trim(),
    );
  }

  /// Appends pending [DailyLogbookEntry] items into `Maganghub-logbook.txt` (and `.md`) on GitHub.
  Future<GithubPushResult> pushLogbookToGithub({
    String? customCommitMessage,
  }) async {
    final pendingEntries = _bundle.dailyLogs
        .where((e) => e.syncStatus != SyncStatus.synced)
        .toList();
    if (pendingEntries.isEmpty) {
      throw const GithubApiException(
        'Tidak ada entri logbook harian baru untuk ditambahkan ke GitHub.',
      );
    }

    final ctx = await _resolveGithubContext();

    try {
      final existingTxt =
          await _githubApiService.getFileContentOrNull(
            owner: ctx.owner,
            repo: ctx.repo,
            branch: ctx.branch,
            path: ctx.txtPath,
            token: ctx.token,
          ) ??
          '';

      final updatedTxt = _formatter.appendEntriesToTxt(
        existingContent: existingTxt,
        entries: pendingEntries,
      );

      final filesToPush = <String, String>{ctx.txtPath: updatedTxt};

      if (ctx.settings.alsoGenerateMarkdown) {
        filesToPush[ctx.mdPath] = _formatter.convertTxtToMarkdown(updatedTxt);
      }

      final sortedPending = [...pendingEntries]
        ..sort((a, b) => a.date.compareTo(b.date));
      final dateLabel = sortedPending
          .map((e) => _formatter.formatDate(e.date))
          .join(', ');
      final message =
          (customCommitMessage != null && customCommitMessage.trim().isNotEmpty)
          ? customCommitMessage.trim()
          : 'logbook: tambah catatan $dateLabel';

      final result = await _githubApiService.pushFilesBatch(
        owner: ctx.owner,
        repo: ctx.repo,
        branch: ctx.branch,
        token: ctx.token,
        filesByPath: filesToPush,
        commitMessage: message,
      );

      final pushedIds = pendingEntries.map((e) => e.id).toSet();
      await _saveBundle(
        LogbookBundle(
          dailyLogs: _bundle.dailyLogs
              .map(
                (e) => pushedIds.contains(e.id)
                    ? e.copyWith(syncStatus: SyncStatus.synced)
                    : e,
              )
              .toList(),
          networks: _bundle.networks,
          projects: _bundle.projects,
          maintenanceLogs: _bundle.maintenanceLogs,
          githubSettings: ctx.settings.copyWith(
            branch: ctx.branch,
            lastSyncedAt: DateTime.now(),
            lastCommitSha: result.commitSha,
          ),
        ),
      );

      return result;
    } catch (e) {
      await _markPendingDailyAsFailed();
      rethrow;
    }
  }

  /// Fetches `Maganghub-logbook.txt` from GitHub and regenerates `.md` to match all its contents.
  Future<({GithubPushResult result, String txtContent, String mdContent})>
  syncMarkdownFromRemoteTxt() async {
    final ctx = await _resolveGithubContext();
    final remoteTxt = await _readRequiredRemoteTxt(ctx);
    final convertedMd = _formatter.convertTxtToMarkdown(remoteTxt);

    final result = await _githubApiService.pushFilesBatch(
      owner: ctx.owner,
      repo: ctx.repo,
      branch: ctx.branch,
      token: ctx.token,
      filesByPath: {ctx.mdPath: convertedMd},
      commitMessage: 'docs: sinkronkan ${ctx.mdPath} dari seluruh isi ${ctx.txtPath}',
    );

    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs,
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: ctx.settings.copyWith(
          branch: ctx.branch,
          alsoGenerateMarkdown: true,
          lastSyncedAt: DateTime.now(),
          lastCommitSha: result.commitSha,
        ),
      ),
    );

    return (result: result, txtContent: remoteTxt, mdContent: convertedMd);
  }

  /// Fetches `Maganghub-logbook.txt` from GitHub and returns both raw `.txt` and `.md` previews.
  Future<({String txtContent, String mdContent})> fetchRemoteLogbookPreview() async {
    final ctx = await _resolveGithubContext();
    final remoteTxt = await _readRequiredRemoteTxt(ctx);
    return (
      txtContent: remoteTxt,
      mdContent: _formatter.convertTxtToMarkdown(remoteTxt),
    );
  }

  Future<
    ({
      GithubSettings settings,
      String owner,
      String repo,
      String branch,
      String token,
      String txtPath,
      String mdPath,
    })
  >
  _resolveGithubContext() async {
    final settings = _bundle.githubSettings;
    if (!settings.isConfigured) {
      throw const GithubApiException(
        'Lengkapi pengaturan Owner & Repository GitHub terlebih dahulu.',
      );
    }

    final token = await _secretStore.readGithubToken();
    if (token == null || token.trim().isEmpty) {
      throw const GithubApiException(
        'Personal Access Token GitHub belum disimpan.',
      );
    }

    final owner = settings.owner.trim();
    final repo = settings.repo.trim();
    final trimmedToken = token.trim();
    final repoInfo = await _githubApiService.checkRepository(
      owner: owner,
      repo: repo,
      token: trimmedToken,
    );
    final branch = settings.branch.trim().isEmpty
        ? repoInfo.defaultBranch
        : settings.branch.trim();

    final txtPath = settings.txtFilePath.trim().isEmpty
        ? 'Maganghub-logbook.txt'
        : settings.txtFilePath.trim();
    final mdPath = settings.mdFilePath.trim().isEmpty
        ? 'Maganghub-logbook.md'
        : settings.mdFilePath.trim();

    return (
      settings: settings,
      owner: owner,
      repo: repo,
      branch: branch,
      token: trimmedToken,
      txtPath: txtPath,
      mdPath: mdPath,
    );
  }

  Future<String> _readRequiredRemoteTxt(
    ({
      GithubSettings settings,
      String owner,
      String repo,
      String branch,
      String token,
      String txtPath,
      String mdPath,
    })
    ctx,
  ) async {
    final remoteTxt = await _githubApiService.getFileContentOrNull(
      owner: ctx.owner,
      repo: ctx.repo,
      branch: ctx.branch,
      path: ctx.txtPath,
      token: ctx.token,
    );
    if (remoteTxt == null || remoteTxt.trim().isEmpty) {
      throw GithubApiException(
        'File ${ctx.txtPath} belum ditemukan atau kosong di branch ${ctx.branch}.',
      );
    }
    return remoteTxt;
  }

  /// Generates realistic demo data aligned with the user's workflow.
  Future<void> seedSampleData() async {
    final now = DateTime.now();
    final net1Id = _uuid.v4();
    final proj1Id = _uuid.v4();

    final dailyLogs = [
      DailyLogbookEntry(
        id: _uuid.v4(),
        date: now,
        activities: const [
          'Melakukan reset dan konfigurasi ulang 4 perangkat Wi-Fi menjadi mode Access Point beserta pembaruan SSID dan password.',
          'Mendokumentasikan progres migrasi pipeline dan pemeliharaan jaringan ke dalam logbook.',
        ],
        learning:
            'Melalui kegiatan ini, saya memahami cara menata ulang jaringan Wi-Fi multi-AP dengan SSID dan kredensial yang rapi serta mendokumentasikan pekerjaan teknis secara terstruktur.',
        obstacles:
            'Kendala yang dihadapi adalah beberapa router lama masih menyimpan konfigurasi IP DHCP aktif sehingga perlu dinonaktifkan terlebih dahulu agar berjalan mulus sebagai Access Point.',
        projectId: proj1Id,
        networkId: net1Id,
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
      ),
    ];

    final networks = [
      NetworkEntry(
        id: net1Id,
        siteName: 'AP Ruang Kerja Utama',
        ssid: 'KANTOR-AP-01',
        password: 'WifiKerja#2026',
        isAccessPoint: true,
        securityType: NetworkSecurityType.wpa2,
        notes: 'Mode Access Point, DHCP server dimatikan.',
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
        syncStatus: SyncStatus.synced,
      ),
      NetworkEntry(
        id: _uuid.v4(),
        siteName: 'AP Ruang Rapat',
        ssid: 'MEETING-AP-02',
        password: 'RapatNyaman#02',
        isAccessPoint: true,
        securityType: NetworkSecurityType.wpa2,
        notes: 'Mode Access Point.',
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
        syncStatus: SyncStatus.synced,
      ),
      NetworkEntry(
        id: _uuid.v4(),
        siteName: 'AP Lantai 2',
        ssid: 'LT2-AP-03',
        password: 'LantaiDua#03',
        isAccessPoint: true,
        securityType: NetworkSecurityType.wpa2,
        notes: 'Uplink kabel LAN dari switch utama.',
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now,
        syncStatus: SyncStatus.synced,
      ),
    ];

    final projects = [
      ProjectEntry(
        id: proj1Id,
        title: 'Penataan Ulang 4 Wi-Fi Access Point Kantor',
        clientOrSite: 'Area Kantor',
        category: 'Jaringan / Access Point',
        status: ProjectStatus.completed,
        startDate: now.subtract(const Duration(days: 3)),
        endDate: now,
        summary:
            'Reset ulang 4 router Wi-Fi, ubah ke mode Access Point, dan perbarui SSID serta password masing-masing.',
        howItRanSummary:
            'Setiap perangkat di-reset ke factory default terlebih dahulu, diatur mode AP, lalu diuji konektivitasnya satu per satu.',
        timelineLogs: [
          ProjectTimelineLog(
            id: _uuid.v4(),
            date: now.subtract(const Duration(days: 1)),
            title: 'Reset & Setting Mode Access Point',
            description:
                'Menonaktifkan DHCP server pada ke-4 router agar tidak bentrok dengan router utama.',
            blocker: 'Salah satu perangkat sempat konflik IP LAN default.',
            resolution: 'IP LAN AP diubah ke segmen bebas lalu reboot.',
          ),
        ],
        accomplishments: [
          ProjectAccomplishment(
            id: _uuid.v4(),
            title: '4 perangkat Wi-Fi aktif dalam mode Access Point',
            isDone: true,
            completedAt: now,
          ),
          ProjectAccomplishment(
            id: _uuid.v4(),
            title: 'Seluruh SSID & password baru tersimpan di aplikasi',
            isDone: true,
            completedAt: now,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now,
        syncStatus: SyncStatus.synced,
      ),
    ];

    final maintenanceLogs = [
      MaintenanceLog(
        id: _uuid.v4(),
        title: 'Pengecekan Rutin AP Ruang Kerja Utama',
        type: MaintenanceType.preventive,
        networkId: net1Id,
        projectId: proj1Id,
        siteName: 'AP Ruang Kerja Utama',
        performedAt: now.subtract(const Duration(days: 1)),
        issueFound: 'Koneksi sempat melambat saat banyak perangkat terhubung.',
        actionTaken:
            'Restart AP, cek konektor RJ45 uplink, dan verifikasi sinyal.',
        partsReplaced: '-',
        outcome: MaintenanceOutcome.resolved,
        nextDueDate: now.add(const Duration(days: 30)),
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
        syncStatus: SyncStatus.synced,
      ),
    ];

    await _saveBundle(
      LogbookBundle(
        dailyLogs: [...dailyLogs, ..._bundle.dailyLogs],
        networks: [...networks, ..._bundle.networks],
        projects: [...projects, ..._bundle.projects],
        maintenanceLogs: [...maintenanceLogs, ..._bundle.maintenanceLogs],
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> _markPendingDailyAsFailed() async {
    await _saveBundle(
      LogbookBundle(
        dailyLogs: _bundle.dailyLogs
            .map(
              (e) => e.syncStatus == SyncStatus.pending
                  ? e.copyWith(syncStatus: SyncStatus.failed)
                  : e,
            )
            .toList(),
        networks: _bundle.networks,
        projects: _bundle.projects,
        maintenanceLogs: _bundle.maintenanceLogs,
        githubSettings: _bundle.githubSettings,
      ),
    );
  }

  Future<void> _saveBundle(LogbookBundle updated) async {
    _bundle = updated;
    await _localStore.save(updated);
  }
}
