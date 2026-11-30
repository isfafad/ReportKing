import 'sync_status.dart';

/// Wi-Fi encryption/security protocol.
enum NetworkSecurityType {
  wpa3('WPA3', 'WPA'),
  wpa2('WPA2', 'WPA'),
  wpa('WPA', 'WPA'),
  wep('WEP', 'WEP'),
  open('Open', 'nopass');

  const NetworkSecurityType(this.label, this.qrType);
  final String label;
  final String qrType;

  static NetworkSecurityType fromNameOrDefault(String? name) {
    return NetworkSecurityType.values.firstWhere(
      (e) => e.name == name,
      orElse: () => NetworkSecurityType.wpa2,
    );
  }
}

/// Wireless frequency band.
enum WifiBand {
  band24('2.4 GHz'),
  band5('5 GHz'),
  band6('6 GHz'),
  dualBand('Dual-Band (2.4/5 GHz)'),
  triBand('Tri-Band (2.4/5/6 GHz)');

  const WifiBand(this.label);
  final String label;

  static WifiBand fromNameOrDefault(String? name) {
    return WifiBand.values.firstWhere(
      (e) => e.name == name,
      orElse: () => WifiBand.dualBand,
    );
  }
}

/// Network inventory and credential record for a site/SSID.
class NetworkEntry {
  const NetworkEntry({
    required this.id,
    required this.siteName,
    required this.ssid,
    required this.password,
    this.isAccessPoint = true,
    this.securityType = NetworkSecurityType.wpa2,
    this.band = WifiBand.dualBand,
    this.locationDetail = '',
    this.gatewayIp = '',
    this.subnetCidr = '',
    this.dnsServers = '',
    this.vlanId = '',
    this.ispName = '',
    this.ispAccountNumber = '',
    this.deviceModel = '',
    this.deviceIp = '',
    this.macAddress = '',
    this.adminUsername = '',
    this.adminPassword = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  final String id;
  final String siteName;
  final bool isAccessPoint;
  final String locationDetail;
  final String ssid;
  final String password;
  final NetworkSecurityType securityType;
  final WifiBand band;
  final String gatewayIp;
  final String subnetCidr;
  final String dnsServers;
  final String vlanId;
  final String ispName;
  final String ispAccountNumber;
  final String deviceModel;
  final String deviceIp;
  final String macAddress;
  final String adminUsername;
  final String adminPassword;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SyncStatus syncStatus;

  /// Generates a standard Wi-Fi QR payload (`WIFI:T:...;S:...;P:...;;`).
  String toWifiQrPayload() {
    final escapedSsid = _escapeWifiField(ssid);
    final escapedPass = _escapeWifiField(password);
    if (securityType == NetworkSecurityType.open) {
      return 'WIFI:T:nopass;S:$escapedSsid;;';
    }
    return 'WIFI:T:${securityType.qrType};S:$escapedSsid;P:$escapedPass;;';
  }

  static String _escapeWifiField(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll(':', r'\:');
  }

  NetworkEntry copyWith({
    String? id,
    String? siteName,
    bool? isAccessPoint,
    String? locationDetail,
    String? ssid,
    String? password,
    NetworkSecurityType? securityType,
    WifiBand? band,
    String? gatewayIp,
    String? subnetCidr,
    String? dnsServers,
    String? vlanId,
    String? ispName,
    String? ispAccountNumber,
    String? deviceModel,
    String? deviceIp,
    String? macAddress,
    String? adminUsername,
    String? adminPassword,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return NetworkEntry(
      id: id ?? this.id,
      siteName: siteName ?? this.siteName,
      isAccessPoint: isAccessPoint ?? this.isAccessPoint,
      locationDetail: locationDetail ?? this.locationDetail,
      ssid: ssid ?? this.ssid,
      password: password ?? this.password,
      securityType: securityType ?? this.securityType,
      band: band ?? this.band,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      subnetCidr: subnetCidr ?? this.subnetCidr,
      dnsServers: dnsServers ?? this.dnsServers,
      vlanId: vlanId ?? this.vlanId,
      ispName: ispName ?? this.ispName,
      ispAccountNumber: ispAccountNumber ?? this.ispAccountNumber,
      deviceModel: deviceModel ?? this.deviceModel,
      deviceIp: deviceIp ?? this.deviceIp,
      macAddress: macAddress ?? this.macAddress,
      adminUsername: adminUsername ?? this.adminUsername,
      adminPassword: adminPassword ?? this.adminPassword,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'siteName': siteName,
      'isAccessPoint': isAccessPoint,
      'locationDetail': locationDetail,
      'ssid': ssid,
      'password': password,
      'securityType': securityType.name,
      'band': band.name,
      'gatewayIp': gatewayIp,
      'subnetCidr': subnetCidr,
      'dnsServers': dnsServers,
      'vlanId': vlanId,
      'ispName': ispName,
      'ispAccountNumber': ispAccountNumber,
      'deviceModel': deviceModel,
      'deviceIp': deviceIp,
      'macAddress': macAddress,
      'adminUsername': adminUsername,
      'adminPassword': adminPassword,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory NetworkEntry.fromJson(Map<String, dynamic> json) {
    return NetworkEntry(
      id: json['id'] as String,
      siteName: json['siteName'] as String? ?? '',
      isAccessPoint: json['isAccessPoint'] as bool? ?? true,
      locationDetail: json['locationDetail'] as String? ?? '',
      ssid: json['ssid'] as String? ?? '',
      password: json['password'] as String? ?? '',
      securityType: NetworkSecurityType.fromNameOrDefault(
        json['securityType'] as String?,
      ),
      band: WifiBand.fromNameOrDefault(json['band'] as String?),
      gatewayIp: json['gatewayIp'] as String? ?? '',
      subnetCidr: json['subnetCidr'] as String? ?? '',
      dnsServers: json['dnsServers'] as String? ?? '',
      vlanId: json['vlanId'] as String? ?? '',
      ispName: json['ispName'] as String? ?? '',
      ispAccountNumber: json['ispAccountNumber'] as String? ?? '',
      deviceModel: json['deviceModel'] as String? ?? '',
      deviceIp: json['deviceIp'] as String? ?? '',
      macAddress: json['macAddress'] as String? ?? '',
      adminUsername: json['adminUsername'] as String? ?? '',
      adminPassword: json['adminPassword'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      syncStatus: SyncStatus.fromNameOrDefault(json['syncStatus'] as String?),
    );
  }
}
