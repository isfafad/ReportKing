import 'dart:convert';

import 'package:http/http.dart' as http;

/// Metadata returned when checking a target GitHub repository.
class GithubRepoInfo {
  const GithubRepoInfo({
    required this.fullName,
    required this.isPrivate,
    required this.defaultBranch,
  });

  final String fullName;
  final bool isPrivate;
  final String defaultBranch;
}

/// Result of a batch commit & push to GitHub.
class GithubPushResult {
  const GithubPushResult({
    required this.commitSha,
    required this.filesCount,
    required this.branch,
  });

  final String commitSha;
  final int filesCount;
  final String branch;
}

/// Exception thrown by [GithubApiService] with user-friendly Indonesian messages.
class GithubApiException implements Exception {
  const GithubApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Client for GitHub REST API v3 to validate repos and batch-push logbook files.
class GithubApiService {
  GithubApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.github.com';
  final http.Client _client;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'Content-Type': 'application/json',
    'User-Agent': 'ReportKing-Flutter/1.0',
  };

  /// Verifies token access and retrieves repository visibility and default branch.
  Future<GithubRepoInfo> checkRepository({
    required String owner,
    required String repo,
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/repos/$owner/$repo');
    final response = await _client.get(uri, headers: _headers(token));
    _throwIfError(response, context: 'Memeriksa repository $owner/$repo');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return GithubRepoInfo(
      fullName: data['full_name'] as String? ?? '$owner/$repo',
      isPrivate: data['private'] as bool? ?? false,
      defaultBranch: data['default_branch'] as String? ?? 'main',
    );
  }

  /// Fetches the UTF-8 text content of a file at [path] on [branch], or `null` if missing.
  Future<String?> getFileContentOrNull({
    required String owner,
    required String repo,
    required String branch,
    required String path,
    required String token,
  }) async {
    final normalizedPath = path
        .trim()
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'^/+|/+$'), '');
    final encodedPath = normalizedPath
        .split('/')
        .map(Uri.encodeComponent)
        .join('/');
    final uri = Uri.parse(
      '$_baseUrl/repos/$owner/$repo/contents/$encodedPath',
    ).replace(queryParameters: {'ref': branch});

    final response = await _client.get(uri, headers: _headers(token));
    if (response.statusCode == 404) {
      return null;
    }
    _throwIfError(response, context: 'Membaca file $normalizedPath');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rawBase64 = (data['content'] as String? ?? '').replaceAll(
      RegExp(r'\s+'),
      '',
    );
    if (rawBase64.isEmpty) return '';
    return utf8.decode(base64Decode(rawBase64));
  }

  /// Creates a new repository under the authenticated user's account.
  Future<GithubRepoInfo> createRepository({
    required String name,
    required String token,
    bool isPrivate = true,
    String description = 'ReportKing IT & Network Engineering Logbook',
  }) async {
    final uri = Uri.parse('$_baseUrl/user/repos');
    final response = await _client.post(
      uri,
      headers: _headers(token),
      body: jsonEncode({
        'name': name,
        'private': isPrivate,
        'description': description,
        'auto_init': true,
      }),
    );
    _throwIfError(response, context: 'Membuat repository $name');

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return GithubRepoInfo(
      fullName: data['full_name'] as String? ?? name,
      isPrivate: data['private'] as bool? ?? isPrivate,
      defaultBranch: data['default_branch'] as String? ?? 'main',
    );
  }

  /// Commits and pushes [filesByPath] to [branch] in a single atomic Git commit.
  Future<GithubPushResult> pushFilesBatch({
    required String owner,
    required String repo,
    required String branch,
    required String token,
    required Map<String, String> filesByPath,
    required String commitMessage,
  }) async {
    if (filesByPath.isEmpty) {
      throw const GithubApiException('Tidak ada file logbook untuk di-push.');
    }

    final headers = _headers(token);
    var headCommitSha = await _getBranchHeadShaOrNull(
      owner: owner,
      repo: repo,
      branch: branch,
      headers: headers,
    );

    if (headCommitSha == null) {
      await _initializeEmptyBranch(
        owner: owner,
        repo: repo,
        branch: branch,
        headers: headers,
      );
      headCommitSha = await _getBranchHeadShaOrNull(
        owner: owner,
        repo: repo,
        branch: branch,
        headers: headers,
      );
      if (headCommitSha == null) {
        throw GithubApiException(
          'Branch "$branch" tidak ditemukan setelah inisialisasi.',
        );
      }
    }

    final commitResp = await _client.get(
      Uri.parse('$_baseUrl/repos/$owner/$repo/git/commits/$headCommitSha'),
      headers: headers,
    );
    _throwIfError(commitResp, context: 'Membaca commit terakhir');
    final commitJson = jsonDecode(commitResp.body) as Map<String, dynamic>;
    final treeMap = commitJson['tree'] as Map<String, dynamic>;
    final baseTreeSha = treeMap['sha'] as String;

    final treeItems = filesByPath.entries
        .map(
          (entry) => {
            'path': entry.key,
            'mode': '100644',
            'type': 'blob',
            'content': entry.value,
          },
        )
        .toList();

    final createTreeResp = await _client.post(
      Uri.parse('$_baseUrl/repos/$owner/$repo/git/trees'),
      headers: headers,
      body: jsonEncode({'base_tree': baseTreeSha, 'tree': treeItems}),
    );
    _throwIfError(createTreeResp, context: 'Membuat Git tree logbook');
    final newTreeSha =
        (jsonDecode(createTreeResp.body) as Map<String, dynamic>)['sha']
            as String;

    final createCommitResp = await _client.post(
      Uri.parse('$_baseUrl/repos/$owner/$repo/git/commits'),
      headers: headers,
      body: jsonEncode({
        'message': commitMessage,
        'tree': newTreeSha,
        'parents': [headCommitSha],
      }),
    );
    _throwIfError(createCommitResp, context: 'Membuat commit GitHub');
    final newCommitSha =
        (jsonDecode(createCommitResp.body) as Map<String, dynamic>)['sha']
            as String;

    final updateRefResp = await _client.patch(
      Uri.parse('$_baseUrl/repos/$owner/$repo/git/refs/heads/$branch'),
      headers: headers,
      body: jsonEncode({'sha': newCommitSha, 'force': false}),
    );
    _throwIfError(updateRefResp, context: 'Memperbarui branch $branch');

    return GithubPushResult(
      commitSha: newCommitSha,
      filesCount: filesByPath.length,
      branch: branch,
    );
  }

  Future<String?> _getBranchHeadShaOrNull({
    required String owner,
    required String repo,
    required String branch,
    required Map<String, String> headers,
  }) async {
    final resp = await _client.get(
      Uri.parse('$_baseUrl/repos/$owner/$repo/git/ref/heads/$branch'),
      headers: headers,
    );

    if (resp.statusCode == 404 || resp.statusCode == 409) {
      return null;
    }
    _throwIfError(resp, context: 'Membaca ref branch $branch');
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final obj = json['object'] as Map<String, dynamic>;
    return obj['sha'] as String;
  }

  Future<void> _initializeEmptyBranch({
    required String owner,
    required String repo,
    required String branch,
    required Map<String, String> headers,
  }) async {
    final initContent = base64Encode(
      utf8.encode('# ReportKing Logbook\n\nInisialisasi repository logbook.\n'),
    );
    final resp = await _client.put(
      Uri.parse('$_baseUrl/repos/$owner/$repo/contents/README.md'),
      headers: headers,
      body: jsonEncode({
        'message': 'chore: initialize ReportKing logbook repository',
        'content': initContent,
        'branch': branch,
      }),
    );
    _throwIfError(resp, context: 'Menginisialisasi branch $branch');
  }

  void _throwIfError(http.Response response, {required String context}) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    String apiMessage = '';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        apiMessage = decoded['message'] as String;
      }
    } catch (_) {
      // Ignore non-JSON body.
    }

    final hint = switch (response.statusCode) {
      401 => 'Token GitHub tidak valid atau kedaluwarsa.',
      403 => 'Akses ditolak. Pastikan PAT memiliki izin Contents (Read & Write).',
      404 => 'Repository atau branch tidak ditemukan.',
      422 => 'Data permintaan ditolak GitHub ($apiMessage).',
      _ => apiMessage.isNotEmpty ? apiMessage : 'HTTP ${response.statusCode}',
    };

    throw GithubApiException(
      '$context gagal: $hint',
      statusCode: response.statusCode,
    );
  }
}
