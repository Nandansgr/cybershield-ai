class AppConstants {
  static const String sessionKey = 'session_active';
  static const String usernameKey = 'username';
  static const String rememberMeKey = 'remember_me';
  static const String simSpeedKey = 'simulation_speed';
  static const String packetRateKey = 'packet_rate';
  static const String alarmVolumeKey = 'alarm_volume';
  static const String notificationsKey = 'notifications_enabled';
  static const String autoSaveKey = 'auto_save';
  static const String exportPathKey = 'export_path';

  static const List<String> ispList = [
    'Comcast', 'AT&T', 'Verizon', 'Spectrum', 'Cox',
    'Optimum', 'CenturyLink', 'Frontier', 'Xfinity', 'Google Fiber'
  ];

  static const List<String> osList = [
    'Windows 10', 'Windows 11', 'macOS Ventura', 'macOS Sonoma',
    'Ubuntu 22.04', 'Ubuntu 24.04', 'CentOS 7', 'CentOS 9',
    'Debian 12', 'Fedora 38', 'Android 14', 'iOS 17',
    'ChromeOS', 'FreeBSD', 'OpenBSD'
  ];

  static const List<String> appProtocols = [
    'HTTP/1.1', 'HTTP/2', 'HTTPS', 'FTP', 'SFTP', 'SSH-2',
    'SMTP', 'POP3', 'IMAP', 'DNS', 'DHCPv4', 'TLS 1.2',
    'TLS 1.3', 'NTPv4', 'SNMPv3', 'SMB', 'LDAP', 'RDP',
    'MySQL', 'PostgreSQL', 'MongoDB', 'Redis', 'Kafka'
  ];

  static const List<String> countries = [
    'United States', 'Canada', 'United Kingdom', 'Germany',
    'France', 'Japan', 'Australia', 'Brazil', 'India',
    'China', 'Russia', 'South Korea', 'Singapore', 'Netherlands',
    'Sweden', 'Norway', 'Switzerland', 'UAE', 'Israel', 'Spain'
  ];

  static const List<String> macPrefixes = [
    '00:1A:2B', '00:1B:44', '00:50:56', '00:0C:29',
    '08:00:27', '52:54:00', 'AC:1F:6B', 'B8:27:EB',
    'DC:A6:32', 'E0:2E:2B', 'F0:1F:AF', 'A4:5E:60',
    'C8:69:CD', '00:15:5D', '00:17:FA', '3C:22:FB',
    '04:7C:16', '18:03:73', '70:1C:E7', 'AC:1F:6B'
  ];

  static const List<String> blacklistedIPs = [
    '10.0.0.1', '10.0.0.2', '172.16.0.1', '172.16.0.2',
    '192.168.1.1', '192.168.1.2', '203.0.113.1', '203.0.113.2',
    '198.51.100.1', '198.51.100.2'
  ];
}
