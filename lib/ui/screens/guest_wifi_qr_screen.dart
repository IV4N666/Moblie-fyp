import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/app_settings_service.dart';
import '../../services/network_info_service.dart';
import '../../services/wifi_radio_service.dart';
import '../theme/app_theme.dart';

class GuestWifiQrScreen extends StatefulWidget {
  final String? initialSsid;
  final String? gatewayIp;
  final Future<String?> Function()? onDetectWifiName;

  const GuestWifiQrScreen({
    super.key,
    this.initialSsid,
    this.gatewayIp,
    this.onDetectWifiName,
  });

  @override
  State<GuestWifiQrScreen> createState() => _GuestWifiQrScreenState();
}

class _GuestWifiQrScreenState extends State<GuestWifiQrScreen> {
  final AppSettingsService _settingsService = AppSettingsService();
  late final TextEditingController _ssidController;
  late final TextEditingController _passwordController;
  String? _detectedSsid;
  String _security = 'WPA';
  bool _hidden = false;
  bool _obscurePassword = false;
  bool _usingSuggestedPassword = false;
  bool _detectingWifi = false;

  @override
  void initState() {
    super.initState();
    _settingsService.addListener(_onSettingsChanged);
    final raw = (widget.initialSsid ?? '').trim();
    final hasRealSsid = !NetworkInfoService.isPlaceholderSsid(raw);
    _detectedSsid = hasRealSsid ? raw : null;
    final defaultSsid = hasRealSsid
        ? (raw.toLowerCase().contains('guest') ? raw : '$raw-Guest')
        : '';
    _ssidController = TextEditingController(text: defaultSsid);
    // Start empty so users never scan an unconfigured random password by mistake
    _passwordController = TextEditingController();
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

  Future<void> _detectCurrentWifi() async {
    if (_detectingWifi || widget.onDetectWifiName == null) return;
    setState(() => _detectingWifi = true);
    try {
      final ssid = await widget.onDetectWifiName!();
      if (!mounted) return;
      if (ssid != null && !NetworkInfoService.isPlaceholderSsid(ssid)) {
        setState(() {
          _detectedSsid = ssid;
          if (_ssidController.text.trim().isEmpty) {
            _ssidController.text = ssid;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _detectingWifi = false);
    }
  }

  void _regeneratePassword() {
    setState(() {
      _passwordController.text = GuestWifiQrPayload.generateStrongPassword();
      _usingSuggestedPassword = true;
      if (_security == 'nopass') _security = 'WPA';
    });
  }

  void _copyText(String value, String message) {
    if (value.isEmpty) return;
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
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
    final canGenerateQr =
        ssid.isNotEmpty && (_security == 'nopass' || password.isNotEmpty);
    final qrData = canGenerateQr
        ? GuestWifiQrPayload.build(
            ssid: ssid,
            password: password,
            security: _security,
            hidden: _hidden,
          )
        : '';
    final gw = (widget.gatewayIp ?? '').trim();
    final hasGateway = NetworkInfoService.isPrivateLanIpv4(gw);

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
                              ? '客人打开手机相机扫一扫即可免输密码连网'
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.outlineWarm, width: 1.5),
                    ),
                    child: canGenerateQr
                        ? QrImageView(
                            data: qrData,
                            version: QrVersions.auto,
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            size: 196,
                            backgroundColor: Colors.white,
                            gapless: true,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Colors.black,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Colors.black,
                            ),
                          )
                        : ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 196,
                              maxWidth: 196,
                              minHeight: 196,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 46,
                                  color: AppColors.outlineWarm,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  ssid.isEmpty
                                      ? (isZh
                                          ? '请在下方输入路由器真实的\nWi-Fi 名称与密码'
                                          : 'Enter your router\'s real\nWi-Fi name & password below')
                                      : (isZh
                                          ? '请输入该 Wi-Fi 的真实密码\n即可生成可用二维码'
                                          : 'Enter this Wi-Fi\'s real password\nto generate a scannable QR'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.softBrown,
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ssid.isNotEmpty
                        ? ssid
                        : (isZh ? '未填写 Wi-Fi 名称' : 'Wi-Fi Name Not Set'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (canGenerateQr && _usingSuggestedPassword)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.warnAmberBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF6E0B5)),
                      ),
                      child: Text(
                        isZh
                            ? '⚠️ 这是新生成的建议密码：请先点「复制密码」并贴到路由器后台的「访客 Wi-Fi」里保存，保存后别人扫码就能连上！'
                            : '⚠️ Suggested password: copy & save this in your router\'s Guest Wi-Fi settings first so visitors can connect when scanning.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepMocha,
                          height: 1.35,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: !canGenerateQr
                            ? AppColors.warmCream
                            : (_security == 'nopass'
                                ? AppColors.warnAmberBg
                                : AppColors.safeGreenBg),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        !canGenerateQr
                            ? (isZh
                                ? '等待填入真实路由器 Wi-Fi 信息'
                                : 'Waiting for real router Wi-Fi details')
                            : (_security == 'nopass'
                                ? (isZh
                                    ? '开放无密码（仅临时推荐）'
                                    : 'Open Network (No Password)')
                                : (isZh
                                    ? '✅ 已就绪（WPA2/WPA3 标准扫码协议）'
                                    : '✅ Ready to Scan (Standard WPA2/WPA3)')),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: !canGenerateQr
                              ? AppColors.softBrown
                              : (_security == 'nopass'
                                  ? AppColors.warnAmber
                                  : AppColors.safeGreen),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (_security != 'nopass' && password.isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: () => _copyText(
                            password,
                            isZh
                                ? '已复制 Wi-Fi 密码到剪贴板'
                                : 'Wi-Fi password copied',
                          ),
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
                          isZh ? '生成建议强密码' : 'New Strong Password',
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
                    isZh
                        ? '填写路由器真实的 Wi-Fi 名称与密码'
                        : 'Enter Your Router\'s Real Wi-Fi Info',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepMocha,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _ssidController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: isZh ? 'Wi-Fi 名称 (SSID)' : 'Wi-Fi Name (SSID)',
                      hintText: isZh
                          ? '输入你家主 Wi-Fi 或访客 Wi-Fi 的真实名称'
                          : 'Exact Wi-Fi name configured on your router',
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
                  if (_detectedSsid != null ||
                      widget.onDetectWifiName != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (_detectedSsid != null) ...[
                          ActionChip(
                            avatar: const Icon(Icons.wifi_rounded,
                                size: 15, color: AppColors.primaryWarm),
                            label: Text(
                              isZh ? '使用当前主网' : 'Use Current Wi-Fi',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepMocha,
                              ),
                            ),
                            backgroundColor: AppColors.warmCream,
                            side: const BorderSide(color: AppColors.outlineWarm),
                            onPressed: () => setState(
                                () => _ssidController.text = _detectedSsid!),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.people_outline_rounded,
                                size: 15, color: AppColors.primaryWarm),
                            label: Text(
                              isZh ? '加 -Guest 后缀' : 'Add -Guest Suffix',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepMocha,
                              ),
                            ),
                            backgroundColor: AppColors.warmCream,
                            side: const BorderSide(color: AppColors.outlineWarm),
                            onPressed: () => setState(() =>
                                _ssidController.text = '$_detectedSsid-Guest'),
                          ),
                        ] else if (widget.onDetectWifiName != null)
                          ActionChip(
                            avatar: _detectingWifi
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryWarm,
                                    ),
                                  )
                                : const Icon(Icons.my_location_rounded,
                                    size: 15, color: AppColors.primaryWarm),
                            label: Text(
                              isZh
                                  ? '自动读取当前 Wi-Fi 名称'
                                  : 'Detect Current Wi-Fi Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepMocha,
                              ),
                            ),
                            backgroundColor: AppColors.warmCream,
                            side: const BorderSide(color: AppColors.outlineWarm),
                            onPressed: _detectingWifi ? null : _detectCurrentWifi,
                          ),
                      ],
                    ),
                  ],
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
                      onChanged: (_) => setState(() {
                        _usingSuggestedPassword = false;
                      }),
                      decoration: InputDecoration(
                        labelText: isZh ? 'Wi-Fi 密码' : 'Wi-Fi Password',
                        hintText: isZh
                            ? '输入路由器里设置的真实密码'
                            : 'Enter your router\'s actual Wi-Fi password',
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

          // 3. Clear Usage & Router Guest Network Setup Guide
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
                            ? '二维码怎么用？（2 种真实用法）'
                            : 'How This QR Card Works (2 Ways)',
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
                      ? '• 原理：采用 iPhone 与安卓原生支持的国际 WIFI 二维码协议，真机相机直接扫就能连网。但 App 无法自动改你家路由器，因此名称和密码必须与路由器一致。\n'
                          '• 用法 1（分享现有 Wi-Fi）：直接输入你家现有 Wi-Fi 或已建好的访客 Wi-Fi 的真实名称与密码，客人用相机扫一扫秒连，省去口头念密码。\n'
                          '• 用法 2（新建独立访客网，最安全）：点上方「生成建议强密码」→「复制密码」→ 登录路由器后台开启「访客网络 + 禁止访问内网」并贴入密码保存 → 回来让客人扫码即可隔离亲友设备与旧款 IoT 摄像头。'
                      : '• How it works: Uses the standard Android/iOS WIFI: QR protocol so any phone camera can join in 1 tap. Apps cannot edit your router automatically, so the SSID & password must match your router.\n'
                          '• Way 1 (Share Existing Wi-Fi): Enter your router\'s current Wi-Fi or Guest Wi-Fi name & real password — visitors scan to join instantly.\n'
                          '• Way 2 (Create Isolated Guest Wi-Fi — Safest): Tap "New Strong Password" → "Copy Password" → enable "Guest Network + Isolate from Local Network" in your router admin page and paste the password → scan works immediately!',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.deepMocha,
                    height: 1.45,
                  ),
                ),
                if (hasGateway) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.router_outlined,
                            size: 16, color: AppColors.primaryWarm),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isZh
                                ? '你家路由器后台：http://$gw'
                                : 'Your Router Admin: http://$gw',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.deepMocha,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _copyText(
                            'http://$gw',
                            isZh
                                ? '已复制路由器后台地址，粘贴到浏览器即可打开'
                                : 'Router URL copied — paste into your browser',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryWarm,
                            minimumSize: const Size(44, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(
                            isZh ? '复制地址' : 'Copy URL',
                            style: const TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
