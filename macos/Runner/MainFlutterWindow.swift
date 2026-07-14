import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// 紧凑手机预览尺寸，适合桌面屏幕
  private static let phoneWidth: CGFloat = 375
  private static let phoneHeight: CGFloat = 667

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    var contentWidth = Self.phoneWidth
    var contentHeight = Self.phoneHeight

    if let screen = NSScreen.main {
      let screenFrame = screen.visibleFrame
      // 不超过屏幕可用高度的 85%
      let maxContentHeight = screenFrame.height * 0.85
      if contentHeight > maxContentHeight {
        contentHeight = maxContentHeight
      }
    }

    let contentSize = NSSize(width: contentWidth, height: contentHeight)
    self.setContentSize(contentSize)

    if let screen = NSScreen.main {
      let screenFrame = screen.visibleFrame
      let windowFrame = self.frameRect(forContentRect: NSRect(origin: .zero, size: contentSize))
      let origin = NSPoint(
        x: screenFrame.midX - windowFrame.width / 2,
        y: screenFrame.midY - windowFrame.height / 2
      )
      self.setFrame(NSRect(origin: origin, size: windowFrame.size), display: true)
    }

    self.styleMask.remove(.resizable)
    self.standardWindowButton(.zoomButton)?.isEnabled = false

    let fixedSize = self.frame.size
    self.minSize = fixedSize
    self.maxSize = fixedSize

    self.isMovable = false
    self.isMovableByWindowBackground = false

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
