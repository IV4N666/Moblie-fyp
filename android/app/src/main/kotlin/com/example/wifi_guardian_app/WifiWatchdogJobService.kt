package com.example.wifi_guardian_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobParameters
import android.app.job.JobService
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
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

/**
 * Battery-friendly native Android JobScheduler anti-piggybacking watchdog.
 * Runs only on unmetered Wi-Fi, performs a lightweight ICMP/UDP-33434 sweep of the
 * local /24 home subnet, and raises a local notification when a brand-new unknown IP joins.
 */
class WifiWatchdogJobService : JobService() {
    companion object {
        const val JOB_ID = 9488
        const val PREFS_NAME = "wifi_guardian_watchdog"
        const val KEY_KNOWN_IPS = "known_ips"
        const val KEY_IS_ZH = "is_zh"
        private const val CHANNEL_ID = "wifi_guardian_alerts"
        private const val NOTIF_ID = 9489
    }

    @Volatile
    private var cancelled = false

    override fun onStartJob(params: JobParameters?): Boolean {
        cancelled = false
        Thread {
            try {
                runBackgroundCheck()
            } catch (_: Exception) {
            } finally {
                jobFinished(params, false)
            }
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters?): Boolean {
        cancelled = true
        return false
    }

    private fun runBackgroundCheck() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val knownIps = prefs.getStringSet(KEY_KNOWN_IPS, emptySet()) ?: emptySet()
        if (knownIps.isEmpty()) return
        val isZh = prefs.getBoolean(KEY_IS_ZH, false)

        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        val wifiNet = cm.allNetworks.firstOrNull { net ->
            cm.getNetworkCapabilities(net)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        } ?: return
        val lp = cm.getLinkProperties(wifiNet) ?: return
        val localIp = lp.linkAddresses.firstOrNull {
            it.address is Inet4Address && !it.address.isLoopbackAddress
        }?.address?.hostAddress ?: return

        val parts = localIp.split(".")
        if (parts.size != 4) return
        val prefix = "${parts[0]}.${parts[1]}.${parts[2]}"

        // Lightweight 24-thread sweep of /24 subnet (~1.5s total)
        val pool = Executors.newFixedThreadPool(24)
        val foundNew = ConcurrentHashMap.newKeySet<String>()
        val futures = ArrayList<Future<*>>(254)
        try {
            for (host in 1..254) {
                if (cancelled) break
                val ip = "$prefix.$host"
                if (ip == localIp || knownIps.contains(ip)) continue
                futures.add(pool.submit {
                    if (cancelled) return@submit
                    if (quickProbeAlive(ip)) {
                        foundNew.add(ip)
                    }
                })
            }
            for (f in futures) {
                if (cancelled) break
                try { f.get() } catch (_: Exception) {}
            }
        } finally {
            pool.shutdownNow()
        }

        if (!cancelled && foundNew.isNotEmpty()) {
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
            postAlertNotification(title, body)
        }
    }

    private fun quickProbeAlive(ip: String): Boolean {
        val addr = try { InetAddress.getByName(ip) } catch (_: Exception) { return false }
        var fd: FileDescriptor? = null
        try {
            fd = Os.socket(OsConstants.AF_INET, OsConstants.SOCK_DGRAM, OsConstants.IPPROTO_ICMP)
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

    private fun postAlertNotification(title: String, body: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Wi-Fi Security Alerts",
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

        val iconRes = if (applicationInfo.icon != 0) {
            applicationInfo.icon
        } else {
            android.R.drawable.ic_dialog_info
        }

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

        nm.notify(NOTIF_ID, notif)
    }
}
