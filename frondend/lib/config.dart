import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  // PC 本地地址（仅 Web 调试时使用）
  static const String localBaseUrl = "http://127.0.0.1:8000";

  // Android Emulator 使用的特殊地址
  static const String emulatorBaseUrl = "http://10.0.2.2:8000";

  // 真机调试（USB / WiFi），这里改成你电脑的局域网 IP
  // 在 cmd 输入 `ipconfig`，找到 IPv4 地址，比如 192.168.1.100
  static const String deviceBaseUrl = "http://192.168.1.9:8000";

  /// 根据平台自动返回合适的后端地址
  static String get baseUrl {
    if (kIsWeb) {
      // Web 模式 (Chrome 调试)
      return localBaseUrl;
    } else if (Platform.isAndroid) {
      // Android Emulator
      return emulatorBaseUrl;
    } else if (Platform.isIOS) {
      // iOS 模拟器一般也能访问 127.0.0.1
      return localBaseUrl;
    } else {
      // 其他情况（比如 Windows 桌面、真机调试）
      return deviceBaseUrl;
    }
  }
}
