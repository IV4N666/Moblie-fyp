import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/app_settings_service.dart';
import '../../services/wifi_radio_service.dart';
import '../theme/app_theme.dart';

class GuestWifiQrScreen extends StatefulWidget {
  final String? initialSsid;

  const GuestWifiQrScreen({super.key, this.initialSsid});

  @override
  State<GuestWifiQrScreen> createState() => _GuestWifiQrScreenState();
}

class _GuestWifiQrScreenState extends State<GuestWifiQrScreen> {
  final AppSettingsService _settingsService = AppSettingsService();
  late final TextEditingController _ssidController;
  late final TextEditingController _passwordController;
  String _security = 'WPA';
  bool _hidden = false;
  bool _obscurePassword = false;

  @override
  void initState() {
    super.initState();
    _settingsService.addListener(_onSettingsChanged);
    final raw = (widget.initialSsid ?? '').trim();
    final lower = raw.toLowerCase();
    final hasRealSsid = raw.isNotEmpty &&
        lower != 'home wi-fi' &&
        lower != 'no wi-fi' &&
        lower != '<unknown ssid>';
    final defaultSsid = hasRealSsid
        ? (lower.contains('guest') ? raw : '$raw-Guest')
        : 'Home-Guest-WiFi';
    _ssidController = TextEditingController(text: defaultSsid);
    _passwordController = TextEditingController(
      text: GuestWifiQrPayload.generateStrongPassword(),
    );
  }

  @override
  void dispose() {
    _settingsService.removeListener(_onSettingsChanged);
    _ssidController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _regeneratePassword() {
    setState(() {
      _passwordController.text = GuestWifiQrPayload.generateStrongPassword();
      if (_security == 'nopass') _security = 'WPA';
    });
  }

  void _copyPassword(bool isZh) {
    final pass = _passwordController.text;
    if (pass.isEmpty) return;
    Clipboard.setData(ClipboardData(text: pass));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isZh ? '已复制访客 Wi-Fi 密码到剪贴板' : 'Guest Wi-Fi password copied',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.safeGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isZh = _settingsService.isChinese;
    final ssid = _ssidController.text.trim();
    final password = _security == 'nopass' ? '' : _passwordController.text;
    final qrData = ssid.isNotEmpty
        ? GuestWifiQrPayload.build(
            ssid: ssid,
            password: password,
            security: _security,
            hidden: _hidden,
          )
        : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isZh ? '访客 Wi-Fi 一键二维码' : 'Guest Wi-Fi QR Card',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Live Scannable QR Card
          Card(
            elevation: 0.9,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: AppColors.borderWarm),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.qr_code_2_rounded,
                          color: AppColors.primaryWarm, size: 20),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isZh
                              ? '客人打开相机扫一扫即可免输密码连网'
                              : 'Scan with iPhone or Android camera to join',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.softBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.outlineWarm, width: 1.5),
                    ),
                    child: qrData.isNotEmpty
                        ? QrImageView(
                            data: qrData,
                            version: QrVersions.auto,
                            size: 196,
                            backgroundColor: Colors.white,
                            gapless: true,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppColors.deepMocha,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: AppColors.deepMocha,
                            ),
                          )
                        : SizedBox(
                            width: 196,
                            height: 196,
                            child: Center(
                              child: Text(
                                isZh
                                    ? '请在下方输入 Wi-Fi 名称'
                                    : 'Enter a Wi-Fi name below',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.softBrown, fontSize: 12.5),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ssid.isNotEmpty ? ssid : '-',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: _security == 'nopass'
                          ? AppColors.warnAmberBg
                          : AppColors.safeGreenBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _security == 'nopass'
                          ? (isZh ? '开放无密码（仅临时推荐）' : 'Open Network (No Password)')
                          : (isZh ? 'WPA2 / WPA3 安全加密' : 'WPA2 / WPA3 Protected'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _security == 'nopass'
                            ? AppColors.warnAmber
                            : AppColors.safeGreen,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (_security != 'nopass')
                        OutlinedButton.icon(
                          onPressed: () => _copyPassword(isZh),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: Text(
                            isZh ? '复制密码' : 'Copy Password',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: _regeneratePassword,
                        icon: const Icon(Icons.autorenew_rounded, size: 16),
                        label: Text(
                          isZh ? '生成强密码' : 'New Strong Password',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Network Configuration Inputs
          Card(
            elevation: 0.6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.borderWarm),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isZh ? '自定义访客 Wi-Fi 信息' : 'Customize Guest Wi-Fi',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ssidController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: isZh ? '访客 Wi-Fi 名称 (SSID)' : 'Wi-Fi Name (SSID)',
                      prefixIcon: const Icon(Icons.wifi_rounded,
                          color: AppColors.primaryWarm, size: 20),
                      filled: true,
                      fillColor: AppColors.warmCream,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text(
                          isZh ? 'WPA2 / WPA3 (推荐)' : 'WPA2 / WPA3',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _security == 'WPA'
                                ? Colors.white
                                : AppColors.deepMocha,
                          ),
                        ),
                        selected: _security == 'WPA',
                        selectedColor: AppColors.primaryWarm,
                        backgroundColor: AppColors.warmCream,
                        side: BorderSide.none,
                        onSelected: (_) => setState(() => _security = 'WPA'),
                      ),
                      ChoiceChip(
                        label: Text(
                          isZh ? '无密码' : 'Open',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _security == 'nopass'
                                ? Colors.white
                                : AppColors.deepMocha,
                          ),
                        ),
                        selected: _security == 'nopass',
                        selectedColor: AppColors.warnAmber,
                        backgroundColor: AppColors.warmCream,
                        side: BorderSide.none,
                        onSelected: (_) =>
                            setState(() => _security = 'nopass'),
                      ),
                    ],
                  ),
                  if (_security != 'nopass') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: isZh ? 'Wi-Fi 密码' : 'Wi-Fi Password',
                        prefixIcon: const Icon(Icons.key_rounded,
                            color: AppColors.primaryWarm, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppColors.softBrown,
                            size: 20,
                          ),
                          onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword),
                        ),
                        filled: true,
                        fillColor: AppColors.warmCream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isZh ? '隐藏网络 (不广播 SSID)' : 'Hidden Wi-Fi Network',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepMocha,
                      ),
                    ),
                    value: _hidden,
                    activeColor: AppColors.primaryWarm,
                    onChanged: (v) => setState(() => _hidden = v),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.lock_outline_rounded,
                          size: 14, color: AppColors.safeGreen),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isZh
                              ? '100% 手机本地离线生成，密码绝不上传云端也不落盘保存。'
                              : 'Generated 100% locally on your phone — never uploaded or stored.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.safeGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Family Guest Wi-Fi Isolation Guide
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderWarm),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shield_outlined,
                        color: AppColors.primaryWarm, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isZh
                            ? '为什么强烈推荐开启独立「访客 Wi-Fi」？'
                            : 'Why Use a Separate Guest Wi-Fi?',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.deepMocha,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isZh
                      ? '1. 隔离访客设备：亲友来访扫码即连，避免主网密码外泄或客人手机里的风险应用扫描你家主网。\n2. 隔离监控与智能家电：把旧款摄像头、智能插座放到访客网，即使 IoT 被攻破也摸不到家人的手机与网银。\n3. 随时改密不折腾：在路由器后台（TP-Link / Unifi / ASUS）开启「访客网络 + 禁止访问内网」即可。'
                      : '1. Protect Main Password: Visitors scan the QR to get online without ever receiving your family\'s main Wi-Fi password.\n2. Isolate Cameras & IoT: Placing older IP cameras and smart plugs on Guest Wi-Fi keeps them separated from family phones and laptops.\n3. Easy Router Setup: Turn on "Guest Network" with "Isolate from Local Network" in your router app (TP-Link / Unifi / ASUS).',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.deepMocha,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
