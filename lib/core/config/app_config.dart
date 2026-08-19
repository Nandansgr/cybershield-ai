class AppConfig {
  static const String appName = 'CyberShield AI';
  static const String appVersion = '1.0.0';
  static const String dbName = 'cybershield.db';
  static const int dbVersion = 1;
  static const int defaultPacketRate = 100;
  static const int maxPacketRate = 10000;
  static const int simulationIntervalMs = 50;
  static const int sessionTimeoutMinutes = 30;
  static const int maxLogEntriesPerPage = 100;
  static const int alertFlashDurationMs = 3000;
  static const String defaultExportPath = 'exports';
  static const List<String> supportedProtocols = [
    'TCP', 'UDP', 'ICMP', 'HTTP', 'HTTPS', 'FTP', 'SSH',
    'SMTP', 'POP3', 'IMAP', 'DNS', 'DHCP', 'TLS', 'ARP', 'NTP', 'SNMP'
  ];
  static const List<int> commonPorts = [21, 22, 23, 25, 53, 80, 110, 143, 443, 445, 993, 995, 1433, 3306, 3389, 5432, 6379, 8080, 8443, 27017];
  static const List<String> securityLevels = ['Normal', 'Low', 'Medium', 'High', 'Critical'];
  static const Map<String, String> threatColors = {
    'Normal': '#00E676',
    'Low': '#FFC107',
    'Medium': '#FF9800',
    'High': '#F44336',
    'Critical': '#B71C1C',
  };
}
