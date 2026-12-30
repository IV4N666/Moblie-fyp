import Darwin
import Flutter
import UIKit

/// Native iOS Bonjour discovery via Foundation NetServiceBrowser + NetService.
/// Uses explicit NSBonjourServices declared in Info.plist so ZERO paid multicast
/// entitlement is required, while triggering Apple's official Local Network prompt.
private final class IosBonjourScanner: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
  private let serviceTypes = [
    "_googlecast._tcp.",
    "_companion-link._tcp.",
    "_airplay._tcp.",
    "_hap._tcp.",
    "_smb._tcp.",
    "_http._tcp.",
    "_ipp._tcp.",
    "_matter._tcp.",
  ]

  private var browsers: [NetServiceBrowser] = []
  private var resolvingServices: [NetService] = []
  private var resolvedHosts: [String: String] = [:]
  private let lock = NSLock()

  func start() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.stopInternal()
      self.lock.lock()
      self.resolvedHosts.removeAll()
      self.lock.unlock()

      for svcType in self.serviceTypes {
        let browser = NetServiceBrowser()
        browser.delegate = self
        self.browsers.append(browser)
        browser.searchForServices(ofType: svcType, inDomain: "local.")
      }
    }
  }

  func stop() {
    DispatchQueue.main.async { [weak self] in
      self?.stopInternal()
    }
  }

  private func stopInternal() {
    for browser in browsers {
      browser.stop()
      browser.delegate = nil
    }
    browsers.removeAll()
    for svc in resolvingServices {
      svc.stop()
      svc.delegate = nil
    }
    resolvingServices.removeAll()
  }

  func snapshotHosts() -> [String: String] {
    lock.lock()
    defer { lock.unlock() }
    return resolvedHosts
  }

  func netServiceBrowser(
    _ browser: NetServiceBrowser,
    didFind service: NetService,
    moreComing: Bool
  ) {
    if resolvingServices.count >= 40 { return }
    service.delegate = self
    resolvingServices.append(service)
    service.resolve(withTimeout: 4.0)
  }

  func netServiceDidResolveAddress(_ sender: NetService) {
    guard let addresses = sender.addresses else { return }
    for data in addresses {
      var resolvedIp: String?
      data.withUnsafeBytes { rawBuf in
        guard rawBuf.count >= MemoryLayout<sockaddr_in>.size,
              let base = rawBuf.baseAddress
        else { return }
        let sa = base.assumingMemoryBound(to: sockaddr.self)
        if sa.pointee.sa_family == sa_family_t(AF_INET) {
          var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
          let len = socklen_t(MemoryLayout<sockaddr_in>.size)
          if getnameinfo(sa, len, &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
            resolvedIp = String(cString: host)
          }
        }
      }
      if let ip = resolvedIp, !ip.isEmpty, !ip.contains(":") {
        lock.lock()
        let prev = resolvedHosts[ip]
        if prev == nil || (prev?.isEmpty == true && !sender.name.isEmpty) {
          resolvedHosts[ip] = sender.name
        }
        lock.unlock()
        break
      }
    }
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let bonjourScanner = IosBonjourScanner()
  private var scanSession: Int64 = 0

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "wifi_guardian/lan",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self, weak controller] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        switch call.method {
        case "getAppFilesDir":
          result(self.getAppSupportDir())
        case "shareText":
          let args = call.arguments as? [String: Any]
          let subject = args?["subject"] as? String ?? "Wi-Fi Security Guardian Report"
          let text = args?["text"] as? String ?? ""
          if let vc = controller {
            result(self.presentShareSheet(subject: subject, text: text, controller: vc))
          } else {
            result(false)
          }
        case "getWifiLinkInfo":
          result(self.getIosWifiLinkInfo())
        case "beginLanScan":
          self.scanSession += 1
          self.bonjourScanner.start()
          var info = self.getIosWifiLinkInfo() ?? [:]
          info["sessionId"] = self.scanSession
          result(info)
        case "endLanScan":
          self.bonjourScanner.stop()
          result(true)
        case "cancelLanScan":
          self.bonjourScanner.stop()
          result(true)
        case "getNsdHosts":
          result(self.bonjourScanner.snapshotHosts())
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func getAppSupportDir() -> String? {
    guard
      let url = FileManager.default.urls(
        for: .applicationSupportDirectory,
        in: .userDomainMask
      ).first
    else {
      return nil
    }
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url.path
  }

  private func presentShareSheet(
    subject: String,
    text: String,
    controller: UIViewController
  ) -> Bool {
    guard !text.isEmpty else { return false }
    let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    vc.setValue(subject, forKey: "subject")
    if let pop = vc.popoverPresentationController {
      pop.sourceView = controller.view
      pop.sourceRect = CGRect(
        x: controller.view.bounds.midX,
        y: controller.view.bounds.midY,
        width: 1,
        height: 1
      )
      pop.permittedArrowDirections = []
    }
    controller.present(vc, animated: true)
    return true
  }

  private func getIosWifiLinkInfo() -> [String: Any]? {
    var ifaddr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return nil }
    defer { freeifaddrs(ifaddr) }

    var localIp = ""
    var prefixLen = 24

    var ptr = firstAddr
    while true {
      let iface = ptr.pointee
      let name = String(cString: iface.ifa_name)
      if let addrPtr = iface.ifa_addr,
         addrPtr.pointee.sa_family == UInt8(AF_INET),
         name == "en0"
      {
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        if getnameinfo(
          addrPtr,
          socklen_t(addrPtr.pointee.sa_len),
          &host,
          socklen_t(host.count),
          nil,
          0,
          NI_NUMERICHOST
        ) == 0 {
          localIp = String(cString: host)
        }
        if let maskPtr = iface.ifa_netmask,
           maskPtr.pointee.sa_family == UInt8(AF_INET)
        {
          let sin = maskPtr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
            $0.pointee
          }
          let maskVal = UInt32(bigEndian: sin.sin_addr.s_addr)
          let bits = maskVal.nonzeroBitCount
          if bits >= 16 && bits <= 30 {
            prefixLen = bits
          }
        }
        break
      }
      guard let next = iface.ifa_next else { break }
      ptr = next
    }

    guard !localIp.isEmpty else { return nil }
    return [
      "localIp": localIp,
      "prefixLength": prefixLen,
      "gatewayIp": "",
      "frequencyMhz": 0,
      "linkSpeedMbps": 0,
      "rssiDbm": 0,
      "securityType": "",
      "wifiSsid": "",
      "dnsServers": [String](),
      "deviceModel": "Apple \(UIDevice.current.model)",
    ]
  }
}
