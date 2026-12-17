import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

// ===================== UUID KHỚP 100% FIRMWARE ESP32 =====================
const String kServiceUuid = '6E400001-B5A3-F393-E0A9-E50E24DCCA9E';
const String kCharRxUuid  = '6E400002-B5A3-F393-E0A9-E50E24DCCA9E';
const String kCharTxUuid  = '6E400003-B5A3-F393-E0A9-E50E24DCCA9E';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const SkunBalanceApp());
}

// ===================== 5 BỘ THEME MÀU SẮC =====================
class AppThemePalette {
  final String name;
  final Color bg;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color accent;
  final Color accent2;
  final Color success;
  final Color danger;
  final Color warn;
  final Color text;
  final Color muted;

  const AppThemePalette({
    required this.name,
    required this.bg,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.accent,
    required this.accent2,
    required this.success,
    required this.danger,
    required this.warn,
    required this.text,
    required this.muted,
  });
}

const List<AppThemePalette> kThemes = [
  AppThemePalette(
    name: 'Cyber Neon',
    bg: Color(0xFF070B14),
    card: Color(0xFF101829),
    cardAlt: Color(0xFF0B1120),
    border: Color(0xFF1E2D4A),
    accent: Color(0xFF00E5FF),
    accent2: Color(0xFF7C3AED),
    success: Color(0xFF00E676),
    danger: Color(0xFFFF3B5C),
    warn: Color(0xFFFFB300),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFF7F93B0),
  ),
  AppThemePalette(
    name: 'Synthwave',
    bg: Color(0xFF0D061A),
    card: Color(0xFF190E30),
    cardAlt: Color(0xFF120924),
    border: Color(0xFF361D5E),
    accent: Color(0xFFFF2E93),
    accent2: Color(0xFF00F0FF),
    success: Color(0xFF2EE59D),
    danger: Color(0xFFFF4D4D),
    warn: Color(0xFFFFD166),
    text: Color(0xFFFAF5FF),
    muted: Color(0xFFA78BFA),
  ),
  AppThemePalette(
    name: 'Racing Red',
    bg: Color(0xFF0C090A),
    card: Color(0xFF1A1215),
    cardAlt: Color(0xFF120D0F),
    border: Color(0xFF3D2229),
    accent: Color(0xFFFF3B30),
    accent2: Color(0xFFFF9500),
    success: Color(0xFF30D158),
    danger: Color(0xFFFF1744),
    warn: Color(0xFFFFD60A),
    text: Color(0xFFF8FAFC),
    muted: Color(0xFFA88B92),
  ),
  AppThemePalette(
    name: 'Matrix HUD',
    bg: Color(0xFF040D08),
    card: Color(0xFF0A1D12),
    cardAlt: Color(0xFF07140D),
    border: Color(0xFF17422A),
    accent: Color(0xFF00FF88),
    accent2: Color(0xFF00D4FF),
    success: Color(0xFF2ED573),
    danger: Color(0xFFFF4757),
    warn: Color(0xFFECCC68),
    text: Color(0xFFECFDF5),
    muted: Color(0xFF6EE7B7),
  ),
  AppThemePalette(
    name: 'Gold Carbon',
    bg: Color(0xFF0B0B0D),
    card: Color(0xFF17171C),
    cardAlt: Color(0xFF111115),
    border: Color(0xFF33302A),
    accent: Color(0xFFF5B041),
    accent2: Color(0xFF5DADE2),
    success: Color(0xFF2ECC71),
    danger: Color(0xFFE74C3C),
    warn: Color(0xFFF4D03F),
    text: Color(0xFFFBFBFB),
    muted: Color(0xFF9E998E),
  ),
];

class FaceItem {
  final int id;
  final String emoji;
  final String label;
  final Color color;
  const FaceItem(this.id, this.emoji, this.label, this.color);
}

const List<FaceItem> kFaces = [
  FaceItem(0, '🙂', 'Bình thường', Color(0xFF0284C7)),
  FaceItem(1, '😄', 'Vui vẻ', Color(0xFF16A34A)),
  FaceItem(2, '😠', 'Tức giận', Color(0xFFDC2626)),
  FaceItem(3, '😴', 'Buồn ngủ', Color(0xFF6366F1)),
  FaceItem(4, '😍', 'Yêu thích', Color(0xFFDB2777)),
  FaceItem(5, '😲', 'Ngạc nhiên', Color(0xFFD97706)),
  FaceItem(6, '😵', 'Chóng mặt', Color(0xFF7C3AED)),
  FaceItem(7, '😎', 'Cực ngầu', Color(0xFF0D9488)),
];

class MacroStep {
  final double durationSec;
  final double drive;
  final double turn;
  final int? face;
  const MacroStep(this.durationSec, this.drive, this.turn, [this.face]);
}

class SkunBalanceApp extends StatelessWidget {
  const SkunBalanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Skun Balance Studio',
      home: BalanceStudioHome(),
    );
  }
}

class BalanceStudioHome extends StatefulWidget {
  const BalanceStudioHome({super.key});

  @override
  State<BalanceStudioHome> createState() => _BalanceStudioHomeState();
}

class _BalanceStudioHomeState extends State<BalanceStudioHome> {
  // Giao diện & điều hướng
  int _tabIndex = 0;
  int _themeIndex = 0;
  int _oledStyle = 0; // 0: Vàng-Xanh, 1: Xanh Cyan, 2: Trắng

  AppThemePalette get t => kThemes[_themeIndex];

  // BLE
  BluetoothDevice? _device;
  BluetoothCharacteristic? _rxChar;
  BluetoothCharacteristic? _txChar;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _rxSub;
  bool _connected = false;
  bool _connecting = false;
  bool _writeBusy = false;
  String _rxBuffer = '';

  // Telemetry từ ESP32
  double _angle = 0.0;
  double _speed = 0.0;
  double _batV = 12.2;
  int _batPct = 85;
  bool _fallen = false;
  bool _motorEnabled = true;
  int _activeFace = 0;

  // Thông số PID
  double _kp = 180.0;
  double _ki = 650.0;
  double _kd = 8.5;
  double _kv = 0.0022;
  double _angleOffset = 0.0;
  double _maxSpeed = 4500.0;
  bool _invAngle = false;
  bool _invMotorL = false;
  bool _invMotorR = true;
  DateTime _lastPidSend = DateTime.fromMillisecondsSinceEpoch(0);

  // Điều khiển & tùy biến cảm giác lái
  double _joyDrive = 0.0; // -1..1
  double _joyTurn = 0.0;  // -1..1
  double _maxDrivePitch = 4.0;
  double _maxTurnSpeed = 750.0;
  double _deadzone = 0.08;
  bool _expoCurve = true;
  bool _hapticEnabled = true;
  bool _autoEmotion = false;

  // Demo, Macro, Oscilloscope, Console
  bool _demoMode = false;
  double _demoTime = 0.0;
  double _wheelPhase = 0.0;
  final List<MacroStep> _macroQueue = [];
  DateTime _macroStepEnd = DateTime.fromMillisecondsSinceEpoch(0);
  double _macroDrive = 0.0;
  double _macroTurn = 0.0;
  DateTime _stillSince = DateTime.now();
  DateTime _lastAutoFace = DateTime.fromMillisecondsSinceEpoch(0);

  final List<double> _angleHist = List<double>.filled(100, 0.0, growable: true);
  final List<double> _speedHist = List<double>.filled(100, 0.0, growable: true);
  bool _scopePaused = false;
  bool _showAngleWave = true;
  bool _showSpeedWave = true;

  final List<String> _logs = [];
  bool _logTelemetry = false;
  final TextEditingController _cmdCtrl = TextEditingController();

  Timer? _tickTimer;
  int _tickCount = 0;

  @override
  void initState() {
    super.initState();
    _addLog('Skun Balance Studio APK sẵn sàng.');
    _tickTimer = Timer.periodic(const Duration(milliseconds: 33), (_) => _onTick());
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _connSub?.cancel();
    _rxSub?.cancel();
    _device?.disconnect();
    _cmdCtrl.dispose();
    super.dispose();
  }

  void _haptic([bool heavy = false]) {
    if (!_hapticEnabled) return;
    if (heavy) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _addLog(String msg) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _logs.add('[$ts] $msg');
    if (_logs.length > 120) _logs.removeAt(0);
  }

  // ===================== VÒNG LẶP 30 FPS (LÁI + HUD + OLED + MACRO) =====================
  void _onTick() {
    if (!mounted) return;
    final now = DateTime.now();

    // 1. Xử lý Macro biểu diễn
    if (_macroQueue.isNotEmpty && now.isAfter(_macroStepEnd)) {
      final step = _macroQueue.removeAt(0);
      _macroDrive = step.drive;
      _macroTurn = step.turn;
      _macroStepEnd = now.add(Duration(milliseconds: (step.durationSec * 1000).round()));
      if (step.face != null) _selectFace(step.face!);
    } else if (_macroQueue.isEmpty && now.isAfter(_macroStepEnd)) {
      if (_macroDrive != 0.0 || _macroTurn != 0.0) {
        _macroDrive = 0.0;
        _macroTurn = 0.0;
        _sendBle('M:0.0,0.0', silent: true);
      }
    }

    // 2. Tính lực lái sau deadzone & đường cong Expo
    final rawD = (_joyDrive + _macroDrive).clamp(-1.0, 1.0);
    final rawT = (_joyTurn + _macroTurn).clamp(-1.0, 1.0);
    final drv = _applyCurve(rawD) * _maxDrivePitch;
    final trn = _applyCurve(rawT) * _maxTurnSpeed;

    // Gửi lệnh lái BLE ở 15Hz (mỗi 2 tick)
    _tickCount++;
    if (_connected && _tickCount % 2 == 0) {
      if (drv != 0.0 || trn != 0.0) {
        _sendBle('M:${drv.toStringAsFixed(2)},${trn.toStringAsFixed(0)}', silent: true);
      }
    }

    // 3. Mô phỏng vật lý khi bật Demo Mode
    if (_demoMode && !_connected) {
      _demoTime += 0.033;
      if (_motorEnabled) {
        final target = drv + math.sin(_demoTime * 2.5) * 0.8;
        _angle += (target - _angle) * 0.16;
        _speed += ((drv * 520.0 + math.sin(_demoTime * 3.1) * 140.0) - _speed) * 0.14;
        _fallen = false;
      } else {
        _angle += (44.0 - _angle) * 0.1;
        _speed *= 0.85;
        _fallen = _angle.abs() > 38.0;
      }
      _pushScope(_angle, _speed);
    }

    // 4. Tự động đổi biểu cảm OLED
    if (_autoEmotion && now.difference(_lastAutoFace).inMilliseconds > 1000) {
      if (_angle.abs() > 15.0 && !_fallen) {
        _setAutoFace(5); // Ngạc nhiên
      } else if (drv.abs() > 2.2 || trn.abs() > 450) {
        _setAutoFace(7); // Cực ngầu
        _stillSince = now;
      } else if (drv.abs() > 0.3 || trn.abs() > 100) {
        _setAutoFace(1); // Vui vẻ
        _stillSince = now;
      } else if (now.difference(_stillSince).inSeconds > 12) {
        _setAutoFace(3); // Buồn ngủ
      } else {
        _setAutoFace(0); // Bình thường
      }
    }

    _wheelPhase = (_wheelPhase + _speed * 0.012) % 360.0;
    setState(() {});
  }

  double _applyCurve(double val) {
    if (val.abs() < _deadzone) return 0.0;
    double s = (val.abs() - _deadzone) / math.max(0.01, 1.0 - _deadzone);
    if (_expoCurve) s = 0.45 * s + 0.55 * s * s;
    return val < 0 ? -s : s;
  }

  void _setAutoFace(int id) {
    if (_activeFace == id) return;
    _lastAutoFace = DateTime.now();
    _selectFace(id);
  }

  void _pushScope(double ang, double spd) {
    if (_scopePaused) return;
    _angleHist.add(ang);
    _speedHist.add(spd);
    if (_angleHist.length > 100) _angleHist.removeAt(0);
    if (_speedHist.length > 100) _speedHist.removeAt(0);
  }

  // ===================== XỬ LÝ BLUETOOTH BLE =====================
  Future<bool> _ensureBlePermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? true;
    final connOk = statuses[Permission.bluetoothConnect]?.isGranted ?? true;
    if (!scanOk || !connOk) {
      _showToast('Cần cấp quyền Bluetooth (Thiết bị ở gần) để quét xe!', isError: true);
      return false;
    }

    final state = await FlutterBluePlus.adapterState.first;
    if (state != BluetoothAdapterState.on) {
      try {
        await FlutterBluePlus.turnOn();
      } catch (_) {
        _showToast('Hãy bật Bluetooth trên điện thoại trước!', isError: true);
        return false;
      }
    }
    return true;
  }

  Future<void> _openBleScanner() async {
    if (!await _ensureBlePermissions()) return;
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: t.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: SizedBox(
            height: 400,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                  child: Row(
                    children: [
                      Icon(Icons.bluetooth_searching, color: t.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Chọn xe ESP32 (Skun_BalanceBot)',
                          style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      StreamBuilder<bool>(
                        stream: FlutterBluePlus.isScanning,
                        initialData: true,
                        builder: (_, snap) {
                          if (snap.data == true) {
                            return SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
                            );
                          }
                          return TextButton(
                            onPressed: () => FlutterBluePlus.startScan(timeout: const Duration(seconds: 6)),
                            child: Text('Quét lại', style: TextStyle(color: t.accent)),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: t.border, height: 1),
                Expanded(
                  child: StreamBuilder<List<ScanResult>>(
                    stream: FlutterBluePlus.scanResults,
                    initialData: const [],
                    builder: (_, snap) {
                      final results = List<ScanResult>.from(snap.data ?? [])
                        ..removeWhere((r) {
                          final name = r.device.platformName.isNotEmpty
                              ? r.device.platformName
                              : r.advertisementData.advName;
                          return name.isEmpty;
                        });
                      results.sort((a, b) {
                        final na = a.device.platformName.isNotEmpty
                            ? a.device.platformName
                            : a.advertisementData.advName;
                        final nb = b.device.platformName.isNotEmpty
                            ? b.device.platformName
                            : b.advertisementData.advName;
                        final sa = na.contains('Skun') ? 0 : 1;
                        final sb = nb.contains('Skun') ? 0 : 1;
                        if (sa != sb) return sa.compareTo(sb);
                        return b.rssi.compareTo(a.rssi);
                      });

                      if (results.isEmpty) {
                        return Center(
                          child: Text(
                            'Đang tìm thiết bị BLE...\nĐảm bảo xe đã bật nguồn.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: t.muted),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: results.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final r = results[i];
                          final name = r.device.platformName.isNotEmpty
                              ? r.device.platformName
                              : r.advertisementData.advName;
                          final isSkun = name.contains('Skun');
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.pop(ctx);
                              _connectToDevice(r.device, name);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: t.cardAlt,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: isSkun ? t.accent : t.border, width: isSkun ? 1.6 : 1),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.smart_toy, color: isSkun ? t.accent : t.muted),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(name,
                                            style: TextStyle(
                                                color: t.text, fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text(r.device.remoteId.str,
                                            style: TextStyle(color: t.muted, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  Text('${r.rssi} dBm',
                                      style: TextStyle(color: t.accent, fontWeight: FontWeight.w600, fontSize: 12)),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(() => FlutterBluePlus.stopScan());
  }

  Future<void> _connectToDevice(BluetoothDevice dev, String name) async {
    setState(() => _connecting = true);
    _addLog('Đang kết nối tới $name...');
    try {
      await FlutterBluePlus.stopScan();
      await dev.connect(timeout: const Duration(seconds: 10));
      _device = dev;

      _connSub?.cancel();
      _connSub = dev.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected && mounted) {
          setState(() {
            _connected = false;
            _connecting = false;
            _rxChar = null;
            _txChar = null;
          });
          _addLog('Đã ngắt kết nối BLE.');
        }
      });

      final services = await dev.discoverServices();
      BluetoothCharacteristic? rx;
      BluetoothCharacteristic? tx;
      for (final s in services) {
        if (s.uuid == Guid(kServiceUuid)) {
          for (final c in s.characteristics) {
            if (c.uuid == Guid(kCharRxUuid)) rx = c;
            if (c.uuid == Guid(kCharTxUuid)) tx = c;
          }
        }
      }

      if (rx == null || tx == null) {
        await dev.disconnect();
        throw Exception('Không tìm thấy Nordic UART Service trên thiết bị.');
      }

      _rxChar = rx;
      _txChar = tx;

      await tx.setNotifyValue(true);
      _rxSub?.cancel();
      _rxSub = tx.onValueReceived.listen(_onBleData);

      setState(() {
        _connected = true;
        _connecting = false;
        _demoMode = false;
      });
      _haptic(true);
      _addLog('Kết nối thành công $name!');
      _showToast('Đã kết nối $name!');

      // Yêu cầu đồng bộ thông số PID từ ESP32
      Future.delayed(const Duration(milliseconds: 350), () => _sendBle('G'));
    } catch (e) {
      setState(() {
        _connected = false;
        _connecting = false;
      });
      _addLog('Lỗi kết nối: $e');
      _showToast('Kết nối thất bại: $e', isError: true);
    }
  }

  Future<void> _disconnect() async {
    try {
      await _device?.disconnect();
    } catch (_) {}
    setState(() {
      _connected = false;
      _rxChar = null;
      _txChar = null;
    });
  }

  void _onBleData(List<int> data) {
    final chunk = utf8.decode(data, allowMalformed: true);
    _rxBuffer += chunk;
    while (_rxBuffer.contains('\n')) {
      final idx = _rxBuffer.indexOf('\n');
      final line = _rxBuffer.substring(0, idx).trim();
      _rxBuffer = _rxBuffer.substring(idx + 1);
      if (line.isNotEmpty) _handleBleLine(line);
    }
  }

  void _handleBleLine(String line) {
    if (line.startsWith('T:')) {
      if (_logTelemetry) _addLog('RX << $line');
      final p = line.substring(2).split(',');
      if (p.length >= 6) {
        _angle = double.tryParse(p[0]) ?? _angle;
        _batV = double.tryParse(p[1]) ?? _batV;
        _batPct = int.tryParse(p[2]) ?? _batPct;
        _fallen = (int.tryParse(p[3]) ?? 0) != 0;
        _motorEnabled = (int.tryParse(p[4]) ?? 1) != 0;
        _speed = double.tryParse(p[5]) ?? _speed;
        _pushScope(_angle, _speed);
      }
    } else if (line.startsWith('C:')) {
      _addLog('RX << $line');
      final p = line.substring(2).split(',');
      if (p.length >= 11) {
        setState(() {
          _kp = double.tryParse(p[0]) ?? _kp;
          _ki = double.tryParse(p[1]) ?? _ki;
          _kd = double.tryParse(p[2]) ?? _kd;
          _kv = double.tryParse(p[3]) ?? _kv;
          _angleOffset = double.tryParse(p[4]) ?? _angleOffset;
          _maxSpeed = double.tryParse(p[5]) ?? _maxSpeed;
          _invAngle = (int.tryParse(p[6]) ?? 0) != 0;
          _invMotorL = (int.tryParse(p[7]) ?? 0) != 0;
          _invMotorR = (int.tryParse(p[8]) ?? 1) != 0;
          _activeFace = (int.tryParse(p[9]) ?? 0).clamp(0, 7);
          _motorEnabled = (int.tryParse(p[10]) ?? 1) != 0;
        });
      }
    } else if (line.startsWith('OK:SAVED')) {
      _addLog('ESP32: Đã lưu Flash NVS!');
      _haptic(true);
      _showToast('💾 Đã lưu cấu hình vào Flash ESP32!');
    } else {
      _addLog('RX << $line');
    }
  }

  Future<void> _sendBle(String cmd, {bool silent = false}) async {
    if (!silent) _addLog('TX >> $cmd');
    if (!_connected || _rxChar == null) return;
    if (silent && _writeBusy) return; // Bỏ qua gói lái trùng nếu BLE đang bận
    _writeBusy = true;
    try {
      final bytes = utf8.encode('$cmd\n');
      final noResp = _rxChar!.properties.writeWithoutResponse;
      await _rxChar!.write(bytes, withoutResponse: noResp);
    } catch (_) {}
    _writeBusy = false;
  }

  // ===================== LỆNH ĐIỀU KHIỂN & PID =====================
  void _selectFace(int id) {
    _haptic();
    setState(() => _activeFace = id);
    _sendBle('F:$id');
  }

  void _toggleMotor() {
    _haptic(true);
    setState(() => _motorEnabled = !_motorEnabled);
    _sendBle('E:${_motorEnabled ? 1 : 0}');
  }

  void _emergencyStop() {
    _haptic(true);
    _macroQueue.clear();
    _macroDrive = 0;
    _macroTurn = 0;
    setState(() => _motorEnabled = false);
    _sendBle('E:0');
    _sendBle('M:0.0,0.0', silent: true);
  }

  void _runMacro(String kind) {
    _haptic(true);
    _macroQueue.clear();
    if (kind == 'dance') {
      _macroQueue.addAll(const [
        MacroStep(0.45, 0.0, 0.75, 1),
        MacroStep(0.45, 0.0, -0.75),
        MacroStep(0.45, 0.0, 0.75),
        MacroStep(0.45, 0.0, -0.75),
        MacroStep(0.35, 0.45, 0.0, 4),
        MacroStep(0.35, -0.45, 0.0),
      ]);
    } else if (kind == 'spin') {
      _macroQueue.add(const MacroStep(1.4, 0.0, 1.0, 7));
    } else if (kind == 'nod') {
      _macroQueue.addAll(const [
        MacroStep(0.4, 0.55, 0.0, 4),
        MacroStep(0.4, -0.55, 0.0),
        MacroStep(0.4, 0.55, 0.0, 1),
        MacroStep(0.4, -0.4, 0.0),
      ]);
    }
    _macroStepEnd = DateTime.fromMillisecondsSinceEpoch(0);
    _addLog('[MACRO] Chạy hiệu ứng: $kind');
  }

  void _stopMacro() {
    _haptic();
    _macroQueue.clear();
    _macroDrive = 0;
    _macroTurn = 0;
    _sendBle('M:0.0,0.0');
  }

  void _sendPidThrottled() {
    final now = DateTime.now();
    if (now.difference(_lastPidSend).inMilliseconds > 80) {
      _lastPidSend = now;
      _sendPidNow();
    }
  }

  void _sendPidNow() {
    _sendBle(
      'P:${_kp.toStringAsFixed(2)},${_ki.toStringAsFixed(2)},${_kd.toStringAsFixed(2)},'
      '${_kv.toStringAsFixed(5)},${_angleOffset.toStringAsFixed(2)},${_maxSpeed.toStringAsFixed(0)}',
    );
  }

  void _sendInvertNow() {
    _sendBle('I:${_invAngle ? 1 : 0},${_invMotorL ? 1 : 0},${_invMotorR ? 1 : 0}');
  }

  void _saveToEsp32() {
    _haptic(true);
    _sendPidNow();
    _sendInvertNow();
    Future.delayed(const Duration(milliseconds: 140), () => _sendBle('S'));
  }

  void _applyPreset(String name) {
    _haptic();
    setState(() {
      if (name == 'safe') {
        _kp = 140; _ki = 350; _kd = 6.5; _kv = 0.0028; _maxSpeed = 2800;
      } else if (name == 'sport') {
        _kp = 245; _ki = 920; _kd = 11.5; _kv = 0.0018; _maxSpeed = 6200;
      } else {
        _kp = 180; _ki = 650; _kd = 8.5; _kv = 0.0022; _maxSpeed = 4500;
      }
    });
    _sendPidNow();
    _showToast('Đã áp dụng Preset PID!');
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? t.danger : t.accent2,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ===================== GIAO DIỆN CHÍNH =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  _buildCockpitTab(),
                  _buildOledTab(),
                  _buildPidTab(),
                  _buildCustomizeTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: t.card,
          border: Border(top: BorderSide(color: t.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) {
            _haptic();
            setState(() => _tabIndex = i);
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: t.card,
          selectedItemColor: t.accent,
          unselectedItemColor: t.muted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.sports_esports), label: 'Lái xe'),
            BottomNavigationBarItem(icon: Icon(Icons.face_retouching_natural), label: 'OLED'),
            BottomNavigationBarItem(icon: Icon(Icons.tune), label: 'PID'),
            BottomNavigationBarItem(icon: Icon(Icons.palette), label: 'Tùy biến'),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final batColor = _batPct > 50 ? t.success : (_batPct > 20 ? t.warn : t.danger);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Icon(Icons.bolt, color: t.accent, size: 22),
          const SizedBox(width: 4),
          Text(
            'SKUN BOT',
            style: TextStyle(color: t.accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.6),
          ),
          const Spacer(),
          // Pill Pin
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: t.cardAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: t.border),
            ),
            child: Row(
              children: [
                Icon(Icons.battery_std, color: batColor, size: 15),
                const SizedBox(width: 3),
                Text(
                  '${_batV.toStringAsFixed(1)}V',
                  style: TextStyle(color: batColor, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Nút Demo thử
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              _haptic();
              setState(() => _demoMode = !_demoMode);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: _demoMode ? t.warn.withAlpha(45) : t.cardAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _demoMode ? t.warn : t.border),
              ),
              child: Text(
                'DEMO',
                style: TextStyle(
                  color: _demoMode ? t.warn : t.muted,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Nút BLE
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _connecting ? null : (_connected ? _disconnect : _openBleScanner),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _connected ? t.danger : t.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    _connected ? Icons.bluetooth_connected : Icons.bluetooth,
                    size: 16,
                    color: _connected ? Colors.white : const Color(0xFF06101B),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _connecting ? '...' : (_connected ? 'Ngắt' : 'Kết nối'),
                    style: TextStyle(
                      color: _connected ? Colors.white : const Color(0xFF06101B),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== TAB 1: BUỒNG LÁI (HUD + JOYSTICK) =====================
  Widget _buildCockpitTab() {
    final targetDeg = _applyCurve((_joyDrive + _macroDrive).clamp(-1.0, 1.0)) * _maxDrivePitch;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Card HUD Mô phỏng xe nghiêng 2D
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: CustomPaint(
                painter: AttitudeHudPainter(
                  angle: _angle,
                  targetAngle: targetDeg,
                  speed: _speed,
                  wheelPhase: _wheelPhase,
                  fallen: _fallen,
                  motorEn: _motorEnabled,
                  demo: _demoMode && !_connected,
                  theme: t,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Hàng nút Biểu diễn nhanh
          Row(
            children: [
              _miniActionBtn('💃 Dance', () => _runMacro('dance')),
              const SizedBox(width: 6),
              _miniActionBtn('🌀 Xoay 360°', () => _runMacro('spin')),
              const SizedBox(width: 6),
              _miniActionBtn('🙇 Chào', () => _runMacro('nod')),
              const SizedBox(width: 6),
              _miniActionBtn('⏹ Dừng', _stopMacro, isDanger: true),
            ],
          ),
          const SizedBox(height: 12),

          // Joystick 360° Neon
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: t.border),
            ),
            child: Column(
              children: [
                Text(
                  'JOYSTICK 360°  •  TIẾN: ${(_joyDrive * 100).round()}%  |  XOAY: ${(_joyTurn * 100).round()}%',
                  style: TextStyle(color: t.muted, fontWeight: FontWeight.bold, fontSize: 11),
                ),
                const SizedBox(height: 10),
                _buildJoystickPad(210),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Thanh nút Motor & Dừng khẩn cấp
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _toggleMotor,
                    icon: Icon(_motorEnabled ? Icons.power_settings_new : Icons.block),
                    label: Text(
                      _motorEnabled ? 'MOTOR: ĐANG BẬT' : 'MOTOR: ĐÃ TẮT',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _motorEnabled ? t.success : t.danger,
                      foregroundColor: _motorEnabled ? const Color(0xFF041A0E) : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _emergencyStop,
                    icon: const Icon(Icons.stop_circle),
                    label: const Text('STOP', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: t.danger,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniActionBtn(String label, VoidCallback onTap, {bool isDanger = false}) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isDanger ? t.danger.withAlpha(35) : t.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isDanger ? t.danger : t.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isDanger ? t.danger : t.text,
              fontWeight: FontWeight.bold,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJoystickPad(double size) {
    final center = Offset(size / 2, size / 2);
    final maxR = size * 0.37;

    void handlePos(Offset local) {
      double dx = local.dx - center.dx;
      double dy = -(local.dy - center.dy);
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist > maxR && dist > 0) {
        dx = dx / dist * maxR;
        dy = dy / dist * maxR;
      }
      setState(() {
        _joyTurn = dx / maxR;
        _joyDrive = dy / maxR;
      });
    }

    void resetJoy() {
      _haptic();
      setState(() {
        _joyDrive = 0.0;
        _joyTurn = 0.0;
      });
      _sendBle('M:0.0,0.0', silent: true);
    }

    return GestureDetector(
      onPanStart: (d) {
        _haptic();
        handlePos(d.localPosition);
      },
      onPanUpdate: (d) => handlePos(d.localPosition),
      onPanEnd: (_) => resetJoy(),
      onPanCancel: resetJoy,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: JoystickPainter(
            nx: (_joyTurn + _macroTurn).clamp(-1.0, 1.0),
            ny: (_joyDrive + _macroDrive).clamp(-1.0, 1.0),
            theme: t,
          ),
        ),
      ),
    );
  }

  // ===================== TAB 2: OLED STUDIO & BIỂU CẢM =====================
  Widget _buildOledTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Giả lập màn hình OLED 0.96" tỷ lệ chuẩn 2:1
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('MÀN HÌNH OLED 0.96" LIVE',
                        style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                    const Spacer(),
                    Text(
                      _oledStyle == 0 ? 'Vàng-Xanh' : (_oledStyle == 1 ? 'Cyan' : 'Trắng'),
                      style: TextStyle(color: t.muted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AspectRatio(
                  aspectRatio: 2.0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF020408),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: t.border, width: 2),
                    ),
                    child: CustomPaint(
                      painter: OledSimPainter(
                        faceId: _fallen ? 6 : _activeFace,
                        connected: _connected || _demoMode,
                        batV: _batV,
                        batPct: _batPct,
                        lookX: (_joyTurn + _macroTurn).clamp(-1.0, 1.0),
                        style: _oledStyle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Tự động đổi biểu cảm theo trạng thái xe',
                      style: TextStyle(color: t.text, fontSize: 13, fontWeight: FontWeight.w600)),
                  value: _autoEmotion,
                  activeThumbColor: t.accent,
                  onChanged: (v) {
                    _haptic();
                    setState(() => _autoEmotion = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Text('CHỌN BIỂU CẢM TỨC THÌ',
              style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 8),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kFaces.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.6,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (_, i) {
              final f = kFaces[i];
              final selected = _activeFace == f.id;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _selectFace(f.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: selected ? f.color : f.color.withAlpha(55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? Colors.white : f.color,
                      width: selected ? 2.4 : 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(f.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Text(
                        f.label,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ===================== TAB 3: DAO ĐỘNG KÝ + TINH CHỈNH PID =====================
  Widget _buildPidTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Dao động ký 2 kênh
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('DAO ĐỘNG KÝ PID',
                        style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                    const Spacer(),
                    _chipToggle('Góc', _showAngleWave, t.accent, (v) => setState(() => _showAngleWave = v)),
                    const SizedBox(width: 6),
                    _chipToggle('Tốc độ', _showSpeedWave, t.warn, (v) => setState(() => _showSpeedWave = v)),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => setState(() => _scopePaused = !_scopePaused),
                      child: Icon(_scopePaused ? Icons.play_arrow : Icons.pause, color: t.text, size: 20),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => setState(() {
                        for (int i = 0; i < _angleHist.length; i++) {
                          _angleHist[i] = 0;
                          _speedHist[i] = 0;
                        }
                      }),
                      child: Icon(Icons.delete_outline, color: t.muted, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 125,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CustomPaint(
                      painter: ScopePainter(
                        angles: _angleHist,
                        speeds: _speedHist,
                        showAngle: _showAngleWave,
                        showSpeed: _showSpeedWave,
                        paused: _scopePaused,
                        theme: t,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Hàng Preset 1 chạm
          Row(
            children: [
              _miniActionBtn('🟢 An toàn', () => _applyPreset('safe')),
              const SizedBox(width: 6),
              _miniActionBtn('🔵 Chuẩn', () => _applyPreset('default')),
              const SizedBox(width: 6),
              _miniActionBtn('🔥 Thể thao', () => _applyPreset('sport')),
            ],
          ),
          const SizedBox(height: 10),

          // Card Sliders PID + Nút +/- tinh chỉnh chính xác
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.border),
            ),
            child: Column(
              children: [
                _pidSliderRow('Kp (Độ cứng)', _kp, 0, 500, 1.0, 1, t.accent, (v) => _kp = v),
                _pidSliderRow('Ki (Chống trôi)', _ki, 0, 2000, 5.0, 0, t.success, (v) => _ki = v),
                _pidSliderRow('Kd (Giảm rung)', _kd, 0, 35, 0.2, 2, t.warn, (v) => _kd = v),
                _pidSliderRow('Kv (Hãm tốc độ)', _kv, 0, 0.015, 0.0002, 4, t.accent2, (v) => _kv = v),
                _pidSliderRow('Offset góc (°)', _angleOffset, -10, 10, 0.1, 2, t.danger, (v) => _angleOffset = v),
                _pidSliderRow('Max Speed', _maxSpeed, 1000, 8000, 100, 0, const Color(0xFFFB923C),
                    (v) => _maxSpeed = v),
                Divider(color: t.border, height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _chipToggle('Đảo MPU', _invAngle, t.accent, (v) {
                      setState(() => _invAngle = v);
                      _sendInvertNow();
                    }),
                    _chipToggle('Đảo Trái', _invMotorL, t.accent, (v) {
                      setState(() => _invMotorL = v);
                      _sendInvertNow();
                    }),
                    _chipToggle('Đảo Phải', _invMotorR, t.accent, (v) {
                      setState(() => _invMotorR = v);
                      _sendInvertNow();
                    }),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _haptic(true);
                      _sendBle('Z');
                      _showToast('Đã đặt góc hiện tại làm 0°!');
                    },
                    icon: Icon(Icons.center_focus_strong, color: t.accent, size: 18),
                    label: Text('ĐẶT GÓC 0 HIỆN TẠI',
                        style: TextStyle(color: t.accent, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: t.accent),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Nút Đọc / Lưu Flash / Reset
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () => _sendBle('G'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: t.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Đọc Xe', style: TextStyle(color: t.text, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _saveToEsp32,
                    icon: const Icon(Icons.save, size: 18),
                    label: const Text('LƯU FLASH ESP32', style: TextStyle(fontWeight: FontWeight.w900)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: t.success,
                      foregroundColor: const Color(0xFF041A0E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () => _sendBle('R'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: t.danger),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Reset', style: TextStyle(color: t.danger, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pidSliderRow(
    String label,
    double val,
    double min,
    double max,
    double step,
    int decimals,
    Color col,
    void Function(double) setter,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        children: [
          Row(
            children: [
              Text(label, style: TextStyle(color: t.text, fontWeight: FontWeight.w700, fontSize: 12.5)),
              const Spacer(),
              _stepBtn('−', () {
                _haptic();
                setState(() => setter((val - step).clamp(min, max)));
                _sendPidNow();
              }),
              Container(
                width: 68,
                alignment: Alignment.center,
                child: Text(
                  val.toStringAsFixed(decimals),
                  style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
              _stepBtn('+', () {
                _haptic();
                setState(() => setter((val + step).clamp(min, max)));
                _sendPidNow();
              }),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: col,
              inactiveTrackColor: t.cardAlt,
              thumbColor: Colors.white,
              overlayColor: col.withAlpha(40),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: val.clamp(min, max),
              min: min,
              max: max,
              onChanged: (v) {
                setState(() => setter(v));
                _sendPidThrottled();
              },
              onChangeEnd: (_) => _sendPidNow(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepBtn(String txt, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.cardAlt,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: t.border),
        ),
        child: Text(txt, style: TextStyle(color: t.text, fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  Widget _chipToggle(String label, bool active, Color col, void Function(bool) onChanged) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        _haptic();
        onChanged(!active);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? col.withAlpha(45) : t.cardAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? col : t.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? col : t.muted,
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }

  // ===================== TAB 4: TÙY BIẾN THEME + CẢM GIÁC LÁI + CONSOLE =====================
  Widget _buildCustomizeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 5 Theme màu sắc
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🎨 CHỦ ĐỀ MÀU SẮC APP',
                    style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(kThemes.length, (i) {
                    final th = kThemes[i];
                    final sel = i == _themeIndex;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        _haptic();
                        setState(() => _themeIndex = i);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: th.cardAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: th.accent, width: sel ? 2.4 : 1),
                        ),
                        child: Text(
                          th.name,
                          style: TextStyle(color: th.accent, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text('📺 MÀU GIẢ LẬP MÀN HÌNH OLED',
                    style: TextStyle(color: t.muted, fontWeight: FontWeight.bold, fontSize: 11.5)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _chipToggle('Vàng-Xanh', _oledStyle == 0, t.warn, (_) => setState(() => _oledStyle = 0)),
                    const SizedBox(width: 8),
                    _chipToggle('Xanh Cyan', _oledStyle == 1, t.accent, (_) => setState(() => _oledStyle = 1)),
                    const SizedBox(width: 8),
                    _chipToggle('Trắng', _oledStyle == 2, Colors.white, (_) => setState(() => _oledStyle = 2)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Tùy chỉnh cảm giác lái
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🏎️ TÙY CHỈNH CẢM GIÁC LÁI',
                    style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 8),
                _simpleSlider('Góc nghiêng tối đa (°)', _maxDrivePitch, 1.0, 10.0, 1,
                    (v) => setState(() => _maxDrivePitch = v)),
                _simpleSlider('Tốc độ xoay tối đa (st/s)', _maxTurnSpeed, 150, 1800, 0,
                    (v) => setState(() => _maxTurnSpeed = v)),
                _simpleSlider('Vùng chết Joystick', _deadzone, 0.0, 0.25, 2,
                    (v) => setState(() => _deadzone = v)),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Đường cong ga mượt (Expo)', style: TextStyle(color: t.text, fontSize: 13)),
                  value: _expoCurve,
                  activeThumbColor: t.accent,
                  onChanged: (v) => setState(() => _expoCurve = v),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('Rung phản hồi khi chạm nút', style: TextStyle(color: t.text, fontSize: 13)),
                  value: _hapticEnabled,
                  activeThumbColor: t.accent,
                  onChanged: (v) => setState(() => _hapticEnabled = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Console BLE gửi lệnh tay
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('💻 CONSOLE BLE',
                        style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12)),
                    const Spacer(),
                    _chipToggle('Log T:', _logTelemetry, t.accent, (v) => setState(() => _logTelemetry = v)),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => setState(() => _logs.clear()),
                      child: Icon(Icons.delete_outline, color: t.muted, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 130,
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: t.cardAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: t.border),
                  ),
                  child: SingleChildScrollView(
                    reverse: true,
                    child: Text(
                      _logs.join('\n'),
                      style: TextStyle(color: t.muted, fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _cmdCtrl,
                        style: TextStyle(color: t.text, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Lệnh tay (VD: G, Z, F:4, E:0)...',
                          hintStyle: TextStyle(color: t.muted, fontSize: 12),
                          isDense: true,
                          filled: true,
                          fillColor: t.cardAlt,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: t.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        final cmd = _cmdCtrl.text.trim();
                        if (cmd.isNotEmpty) {
                          _sendBle(cmd);
                          _cmdCtrl.clear();
                        }
                      },
                      icon: Icon(Icons.send, color: t.accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _simpleSlider(String title, double val, double min, double max, int dec, void Function(double) onCh) {
    return Column(
      children: [
        Row(
          children: [
            Text(title, style: TextStyle(color: t.text, fontSize: 12.5)),
            const Spacer(),
            Text(val.toStringAsFixed(dec),
                style: TextStyle(color: t.accent, fontWeight: FontWeight.bold, fontSize: 12.5)),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            activeTrackColor: t.accent,
            inactiveTrackColor: t.cardAlt,
            thumbColor: Colors.white,
          ),
          child: Slider(value: val.clamp(min, max), min: min, max: max, onChanged: onCh),
        ),
      ],
    );
  }
}

// ===================== PAINTER 1: MÔ PHỎNG XE CÂN BẰNG 2D =====================
class AttitudeHudPainter extends CustomPainter {
  final double angle;
  final double targetAngle;
  final double speed;
  final double wheelPhase;
  final bool fallen;
  final bool motorEn;
  final bool demo;
  final AppThemePalette theme;

  AttitudeHudPainter({
    required this.angle,
    required this.targetAngle,
    required this.speed,
    required this.wheelPhase,
    required this.fallen,
    required this.motorEn,
    required this.demo,
    required this.theme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.cardAlt);

    final cx = w * 0.5;
    final cy = h * 0.67;
    final r = math.min(w * 0.36, h * 0.52);

    // Cung chia góc -45..+45°
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi * 0.75,
      math.pi * 0.5,
      false,
      Paint()
        ..color = Colors.white.withAlpha(30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    for (int deg = -45; deg <= 45; deg += 15) {
      final rad = (deg - 90) * math.pi / 180;
      final c = deg.abs() >= 35
          ? theme.danger
          : (deg == 0 ? theme.success : Colors.white.withAlpha(110));
      canvas.drawLine(
        Offset(cx + (r - 6) * math.cos(rad), cy + (r - 6) * math.sin(rad)),
        Offset(cx + (r + 3) * math.cos(rad), cy + (r + 3) * math.sin(rad)),
        Paint()
          ..color = c
          ..strokeWidth = deg == 0 ? 2.2 : 1.2,
      );
    }

    // Mặt đất
    canvas.drawLine(
      Offset(20, cy + 21),
      Offset(w - 20, cy + 21),
      Paint()
        ..color = theme.accent.withAlpha(90)
        ..strokeWidth = 2,
    );

    // Đường hướng nghiêng mục tiêu
    if (targetAngle.abs() > 0.2) {
      final tRad = (targetAngle - 90) * math.pi / 180;
      canvas.drawLine(
        Offset(cx, cy),
        Offset(cx + (r - 8) * math.cos(tRad), cy + (r - 8) * math.sin(tRad)),
        Paint()
          ..color = theme.warn
          ..strokeWidth = 2,
      );
    }

    final bodyCol = fallen ? theme.danger : (motorEn ? theme.accent : theme.muted);

    // Thân xe nghiêng theo MPU6050
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(angle.clamp(-65.0, 65.0) * math.pi / 180);

    // Hào quang
    canvas.drawCircle(
      const Offset(0, -30),
      46,
      Paint()
        ..shader = RadialGradient(
          colors: [bodyCol.withAlpha(65), bodyCol.withAlpha(0)],
        ).createShader(Rect.fromCircle(center: const Offset(0, -30), radius: 46)),
    );

    // Thân 2 tầng
    final bodyRect = RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -62, 36, 56), const Radius.circular(8));
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = bodyCol
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    // Tầng pin giữa
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -34, 26, 12), const Radius.circular(3)),
      Paint()..color = const Color(0xFF0F172A),
    );
    // OLED mặt trước
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(13, -55, 6, 16), const Radius.circular(2)),
      Paint()..color = bodyCol,
    );
    // Tai nghe đỉnh đầu
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -68, 12, 6), const Radius.circular(3)),
      Paint()..color = bodyCol,
    );
    canvas.restore();

    // Bánh xe + nan hoa xoay theo speed
    canvas.save();
    canvas.translate(cx, cy);
    canvas.drawCircle(Offset.zero, 19, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(
      Offset.zero,
      19,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.rotate(wheelPhase * math.pi / 180);
    for (int i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      canvas.drawLine(
        Offset(-12 * math.cos(a), -12 * math.sin(a)),
        Offset(12 * math.cos(a), 12 * math.sin(a)),
        Paint()
          ..color = bodyCol
          ..strokeWidth = 2,
      );
    }
    canvas.drawCircle(Offset.zero, 4.5, Paint()..color = bodyCol);
    canvas.restore();

    // Chữ HUD góc & tốc độ
    _drawText(canvas, '${angle >= 0 ? '+' : ''}${angle.toStringAsFixed(1)}°',
        const Offset(14, 12), bodyCol, 22, FontWeight.w900);
    _drawText(canvas, 'SPEED: ${speed.toStringAsFixed(0)} st/s',
        const Offset(14, 40), theme.muted, 11, FontWeight.bold);

    final badge = demo
        ? '● DEMO MODE'
        : (fallen ? '● XE ĐÃ NGÃ' : (motorEn ? '● CÂN BẰNG' : '● MOTOR TẮT'));
    final badgeCol = demo ? theme.warn : (fallen ? theme.danger : (motorEn ? theme.success : theme.muted));
    _drawText(canvas, badge, Offset(w - 110, 14), badgeCol, 11.5, FontWeight.w800);
  }

  void _drawText(Canvas c, String text, Offset pos, Color col, double sz, FontWeight fw) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: col, fontSize: sz, fontWeight: fw)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, pos);
  }

  @override
  bool shouldRepaint(covariant AttitudeHudPainter old) => true;
}

// ===================== PAINTER 2: JOYSTICK 360° PHÁT SÁNG =====================
class JoystickPainter extends CustomPainter {
  final double nx;
  final double ny;
  final AppThemePalette theme;

  JoystickPainter({required this.nx, required this.ny, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.46;
    final maxR = size.width * 0.37;

    // Nền tròn gradient
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..shader = RadialGradient(colors: [const Color(0xFF16223A), theme.cardAlt])
            .createShader(Rect.fromCircle(center: c, radius: outerR)),
    );
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..color = theme.accent.withAlpha(110)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Vòng chia & chữ thập
    final gridPaint = Paint()
      ..color = Colors.white.withAlpha(24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(c, outerR * 0.62, gridPaint);
    canvas.drawCircle(c, outerR * 0.28, gridPaint);
    canvas.drawLine(Offset(c.dx - outerR + 10, c.dy), Offset(c.dx + outerR - 10, c.dy), gridPaint);
    canvas.drawLine(Offset(c.dx, c.dy - outerR + 10), Offset(c.dx, c.dy + outerR - 10), gridPaint);

    final knob = Offset(c.dx + nx * maxR, c.dy - ny * maxR);

    // Tia vector phát sáng
    if (math.sqrt(nx * nx + ny * ny) > 0.04) {
      canvas.drawLine(
        c,
        knob,
        Paint()
          ..color = theme.accent
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Hào quang & núm kéo 3D
    const knobR = 26.0;
    canvas.drawCircle(
      knob,
      knobR * 1.7,
      Paint()
        ..shader = RadialGradient(colors: [theme.accent.withAlpha(130), theme.accent.withAlpha(0)])
            .createShader(Rect.fromCircle(center: knob, radius: knobR * 1.7)),
    );
    canvas.drawCircle(
      knob,
      knobR,
      Paint()
        ..shader = LinearGradient(colors: [theme.accent, theme.accent2])
            .createShader(Rect.fromCircle(center: knob, radius: knobR)),
    );
    canvas.drawCircle(
      knob,
      knobR,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(knob + const Offset(-7, -7), 6, Paint()..color = Colors.white.withAlpha(95));
  }

  @override
  bool shouldRepaint(covariant JoystickPainter old) => true;
}

// ===================== PAINTER 3: GIẢ LẬP OLED 0.96" (128x64) =====================
class OledSimPainter extends CustomPainter {
  final int faceId;
  final bool connected;
  final double batV;
  final int batPct;
  final double lookX;
  final int style;

  OledSimPainter({
    required this.faceId,
    required this.connected,
    required this.batV,
    required this.batPct,
    required this.lookX,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final topCol = style == 0
        ? const Color(0xFFFFD54F)
        : (style == 1 ? const Color(0xFF29E3FF) : const Color(0xFFF8FAFC));
    final botCol = style == 2 ? const Color(0xFFF8FAFC) : const Color(0xFF29E3FF);

    canvas.save();
    canvas.scale(size.width / 128.0, size.height / 64.0);

    // Thanh trạng thái (y=0..15)
    final topPaint = Paint()..color = topCol;
    if (connected) {
      canvas.drawCircle(const Offset(6, 7), 3, topPaint);
      _txt(canvas, 'BT:OK', const Offset(12, 3), topCol, 7);
    } else {
      canvas.drawCircle(
        const Offset(6, 7),
        3,
        Paint()
          ..color = topCol
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      _txt(canvas, 'WAIT..', const Offset(12, 3), topCol, 7);
    }

    _txt(canvas, '${batV.toStringAsFixed(1)}V', const Offset(66, 3), topCol, 7);
    canvas.drawRect(
      const Rect.fromLTWH(102, 2, 21, 9),
      Paint()
        ..color = topCol
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawRect(const Rect.fromLTWH(123, 4, 2, 5), topPaint);
    final fillW = (batPct.clamp(0, 100) * 17.0 / 100.0);
    if (fillW > 0) canvas.drawRect(Rect.fromLTWH(104, 4, fillW, 5), topPaint);
    canvas.drawLine(const Offset(0, 15), const Offset(128, 15), Paint()..color = topCol..strokeWidth = 1);

    // Khu vực biểu cảm (y=16..63)
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final blink = (nowMs % 3800) > 3640;
    final shift = (lookX * 6.0).clamp(-6.0, 6.0);
    final lx = 40.0 + shift;
    final rx = 88.0 + shift;
    const cy = 39.0;
    final p = Paint()..color = botCol;
    final blk = Paint()..color = const Color(0xFF020408);

    switch (faceId) {
      case 0:
        if (blink) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(lx - 14, cy - 2, 28, 4), const Radius.circular(2)), p);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rx - 14, cy - 2, 28, 4), const Radius.circular(2)), p);
        } else {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(lx - 14, cy - 13, 28, 26), const Radius.circular(7)), p);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rx - 14, cy - 13, 28, 26), const Radius.circular(7)), p);
          canvas.drawCircle(Offset(lx + 4, cy - 4), 3, blk);
          canvas.drawCircle(Offset(rx + 4, cy - 4), 3, blk);
        }
        break;
      case 1:
        canvas.drawCircle(Offset(lx, cy + 4), 15, p);
        canvas.drawCircle(Offset(rx, cy + 4), 15, p);
        canvas.drawCircle(Offset(lx, cy + 10), 14, blk);
        canvas.drawCircle(Offset(rx, cy + 10), 14, blk);
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(64, cy + 12), width: 12, height: 10),
          0.2,
          math.pi - 0.4,
          false,
          Paint()
            ..color = botCol
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        break;
      case 2:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(lx - 14, cy - 10, 28, 22), const Radius.circular(5)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rx - 14, cy - 10, 28, 22), const Radius.circular(5)), p);
        canvas.drawPath(
          Path()..moveTo(lx - 16, cy - 14)..lineTo(lx + 16, cy - 14)..lineTo(lx + 16, cy + 2)..close(),
          blk,
        );
        canvas.drawPath(
          Path()..moveTo(rx - 16, cy - 14)..lineTo(rx + 16, cy - 14)..lineTo(rx - 16, cy + 2)..close(),
          blk,
        );
        break;
      case 3:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(lx - 14, cy - 2, 28, 12), const Radius.circular(4)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rx - 14, cy - 2, 28, 12), const Radius.circular(4)), p);
        _txt(canvas, 'Z', Offset(106, 20 + ((nowMs ~/ 350) % 4).toDouble()), botCol, 9);
        _txt(canvas, 'z', Offset(115, 17 + ((nowMs ~/ 350) % 3).toDouble()), botCol, 8);
        break;
      case 4:
        final pulse = 11.5 + ((nowMs ~/ 280) % 2) * 1.5;
        _heart(canvas, lx, cy, pulse, p);
        _heart(canvas, rx, cy, pulse, p);
        break;
      case 5:
        canvas.drawCircle(Offset(lx, cy), 14, p);
        canvas.drawCircle(Offset(rx, cy), 14, p);
        canvas.drawCircle(Offset(lx, cy), 5, blk);
        canvas.drawCircle(Offset(rx, cy), 5, blk);
        canvas.drawCircle(
          const Offset(64, cy + 15),
          4,
          Paint()
            ..color = botCol
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        break;
      case 6:
        final xp = Paint()
          ..color = botCol
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(lx - 10, cy - 10), Offset(lx + 10, cy + 10), xp);
        canvas.drawLine(Offset(lx + 10, cy - 10), Offset(lx - 10, cy + 10), xp);
        canvas.drawLine(Offset(rx - 10, cy - 10), Offset(rx + 10, cy + 10), xp);
        canvas.drawLine(Offset(rx + 10, cy - 10), Offset(rx - 10, cy + 10), xp);
        break;
      case 7:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, cy - 11, 38, 20), const Radius.circular(4)), p);
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(68, cy - 11, 38, 20), const Radius.circular(4)), p);
        canvas.drawRect(const Rect.fromLTWH(58, cy - 7, 12, 5), p);
        final lp = Paint()..color = const Color(0xFF020408)..strokeWidth = 2;
        canvas.drawLine(const Offset(27, cy - 6), const Offset(37, cy + 4), lp);
        canvas.drawLine(const Offset(32, cy - 6), const Offset(42, cy + 4), lp);
        canvas.drawLine(const Offset(73, cy - 6), const Offset(83, cy + 4), lp);
        canvas.drawLine(const Offset(78, cy - 6), const Offset(88, cy + 4), lp);
        break;
    }

    canvas.restore();
  }

  void _heart(Canvas c, double x, double y, double r, Paint p) {
    c.drawCircle(Offset(x - r / 2, y - r / 3), r / 2, p);
    c.drawCircle(Offset(x + r / 2, y - r / 3), r / 2, p);
    c.drawPath(
      Path()..moveTo(x - r, y - r / 6)..lineTo(x + r, y - r / 6)..lineTo(x, y + r)..close(),
      p,
    );
  }

  void _txt(Canvas c, String s, Offset pos, Color col, double sz) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(color: col, fontSize: sz, fontFamily: 'monospace', fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, pos);
  }

  @override
  bool shouldRepaint(covariant OledSimPainter old) => true;
}

// ===================== PAINTER 4: DAO ĐỘNG KÝ 2 KÊNH =====================
class ScopePainter extends CustomPainter {
  final List<double> angles;
  final List<double> speeds;
  final bool showAngle;
  final bool showSpeed;
  final bool paused;
  final AppThemePalette theme;

  ScopePainter({
    required this.angles,
    required this.speeds,
    required this.showAngle,
    required this.showSpeed,
    required this.paused,
    required this.theme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h / 2;
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.cardAlt);

    final grid = Paint()..color = Colors.white.withAlpha(20)..strokeWidth = 1;
    canvas.drawLine(Offset(0, mid - h * 0.25), Offset(w, mid - h * 0.25), grid);
    canvas.drawLine(Offset(0, mid + h * 0.25), Offset(w, mid + h * 0.25), grid);
    canvas.drawLine(Offset(0, mid), Offset(w, mid), Paint()..color = theme.success.withAlpha(90)..strokeWidth = 1);

    final dx = w / math.max(1, angles.length - 1);

    if (showSpeed) {
      final path = Path();
      for (int i = 0; i < speeds.length; i++) {
        final x = i * dx;
        final y = mid - (speeds[i].clamp(-4500.0, 4500.0) / 4500.0) * (h * 0.42);
        if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.warn.withAlpha(190)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    if (showAngle) {
      final path = Path();
      for (int i = 0; i < angles.length; i++) {
        final x = i * dx;
        final y = mid - (angles[i].clamp(-30.0, 30.0) / 30.0) * (h * 0.42);
        if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ScopePainter old) => true;
}
