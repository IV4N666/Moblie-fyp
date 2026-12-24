package com.example.wifi_guardian_app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobParameters
import android.app.job.JobService
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.system.Os
import android.system.OsConstants
import android.system.StructPollfd
import java.io.FileDescriptor
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.PortUnreachableException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Battery-friendly native Android JobScheduler anti-piggybacking watchdog.
 * Runs only on the user's private RFC 1918 home Wi-Fi subnet (never on foreign/VPN/public networks),
 * performs a lightweight ICMP/UDP-33434 sweep, and raises a local notification when a new IP joins.
 */
class WifiWatchdogJobService : JobService() {
    companion object {
        const val JOB_ID = 9488
        const val PREFS_NAME = "wifi_guardian_watchdog"
        const val KEY_KNOWN_IPS = "known_ips"
        const val KEY_HOME_SUBNET = "home_subnet"
        const val KEY_IS_ZH = "is_zh"
        private const val CHANNEL_ID = "wifi_guardian_alerts"
        private const val NOTIF_ID = 9489
    }

    @Volatile
    private var currentCancelFlag: AtomicBoolean? = null

    override fun onStartJob(params: JobParameters?): Boolean {
        val cancelFlag = AtomicBoolean(false)
        currentCancelFlag = cancelFlag
        Thread {
            try {
                runBackgroundCheck(params, cancelFlag)
            } catch (_: Exception) {
            } finally {
                if (!cancelFlag.get()) {
                    jobFinished(params, false)
                }
            }
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        currentCancelFlag?.set(true)
        return false
    }

    private fun isPrivateRfc1918(ip: String): Boolean {
        val p = ip.split(".")
        if (p.size != 4) return false
        val a = p[0].toIntOrNull() ?: return false
        val b = p[1].toIntOrNull() ?: return false
        val c = p[2].toIntOrNull() ?: return false
        val d = p[3].toIntOrNull() ?: return false
        if (a !in 0..255 || b !in 0..255 || c !in 0..255 || d !in 0..255) return false
        return (a == 192 && b == 168) || a == 10 || (a == 172 && b in 16..31)
    }

    private fun runBackgroundCheck(params: JobParameters?, cancelFlag: AtomicBoolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val knownIps = prefs.getStringSet(KEY_KNOWN_IPS, emptySet()) ?: emptySet()
        val homeSubnet = prefs.getString(KEY_HOME_SUBNET, "") ?: ""
        if (knownIps.isEmpty() || homeSubnet.isBlank()) return
        val isZh = prefs.getBoolean(KEY_IS_ZH, false)

        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        fun isDirectWifi(net: Network?): Boolean {
            if (net == null) return false
            val caps = cm.getNetworkCapabilities(net) ?: return false
            return caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
        }
        val wifiNet = when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && isDirectWifi(params?.network) -> params!!.network!!
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && isDirectWifi(cm.activeNetwork) -> cm.activeNetwork!!
            else -> {
                @Suppress("DEPRECATION")
                cm.allNetworks.firstOrNull { isDirectWifi(it) } ?: return
            }
        }
        val lp = cm.getLinkProperties(wifiNet) ?: return
        val v4 = lp.linkAddresses.firstOrNull {
            it.address is Inet4Address && !it.address.isLoopbackAddress
        } ?: return
        val localIp = v4.address.hostAddress ?: return
        if (!isPrivateRfc1918(localIp)) return

        val effPrefix = v4.prefixLength.coerceIn(22, 30)
        val parts = localIp.split(".")
        if (parts.size != 4) return
        val threeOctet = "${parts[0]}.${parts[1]}.${parts[2]}"
        val cidrKey = computeCidrKey(localIp, effPrefix)
        // Support both CIDR key ("192.168.68.0/22") and legacy 3-octet prefix ("192.168.0")
        if (cidrKey != homeSubnet && threeOctet != homeSubnet) return

        val hostIps = computeHostIps(localIp, effPrefix)
        val pool = Executors.newFixedThreadPool(24)
        val foundNew = ConcurrentHashMap.newKeySet<String>()
        val futures = ArrayList<Future<*>>(hostIps.size)
        try {
            for (ip in hostIps) {
                if (cancelFlag.get()) break
                if (ip == localIp || knownIps.contains(ip)) continue
                futures.add(pool.submit {
                    if (cancelFlag.get()) return@submit
                    if (quickProbeAlive(wifiNet, ip)) {
                        foundNew.add(ip)
                    }
                })
                // Gentle 4ms pacing prevents Wi-Fi DTIM broadcast drops during background sweep
                try { Thread.sleep(4) } catch (_: Exception) {}
            }
            for (f in futures) {
                if (cancelFlag.get()) {
                    f.cancel(true)
                    continue
                }
                try { f.get() } catch (_: Exception) {}
            }
        } finally {
            pool.shutdownNow()
        }

        if (!cancelFlag.get() && foundNew.isNotEmpty()) {
            val sorted = foundNew.sorted()
            val sample = sorted.take(2).joinToString(", ")
            val title = if (isZh) {
                "⚠️ 家庭 Wi-Fi 发现 ${sorted.size} 台新接入设备"
            } else {
                "⚠️ ${sorted.size} New Device(s) Joined Your Wi-Fi"
            }
            val body = if (isZh) {
                "检测到陌生 IP（$sample），点击打开家庭 Wi-Fi 安全卫士核实是否为家人设备。"
            } else {
                "Unrecognized IP ($sample) detected on your home network. Tap to inspect or trust."
            }
            postAlertNotification(title, body, isZh)
        }
    }

    private fun computeCidrKey(localIp: String, prefixLength: Int): String {
        val parts = localIp.split(".").mapNotNull { it.toIntOrNull() }
        if (parts.size != 4) return ""
        val ipInt = (parts[0] shl 24) or (parts[1] shl 16) or (parts[2] shl 8) or parts[3]
        val effPrefix = prefixLength.coerceIn(22, 30)
        val mask = (-1 shl (32 - effPrefix))
        val net = ipInt and mask
        return "${(net ushr 24) and 0xFF}.${(net ushr 16) and 0xFF}.${(net ushr 8) and 0xFF}.${net and 0xFF}/$effPrefix"
    }

    private fun computeHostIps(localIp: String, prefixLength: Int): List<String> {
        val parts = localIp.split(".").mapNotNull { it.toIntOrNull() }
        if (parts.size != 4) return emptyList()
        val ipInt = (parts[0] shl 24) or (parts[1] shl 16) or (parts[2] shl 8) or parts[3]
        val effPrefix = prefixLength.coerceIn(22, 30)
        val mask = (-1 shl (32 - effPrefix))
        val net = ipInt and mask
        val bcast = net or mask.inv()
        val out = ArrayList<String>()
        var cur = net + 1
        while (cur < bcast) {
            out.add("${(cur ushr 24) and 0xFF}.${(cur ushr 16) and 0xFF}.${(cur ushr 8) and 0xFF}.${cur and 0xFF}")
            cur++
        }
        return out
    }

    private fun quickProbeAlive(wifiNet: Network, ip: String): Boolean {
        val addr = try { InetAddress.getByName(ip) } catch (_: Exception) { return false }
        var fd: FileDescriptor? = null
        try {
            fd = Os.socket(OsConstants.AF_INET, OsConstants.SOCK_DGRAM, OsConstants.IPPROTO_ICMP)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                try { wifiNet.bindSocket(fd) } catch (_: Exception) {}
            }
            val echo = byteArrayOf(8, 0, 0, 0, 0, 2, 0, 1, 0x57, 0x47)
            Os.sendto(fd, echo, 0, echo.size, 0, addr, 0)
            val pfd = StructPollfd().apply {
                this.fd = fd
                this.events = OsConstants.POLLIN.toShort()
            }
            val rc = Os.poll(arrayOf(pfd), 280)
            if (rc > 0 && (pfd.revents.toInt() and OsConstants.POLLIN) != 0) {
                val buf = ByteArray(64)
                val n = Os.recvfrom(fd, buf, 0, buf.size, 0, null)
                if (n >= 8 && buf[0].toInt() == 0) return true
            }
        } catch (_: Exception) {
        } finally {
            if (fd != null) try { Os.close(fd) } catch (_: Exception) {}
        }

        var ds: DatagramSocket? = null
        try {
            ds = DatagramSocket()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                try { wifiNet.bindSocket(ds) } catch (_: Exception) {}
            }
            ds.soTimeout = 140
            ds.connect(addr, 33434)
            ds.send(DatagramPacket(byteArrayOf(0), 1, addr, 33434))
            ds.receive(DatagramPacket(ByteArray(16), 16))
            return true
        } catch (_: PortUnreachableException) {
            return true
        } catch (_: Exception) {
            return false
        } finally {
            try { ds?.close() } catch (_: Exception) {}
        }
    }

    private fun postAlertNotification(title: String, body: String, isZh: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                return
            }
        }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !nm.areNotificationsEnabled()) {
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                if (isZh) "家庭 Wi-Fi 安全提醒" else "Wi-Fi Security Alerts",
                NotificationManager.IMPORTANCE_DEFAULT
            )
            nm.createNotificationChannel(channel)
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java)
        launchIntent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pi = PendingIntent.getActivity(this, 0, launchIntent, piFlags)

        // Use a monochrome system vector icon (full-color launcher icons render as white squares on Android 5-15)
        val iconRes = android.R.drawable.ic_dialog_info

        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }

        val notif = builder
            .setSmallIcon(iconRes)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(pi)
            .build()

        try {
            nm.notify(NOTIF_ID, notif)
        } catch (_: SecurityException) {}
    }
}
