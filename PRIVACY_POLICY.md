# Privacy Policy — Wi-Fi Security Guardian
# 隐私政策 — 家庭 Wi-Fi 安全卫士

**Effective Date / 生效日期:** 2026-12-17  
**Application / 应用名称:** Wi-Fi Security Guardian (家庭 Wi-Fi 安全卫士)

---

## 1. Zero Cloud Data Collection (100% On-Device) / 零云端数据收集（100% 本地运行）
Wi-Fi Security Guardian operates **100% locally on your device**.
- We do **NOT** collect, transmit, sell, or share your Wi-Fi SSID, local IP addresses, MAC addresses, discovered device lists, scan history, custom device labels, or location data to any external server.
- All network discovery, vulnerability scoring, and on-device Random Forest AI inference run strictly offline on your phone.

本应用 **100% 在您的手机本地离线运行**：
- 我们**绝不收集、上传、出售或共享**您的 Wi-Fi 名称、局域网 IP、MAC 地址、设备列表、历史扫描记录、自定义备注名或定位信息至任何外部服务器。
- 所有局域网扫描、安全评分与端侧离线 AI 推理均在您的设备本地完成。

## 2. Permissions & Purpose / 权限用途说明
- **Network & Wi-Fi State (`INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`)**: Used solely to discover devices connected to your local private Wi-Fi network via standard LAN protocols (mDNS, SSDP/UPnP, NetBIOS, ICMP, TCP port checks).
- **Nearby Wi-Fi Devices (`NEARBY_WIFI_DEVICES`, `neverForLocation`)**: Used on Android 13+ for local Wi-Fi device discovery without requesting GPS location access.
- **Optional Location (`ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`)**: Required by Android OS *only* if you choose to display your Wi-Fi SSID name. The app never tracks or stores GPS coordinates. You can decline this permission and still scan your home Wi-Fi normally.
- **Optional Notifications & Boot Persistence (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`)**: Used *only* when you manually enable the Background Anti-Piggybacking Watchdog so Android's `JobScheduler` can alert you locally if a new unfamiliar device joins your saved home Wi-Fi subnet.

- **网络、组播与附近 Wi-Fi 设备权限（含 Android 13+ `NEARBY_WIFI_DEVICES`）**：仅用于在您的家庭局域网内发现已连接设备并检测常见安全配置隐患，不依赖 GPS 定位。
- **可选位置权限**：仅受 Android 系统机制要求用于在顶部显示当前 Wi-Fi SSID 名称。本应用绝不获取、记录或上传您的 GPS 位置；即使拒绝此权限，核心安全扫描功能仍可正常使用。
- **可选通知与开机自启恢复权限**：仅在您主动开启「后台定时防蹭网守护」时生效，用于仅针对已保存的自家 Wi-Fi 网段推送本地新设备提醒。

## 3. Authorized Use Only / 合法授权使用声明
Wi-Fi Security Guardian is a **defensive home network security self-check tool**. You must only use it on private Wi-Fi networks that you own or have explicit permission to inspect. Diagnostic tools restrict scanning strictly to private RFC 1918 local networks and never perform password brute-forcing or exploitation.

本应用为**家庭防御性安全自检工具**，仅限在您本人拥有或获得明确授权的私有家庭局域网中使用。应用内置私有内网校验限制，不包含任何密码爆破或攻击载荷功能。

## 4. Local Storage & Deletion / 本地数据存储与删除
Your audit history, custom device names, trusted device whitelist, checklist progress, and optional background watchdog baseline are stored strictly locally in the app's private sandbox (`guardian_history.json`, `guardian_settings.json`, and Android `SharedPreferences: wifi_guardian_watchdog`) with Android cloud Auto Backup disabled (`android:allowBackup="false"`). Uninstalling the app or clearing app storage permanently deletes all local data.

您的历史体检分数、设备备注名、信任白名单、修复勾选进度及可选后台守护基线仅保存在手机应用私有沙盒中，且已禁用 Android 云端自动备份（`allowBackup="false"`）；卸载应用或清除应用数据即可彻底删除。

## 5. Contact / 联系方式
For privacy questions or security disclosures, please open an issue on the project repository: https://github.com/IV4N666/Moblie-fyp
