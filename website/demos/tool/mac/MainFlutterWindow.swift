import Cocoa
import FlutterMacOS

/// The window of an app that records and is never seen: the app never comes
/// to the front (LSBackgroundOnly), its window is clear, and the engine is not
/// told that other windows cover it, which would stop its frames.
class MainFlutterWindow: NSWindow {
  private let activity = ProcessInfo.processInfo.beginActivity(
    options: .userInitiatedAllowingIdleSystemSleep,
    reason: "Records demos with its window unseen"
  )

  override func awakeFromNib() {
    let controller = FlutterViewController()
    let frame = self.frame
    contentViewController = controller
    setFrame(frame, display: true)
    alphaValue = 0
    ignoresMouseEvents = true
    (NSApp.delegate as? FlutterAppDelegate)?.removeApplicationLifecycleDelegate(controller.engine)
    RegisterGeneratedPlugins(registry: controller)
    super.awakeFromNib()
  }
}
