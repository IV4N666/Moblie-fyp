package com.ivan.wifi_guardian_app

import android.Manifest
import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.system.Os
import android.system.OsConstants
import android.system.StructPollfd
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.FileDescriptor
import java.net.ConnectException
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.NoRouteToHostException
import java.net.PortUnreachableException
import java.net.Socket
import java.net.SocketTimeoutException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ConcurrentLinkedQueue
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Future
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null
    private val probePool = ThreadPoolExecutor(
        72,
        72,
        30L,
        TimeUnit.SECONDS,
        LinkedBlockingQueue()
    ).apply {
        allowCoreThreadTimeOut(true)
    }
    @Volatile private var scanCancelled = false
    @Volatile private var destroyed = false
    @Volatile private var lastKnownSsid = ""
    private val scanSession = AtomicLong(0L)

    private val nsdHosts = ConcurrentHashMap<String, String>()
    private val activeNsdListeners = CopyOnWriteArrayList<NsdManager.DiscoveryListener>()
    private val nsdResolveQueue = ConcurrentLinkedQueue<NsdServiceInfo>()
    private val nsdQueuedKeys = ConcurrentHashMap.newKeySet<String>()
    private val nsdResolving = AtomicBoolean(false)

    // Kept <= 8 to stay safely under AOSP NsdService's 10-listener hard cap
    private val nsdServiceTypes = listOf(
        "_googlecast._tcp.",
        "_companion-link._tcp.",
        "_airplay._tcp.",
        "_hap._tcp.",
        "_smb._tcp.",
        "_http._tcp.",
        "_ipp._tcp.",
        "_matter._tcp."
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wifi_guardian/lan")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppFilesDir" -> result.success(filesDir.absolutePath)
                    "getWifiSpectrumScan" -> result.success(getWifiSpectrumScan())
                    "openLocationSettings" -> {
                        val opened = try {
                            startActivity(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                            true
                        } catch (_: Exception) {
                            false
                        }
                        result.success(opened)
                    }
                    "shareText" -> {
                        val subject = call.argument<String>("subject") ?: "Wi-Fi Security Guardian Report"
                        val text = call.argument<String>("text") ?: ""
                        result.success(launchShareSheet(subject, text))
                    }
                    "beginLanScan" -> {
                        val sid = scanSession.incrementAndGet()
                        scanCancelled = false
                        acquireMulticast()
                        bindToWifi(true)
                        startNsdDiscovery()
                        val info = HashMap<String, Any>()
                        getWifiLinkInfo()?.let { info.putAll(it) }
                        info["sessionId"] = sid
                        result.success(info)
                    }
                    "endLanScan" -> {
                        val sid = call.argument<Number>("sessionId")?.toLong()
                        if (sid == null || sid == scanSession.get()) {
                            scanCancelled = true
                            stopNsdDiscovery()
                            releaseMulticast()
                            bindToWifi(false)
                        }
                        result.success(true)
                    }
                    "cancelLanScan" -> {
                        scanCancelled = true
                        scanSession.incrementAndGet()
                        result.success(true)
                    }
                    "getWifiLinkInfo" -> {
                        Thread {
                            val info = getWifiLinkInfo(allowCallback = true)
                            if (!destroyed) {
                                runOnUiThread {
                                    try { result.success(info) } catch (_: Exception) {}
                                }
                            }
                        }.start()
                    }
                    "getNsdHosts" -> result.success(HashMap(nsdHosts))
                    "setWatchdogEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val intervalHours = (call.argument<Int>("intervalHours") ?: 6).coerceIn(1, 24)
                        val knownIps = call.argument<List<String>>("knownIps") ?: emptyList()
                        val homeSubnet = call.argument<String>("homeSubnet") ?: ""
                        val isZh = call.argument<Boolean>("isZh") ?: false
                        result.success(configureWatchdog(enabled, intervalHours, knownIps, homeSubnet, isZh))
                    }
                    "syncWatchdogBaseline" -> {
                        val knownIps = call.argument<List<String>>("knownIps") ?: emptyList()
                        val homeSubnet = call.argument<String>("homeSubnet") ?: ""
                        val isZh = call.argument<Boolean>("isZh") ?: false
                        saveWatchdogPrefs(knownIps, homeSubnet, isZh)
                        result.success(true)
                    }
                    "fastIcmpAndUdpSweep" -> {
                        val ips = call.argument<List<String>>("ips") ?: emptyList()
                        val timeoutMs = call.argument<Int>("timeoutMs") ?: 500
                        val sid = scanSession.get()
                        Thread {
                            val alive = ConcurrentHashMap<String, Int>()
                            val futures = ArrayList<Future<*>>(ips.size)
                            for (ip in ips) {
                                if (scanCancelled || destroyed || scanSession.get() != sid) break
                                try {
                                    futures.add(probePool.submit {
                                        if (scanCancelled || destroyed || scanSession.get() != sid) return@submit
                                        val rtt = probeIcmpOrUdpUnreachable(ip, timeoutMs, sid)
                                        if (rtt >= 0) {
                                            alive[ip] = rtt
                                        }
                                    })
                                } catch (_: RejectedExecutionException) {
                                    break
                                }
                                // Gentle 4ms pacing (~25 pkts/100ms) prevents Wi-Fi DTIM broadcast drops
                                try { Thread.sleep(4) } catch (_: Exception) {}
                            }
                            for (f in futures) {
                                if (scanCancelled || destroyed || scanSession.get() != sid) {
                                    f.cancel(true)
                                    continue
                                }
                                try { f.get() } catch (_: Exception) {}
                            }
                            if (!destroyed) {
                                runOnUiThread {
                                    try { result.success(HashMap(alive)) } catch (_: Exception) {}
                                }
                            }
                        }.start()
                    }
                    "arpStealthSweep" -> {
                        val ips = call.argument<List<String>>("ips") ?: emptyList()
                        val timeoutMs = call.argument<Int>("timeoutMs") ?: 3650
                        val sid = scanSession.get()
                        Thread {
                            val directAlive = ConcurrentHashMap<String, Int>()
                            val arpStealthAlive = ConcurrentHashMap<String, Int>()
                            val futures = ArrayList<Future<*>>(ips.size)
                            for (ip in ips) {
                                if (scanCancelled || destroyed || scanSession.get() != sid) break
                                try {
                                    futures.add(probePool.submit {
                                        if (scanCancelled || destroyed || scanSession.get() != sid) return@submit
                                        val start = System.nanoTime()
                                        when (probeL2ArpOracle(ip, timeoutMs)) {
                                            1 -> {
                                                val ms = ((System.nanoTime() - start) / 1_000_000L).toInt().coerceAtLeast(1)
                                                directAlive[ip] = ms
                                            }
                                            2 -> {
                                                arpStealthAlive[ip] = 18
                                            }
                                        }
                                    })
                                } catch (_: RejectedExecutionException) {
                                    break
                                }
                                // 13ms pacing = ~7.5 ARP requests per 100ms DTIM beacon (zero CAB queue overflow!)
                                try { Thread.sleep(13) } catch (_: Exception) {}
                            }
                            for (f in futures) {
                                if (scanCancelled || destroyed || scanSession.get() != sid) {
                                    f.cancel(true)
                                    continue
                                }
                                try { f.get() } catch (_: Exception) {}
                            }
                            val payload = mapOf(
                                "direct" to HashMap(directAlive),
                                "stealth" to HashMap(arpStealthAlive)
                            )
                            if (!destroyed) {
                                runOnUiThread {
                                    try { result.success(payload) } catch (_: Exception) {}
                                }
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun acquireMulticast() {
        try {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            if (multicastLock == null) {
                multicastLock = wm?.createMulticastLock("wifi_guardian_multicast")?.apply {
                    setReferenceCounted(false)
                }
            }
            if (multicastLock?.isHeld != true) {
                multicastLock?.acquire()
            }
        } catch (_: Exception) {}
    }

    private fun releaseMulticast() {
        try {
            if (multicastLock?.isHeld == true) {
                multicastLock?.release()
            }
        } catch (_: Exception) {}
    }

    private fun findWifiNetwork(): Network? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return null
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return null
        return try {
            fun isDirectWifi(net: Network?): Boolean {
                if (net == null) return false
                val caps = cm.getNetworkCapabilities(net) ?: return false
                return caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                    !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && isDirectWifi(cm.activeNetwork)) {
                cm.activeNetwork
            } else {
                @Suppress("DEPRECATION")
                cm.allNetworks.firstOrNull { isDirectWifi(it) }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun bindToWifi(enable: Boolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
        try {
            cm.bindProcessToNetwork(if (enable) findWifiNetwork() else null)
        } catch (_: Exception) {}
    }

    private fun hasFineLocationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return try {
            checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        } catch (_: Exception) {
            false
        }
    }

    private fun isLocationServiceEnabled(): Boolean {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return false
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                lm.isLocationEnabled
            } else {
                @Suppress("DEPRECATION")
                lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                    lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun cleanSsid(raw: String?): String {
        if (raw.isNullOrBlank()) return ""
        var s = raw.trim()
        if (s.length >= 2 && s.startsWith("\"") && s.endsWith("\"")) {
            s = s.substring(1, s.length - 1).trim()
        }
        val lower = s.lowercase()
        if (s.isEmpty() || lower == "<unknown ssid>" || lower == "unknown ssid" || lower == "0x" || lower == "<unknown>") {
            return ""
        }
        return s
    }

    private fun queryWifiInfoViaCallback(cm: ConnectivityManager): WifiInfo? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        val holder = AtomicReference<WifiInfo?>(null)
        val latch = CountDownLatch(1)
        val req = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .build()
        val cb = object : ConnectivityManager.NetworkCallback(
            ConnectivityManager.NetworkCallback.FLAG_INCLUDE_LOCATION_INFO
        ) {
            override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                val wi = caps.transportInfo as? WifiInfo
                if (wi != null) {
                    holder.compareAndSet(null, wi)
                    latch.countDown()
                }
            }
        }
        return try {
            cm.registerNetworkCallback(req, cb)
            latch.await(450, TimeUnit.MILLISECONDS)
            holder.get()
        } catch (_: Exception) {
            null
        } finally {
            try { cm.unregisterNetworkCallback(cb) } catch (_: Exception) {}
        }
    }

    private fun mapSecurityType(wi: WifiInfo): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return ""
        return when (wi.currentSecurityType) {
            WifiInfo.SECURITY_TYPE_OPEN -> "OPEN"
            WifiInfo.SECURITY_TYPE_WEP -> "WEP"
            WifiInfo.SECURITY_TYPE_PSK -> "WPA2"
            WifiInfo.SECURITY_TYPE_SAE -> "WPA3"
            WifiInfo.SECURITY_TYPE_OWE -> "OWE"
            WifiInfo.SECURITY_TYPE_EAP,
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE,
            WifiInfo.SECURITY_TYPE_EAP_WPA3_ENTERPRISE_192_BIT -> "WPA-Enterprise"
            WifiInfo.SECURITY_TYPE_WAPI_PSK,
            WifiInfo.SECURITY_TYPE_WAPI_CERT -> "WAPI"
            else -> ""
        }
    }

    private fun getWifiLinkInfo(allowCallback: Boolean = false): Map<String, Any>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return null
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return null
        val net = findWifiNetwork() ?: return null
        return try {
            val lp = cm.getLinkProperties(net) ?: return null
            val v4 = lp.linkAddresses.firstOrNull {
                it.address is Inet4Address && !it.address.isLoopbackAddress
            } ?: return null
            val gw = lp.routes.firstOrNull {
                it.isDefaultRoute && it.gateway is Inet4Address && !(it.gateway?.hostAddress ?: "").startsWith("0.")
            }?.gateway?.hostAddress

            val fineLoc = hasFineLocationPermission()
            val locOn = isLocationServiceEnabled()
            var freqMhz = 0
            var linkSpeedMbps = 0
            var rssiDbm = 0
            var securityType = ""
            var wifiSsid = ""
            var bssid = ""
            try {
                val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                val callbackWi = if (allowCallback && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    queryWifiInfoViaCallback(cm)
                } else {
                    null
                }
                @Suppress("DEPRECATION")
                val legacyWi = wm?.connectionInfo
                val primaryWi = callbackWi ?: legacyWi
                if (primaryWi != null) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        freqMhz = primaryWi.frequency
                    }
                    linkSpeedMbps = primaryWi.linkSpeed
                    rssiDbm = primaryWi.rssi
                    securityType = mapSecurityType(primaryWi)
                    wifiSsid = cleanSsid(primaryWi.ssid)
                    bssid = (primaryWi.bssid ?: "").trim()
                }
                if (wifiSsid.isEmpty() && legacyWi != null && legacyWi !== primaryWi) {
                    wifiSsid = cleanSsid(legacyWi.ssid)
                    if (bssid.isEmpty()) bssid = (legacyWi.bssid ?: "").trim()
                    if (securityType.isEmpty()) securityType = mapSecurityType(legacyWi)
                }
                // Fallback: match active AP BSSID against WifiManager scanResults when direct SSID is redacted
                if (wifiSsid.isEmpty() && fineLoc && locOn && wm != null &&
                    bssid.isNotEmpty() && bssid != "02:00:00:00:00:00"
                ) {
                    try {
                        @Suppress("DEPRECATION", "MissingPermission")
                        val match = wm.scanResults?.firstOrNull {
                            it.BSSID.equals(bssid, ignoreCase = true)
                        }
                        if (match != null) {
                            val candidate = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                match.wifiSsid?.toString()
                            } else {
                                @Suppress("DEPRECATION")
                                match.SSID
                            }
                            wifiSsid = cleanSsid(candidate)
                        }
                    } catch (_: Exception) {}
                }
                if (wifiSsid.isNotEmpty()) {
                    lastKnownSsid = wifiSsid
                } else if (!allowCallback && fineLoc && locOn && lastKnownSsid.isNotEmpty()) {
                    wifiSsid = lastKnownSsid
                }
            } catch (_: Exception) {}

            val dnsList = lp.dnsServers.mapNotNull { it.hostAddress }
            val brand = (Build.MANUFACTURER ?: "").trim()
            val model = (Build.MODEL ?: "").trim()
            val deviceModel = when {
                model.isEmpty() -> ""
                brand.isEmpty() || model.lowercase().startsWith(brand.lowercase()) -> model
                else -> "${brand.replaceFirstChar { it.uppercase() }} $model"
            }

            mapOf(
                "localIp" to (v4.address.hostAddress ?: ""),
                "prefixLength" to v4.prefixLength,
                "gatewayIp" to (gw ?: ""),
                "frequencyMhz" to freqMhz,
                "linkSpeedMbps" to linkSpeedMbps,
                "rssiDbm" to rssiDbm,
                "securityType" to securityType,
                "wifiSsid" to wifiSsid,
                "hasFineLocation" to fineLoc,
                "locationEnabled" to locOn,
                "dnsServers" to dnsList,
                "deviceModel" to deviceModel
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun getWifiSpectrumScan(): List<Map<String, Any>> {
        return try {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return emptyList()
            @Suppress("DEPRECATION", "MissingPermission")
            val results = wm.scanResults ?: return emptyList()
            results
                .sortedByDescending { it.level }
                .distinctBy { it.BSSID ?: "${it.frequency}:${it.level}" }
                .take(40)
                .map { sr ->
                    val rawSsid = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        sr.wifiSsid?.toString()
                    } else {
                        @Suppress("DEPRECATION")
                        sr.SSID
                    }
                    mapOf(
                        "ssid" to cleanSsid(rawSsid),
                        "bssid" to (sr.BSSID ?: ""),
                        "freqMhz" to sr.frequency,
                        "levelDbm" to sr.level,
                        "capabilities" to (sr.capabilities ?: "")
                    )
                }
        } catch (_: SecurityException) {
            emptyList()
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun launchShareSheet(subject: String, text: String): Boolean {
        if (text.isEmpty()) return false
        return try {
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, subject)
                putExtra(Intent.EXTRA_TEXT, text)
            }
            val chooser = Intent.createChooser(sendIntent, subject)
            startActivity(chooser)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun startNsdDiscovery() {
        stopNsdDiscovery()
        nsdHosts.clear()
        nsdResolveQueue.clear()
        nsdQueuedKeys.clear()
        nsdResolving.set(false)
        val sid = scanSession.get()
        val nsd = getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return
        for (svcType in nsdServiceTypes) {
            lateinit var listener: NsdManager.DiscoveryListener
            listener = object : NsdManager.DiscoveryListener {
                override fun onDiscoveryStarted(regType: String) {}
                override fun onServiceFound(service: NsdServiceInfo) {
                    if (scanCancelled || destroyed || scanSession.get() != sid) return
                    val key = "${service.serviceType}|${service.serviceName}"
                    if (nsdQueuedKeys.size < 40 && nsdQueuedKeys.add(key)) {
                        nsdResolveQueue.offer(service)
                        drainNsdResolveQueue(nsd, sid)
                    }
                }
                override fun onServiceLost(service: NsdServiceInfo) {}
                override fun onDiscoveryStopped(serviceType: String) {}
                override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                    activeNsdListeners.remove(listener)
                }
                override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
            }
            try {
                activeNsdListeners.add(listener)
                nsd.discoverServices(svcType, NsdManager.PROTOCOL_DNS_SD, listener)
            } catch (_: Exception) {
                activeNsdListeners.remove(listener)
            }
        }
    }

    private fun drainNsdResolveQueue(nsd: NsdManager, sid: Long) {
        if (scanCancelled || destroyed || scanSession.get() != sid) return
        if (!nsdResolving.compareAndSet(false, true)) return
        val next = nsdResolveQueue.poll()
        if (next == null) {
            nsdResolving.set(false)
            return
        }
        try {
            @Suppress("DEPRECATION")
            nsd.resolveService(next, object : NsdManager.ResolveListener {
                override fun onResolveFailed(si: NsdServiceInfo, code: Int) {
                    nsdResolving.set(false)
                    if (scanSession.get() == sid) drainNsdResolveQueue(nsd, sid)
                }
                override fun onServiceResolved(resolved: NsdServiceInfo) {
                    if (scanSession.get() == sid && !destroyed) {
                        val v4Host = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            resolved.hostAddresses.firstOrNull { it is Inet4Address }?.hostAddress
                        } else {
                            @Suppress("DEPRECATION")
                            resolved.host?.hostAddress
                        }
                        val name = resolved.serviceName
                        if (!v4Host.isNullOrEmpty() && !v4Host.contains(":")) {
                            val prev = nsdHosts[v4Host]
                            if (!name.isNullOrBlank() && prev.isNullOrBlank()) {
                                nsdHosts[v4Host] = name
                            } else if (prev == null) {
                                nsdHosts[v4Host] = ""
                            }
                        }
                    }
                    nsdResolving.set(false)
                    if (scanSession.get() == sid) drainNsdResolveQueue(nsd, sid)
                }
            })
        } catch (_: Exception) {
            nsdResolving.set(false)
            if (scanSession.get() == sid) drainNsdResolveQueue(nsd, sid)
        }
    }

    private fun stopNsdDiscovery() {
        nsdResolveQueue.clear()
        nsdQueuedKeys.clear()
        val nsd = getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return
        for (l in activeNsdListeners) {
            try { nsd.stopServiceDiscovery(l) } catch (_: Exception) {}
        }
        activeNsdListeners.clear()
    }

    /// In-process unprivileged IPPROTO_ICMP ping + connected UDP:33434 PortUnreachable check (0 child processes!)
    private fun probeIcmpOrUdpUnreachable(ip: String, timeoutMs: Int, sid: Long): Int {
        val addr = try { InetAddress.getByName(ip) } catch (_: Exception) { return -1 }

        // 1. Try unprivileged Linux/Android SOCK_DGRAM IPPROTO_ICMP socket
        var fd: FileDescriptor? = null
        try {
            fd = Os.socket(OsConstants.AF_INET, OsConstants.SOCK_DGRAM, OsConstants.IPPROTO_ICMP)
            val echo = byteArrayOf(8, 0, 0, 0, 0, 1, 0, 1, 0x57, 0x47)
            val start = System.nanoTime()
            Os.sendto(fd, echo, 0, echo.size, 0, addr, 0)
            val pfd = StructPollfd().apply {
                this.fd = fd
                this.events = OsConstants.POLLIN.toShort()
            }
            val rc = Os.poll(arrayOf(pfd), timeoutMs)
            if (rc > 0 && (pfd.revents.toInt() and OsConstants.POLLIN) != 0) {
                val buf = ByteArray(64)
                val n = Os.recvfrom(fd, buf, 0, buf.size, 0, null)
                if (n >= 8 && buf[0].toInt() == 0) {
                    return ((System.nanoTime() - start) / 1_000_000L).toInt().coerceAtLeast(1)
                }
            }
        } catch (_: Exception) {
        } finally {
            if (fd != null) try { Os.close(fd) } catch (_: Exception) {}
        }

        if (scanCancelled || destroyed || scanSession.get() != sid) return -1

        // 2. Connected UDP high-port probe: catches Android/iOS phones returning ICMP Port Unreachable!
        var ds: DatagramSocket? = null
        val udpStart = System.nanoTime()
        try {
            ds = DatagramSocket()
            ds.soTimeout = 180
            ds.connect(addr, 33434)
            val pkt = DatagramPacket(byteArrayOf(0), 1, addr, 33434)
            ds.send(pkt)
            val rx = DatagramPacket(ByteArray(16), 16)
            ds.receive(rx)
            return ((System.nanoTime() - udpStart) / 1_000_000L).toInt().coerceAtLeast(1)
        } catch (_: PortUnreachableException) {
            return ((System.nanoTime() - udpStart) / 1_000_000L).toInt().coerceAtLeast(1)
        } catch (_: Exception) {
        } finally {
            try { ds?.close() } catch (_: Exception) {}
        }

        return -1
    }

    /**
     * Kernel Layer-2 ARP Oracle (non-root Android 11-15):
     * - Returns 1 if host actively opened or TCP-RST rejected port 445/62078
     * - Returns 2 if host answered Layer-2 ARP (so kernel did NOT throw EHOSTUNREACH at ~3050ms)
     *   and silently dropped TCP SYN (catches Windows Public Firewall laptops & silent phones/IoT!)
     * - Returns 0 if host is offline (NoRouteToHostException / EHOSTUNREACH)
     */
    private fun probeL2ArpOracle(ip: String, timeoutMs: Int): Int {
        val sock = Socket()
        return try {
            sock.connect(InetSocketAddress(ip, 445), timeoutMs)
            1
        } catch (_: SocketTimeoutException) {
            2
        } catch (_: NoRouteToHostException) {
            0
        } catch (e: ConnectException) {
            val msg = (e.message ?: "").lowercase()
            if (msg.contains("refused") || msg.contains("reset")) 1 else 0
        } catch (_: Exception) {
            0
        } finally {
            try { sock.close() } catch (_: Exception) {}
        }
    }

    private fun saveWatchdogPrefs(knownIps: List<String>, homeSubnet: String, isZh: Boolean) {
        try {
            val prefs = getSharedPreferences(WifiWatchdogJobService.PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
                .putStringSet(WifiWatchdogJobService.KEY_KNOWN_IPS, knownIps.toSet())
                .putBoolean(WifiWatchdogJobService.KEY_IS_ZH, isZh)
            if (homeSubnet.isNotBlank()) {
                editor.putString(WifiWatchdogJobService.KEY_HOME_SUBNET, homeSubnet)
            }
            editor.apply()
        } catch (_: Exception) {}
    }

    private fun configureWatchdog(
        enabled: Boolean,
        intervalHours: Int,
        knownIps: List<String>,
        homeSubnet: String,
        isZh: Boolean
    ): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) return false
        saveWatchdogPrefs(knownIps, homeSubnet, isZh)
        val js = getSystemService(Context.JOB_SCHEDULER_SERVICE) as? JobScheduler ?: return false
        if (!enabled) {
            js.cancel(WifiWatchdogJobService.JOB_ID)
            return true
        }
        return try {
            val component = ComponentName(this, WifiWatchdogJobService::class.java)
            val periodMs = intervalHours * 60L * 60L * 1000L
            val info = JobInfo.Builder(WifiWatchdogJobService.JOB_ID, component)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_UNMETERED)
                .setPeriodic(periodMs)
                .setPersisted(true)
                .build()
            js.schedule(info) == JobScheduler.RESULT_SUCCESS
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        destroyed = true
        scanCancelled = true
        scanSession.incrementAndGet()
        stopNsdDiscovery()
        releaseMulticast()
        bindToWifi(false)
        probePool.shutdownNow()
        super.onDestroy()
    }
}
