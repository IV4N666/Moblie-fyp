import 'package:flutter/material.dart';
import '../../services/app_settings_service.dart';

class SecurityTipsScreen extends StatelessWidget {
  const SecurityTipsScreen({super.key});

  static const deepMocha = Color(0xFF4E342E);
  static const primaryWarm = Color(0xFF6D4C41);

  final List<Map<String, dynamic>> tips = const [
    {
      'title': 'Put Smart Gadgets on Your Guest Wi-Fi',
      'titleZh': '把智能小家电连到“访客 Wi-Fi”做隔离',
      'icon': Icons.home_outlined,
      'color': Color(0xFF52796F),
      'summary':
          'Smart bulbs, robot vacuums, and inexpensive cameras rarely get security updates. Connecting them to your router\'s Guest Wi-Fi keeps them separated from family phones and work laptops.',
      'summaryZh':
          '智能灯泡、扫地机器人和便宜摄像头很少更新安全补丁。把它们统一连到路由器的“访客网络”，就能和家人的手机、办公电脑彻底隔离。',
      'action':
          'Open your Router App/Web Page > Turn On "Guest Network" > Connect IoT appliances to the Guest Wi-Fi.',
      'actionZh':
          '打开路由器手机 App 或网页后台 > 开启“访客网络 (Guest Wi-Fi)” > 让智能小家电连接访客网络。',
    },
    {
      'title': 'Turn Off Router UPnP (Universal Plug and Play)',
      'titleZh': '关闭路由器的 UPnP 自动端口映射',
      'icon': Icons.lock_outline,
      'color': Color(0xFFC88A2E),
      'summary':
          'UPnP lets any gadget inside your home open holes in your router\'s firewall to the outside Internet without asking you. Turning it off blocks automated outside attacks.',
      'summaryZh':
          'UPnP 会允许家里的设备在不询问你的情况下自行在防火墙上打洞暴露到公网。关闭它能有效防止外部黑客自动入侵。',
      'action':
          'Router Settings > Advanced / NAT Forwarding > Switch UPnP to "Off".',
      'actionZh':
          '路由器设置 > 高级设置 / NAT 转发 > 将 UPnP 开关设为“关闭”。',
    },
    {
      'title': 'Use WPA2-AES or WPA3 Wi-Fi Password Protection',
      'titleZh': '使用 WPA2-AES 或最新 WPA3 无线加密',
      'icon': Icons.wifi_password,
      'color': Color(0xFF2D6A4F),
      'summary':
          'Old Wi-Fi encryption modes (WEP or WPA-TKIP) can be broken in minutes. Ensure your router uses WPA2-Personal (AES) or WPA3 with a 12+ character Wi-Fi password.',
      'summaryZh':
          '老旧的 WEP 或普通 WPA 加密几分钟就能被免费工具破解。请确认家里 Wi-Fi 使用 WPA2-AES 或 WPA3，并搭配 12 位以上密码。',
      'action':
          'Router Wireless Settings > Security Mode > Choose "WPA2/WPA3-Personal".',
      'actionZh':
          '路由器无线设置 > 加密方式 > 选择“WPA2-个人版 (AES)”或“WPA2/WPA3 混合加密”。',
    },
    {
      'title': 'Change Default "admin" Login Passwords',
      'titleZh': '修改路由器与摄像头的默认 admin 管理密码',
      'icon': Icons.key_outlined,
      'color': Color(0xFFD97706),
      'summary':
          'Note that your Router Admin Password is separate from your Wi-Fi Password! Never leave router or camera logins set to factory defaults like "admin / admin".',
      'summaryZh':
          '注意“路由器后台管理密码”和“连 Wi-Fi 的密码”不是同一个！千万不要保留出厂默认的 admin / 123456，否则极易被物联网病毒接管。',
      'action':
          'Device Settings > Administration > Set a unique 12+ character admin password.',
      'actionZh':
          '设备后台 > 系统管理 / 修改管理员密码 > 设置独立的 12 位以上强密码。',
    },
    {
      'title': 'Disable Legacy Telnet & Remote WAN Management',
      'titleZh': '关闭过时的 Telnet 与“外网远程管理”',
      'icon': Icons.terminal,
      'color': Color(0xFFC53030),
      'summary':
          'Telnet sends passwords in plain readable text, and WAN Management exposes your router login page to the entire Internet. Both should stay turned Off at home.',
      'summaryZh':
          'Telnet 会明文裸奔密码，而“远程 Web 管理 (WAN)”会把你家路由器登录页暴露给全世界。日常家庭使用请务必将这两项全部关闭。',
      'action':
          'Router Admin > System / Remote Management > Turn Off Telnet and Remote WAN Access.',
      'actionZh':
          '路由器后台 > 系统工具 / 远程管理 > 关闭 Telnet 服务与外网远程管理。',
    },
    {
      'title': 'Turn On Automatic Router & Camera Updates',
      'titleZh': '开启路由器与智能摄像头的自动固件更新',
      'icon': Icons.system_update_alt,
      'color': Color(0xFF8D6E63),
      'summary':
          'Manufacturers regularly release free firmware updates that seal newly discovered security holes. Enabling auto-update protects your home while you sleep.',
      'summaryZh':
          '品牌厂商会定期推送安全补丁修补新发现的漏洞。在手机 App 里开启“夜间自动升级固件”，省心又安全。',
      'action':
          'Router or Camera App > Firmware Update > Turn On "Auto-Update Overnight".',
      'actionZh':
          '路由器或摄像头手机 App > 固件升级 > 开启“闲时自动更新固件”。',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;

    return Scaffold(
      appBar: AppBar(
        title: Text(isZh ? '家庭防黑与安全守护指南' : 'Home Wi-Fi Security Guide'),
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: tips.length,
        itemBuilder: (context, index) {
          final tip = tips[index];
          final color = tip['color'] as Color;
          final title = (isZh ? tip['titleZh'] : tip['title']) as String;
          final summary = (isZh ? tip['summaryZh'] : tip['summary']) as String;
          final action = (isZh ? tip['actionZh'] : tip['action']) as String;

          return Card(
            elevation: 0.8,
            margin: const EdgeInsets.only(bottom: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child:
                            Icon(tip['icon'] as IconData, color: color, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: deepMocha,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    summary,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade700,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDFBF7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEFEBE9)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.touch_app_outlined,
                            size: 17, color: primaryWarm),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isZh ? '一步操作：$action' : 'How to do it: $action',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF5D4037),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
