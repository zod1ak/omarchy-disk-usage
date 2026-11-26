import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Disk usage popup: one row per real filesystem — fill bar, used and free.
// Data comes from df; btrfs subvolumes of the same device are deduplicated.
Panel {
  id: root
  moduleName: "zero.disk-usage"
  ipcTarget: "zero.disk-usage"
  manageIpc: true

  // Injected by the bar widget (DiskUsage.qml).
  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property color contentForeground: bar ? bar.foreground : Commons.Color.foreground
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property var disks: []
  property int refreshSeconds: {
    var v = setting("refreshSeconds", 10)
    return v > 0 ? v : 10
  }

  function open() {
    root.refresh()
    root.controller.show()
  }

  function fmtGiB(bytes) {
    return Commons.I18n.formatNumber(bytes / 1073741824, 1)
  }

  function displayName(target) {
    if (target === "/") return strings.t("root")
    var parts = target.split("/")
    return parts[parts.length - 1] || target
  }

  function refresh() {
    if (!dfProc.running) dfProc.running = true
  }

  function parse(text) {
    var out = []
    var lines = String(text || "").split("\n")
    for (var i = 1; i < lines.length; i++) {
      var cols = lines[i].trim().split(/\s+/)
      if (cols.length < 6) continue
      var source = cols[0]
      var size = parseInt(cols[1], 10)
      var used = parseInt(cols[2], 10)
      var avail = parseInt(cols[3], 10)
      var pct = parseInt(cols[4], 10)
      var target = cols[5]
      if (!target || target === "[SWAP]") continue
      // Skip small mounts (EFI, recovery) — only real data filesystems.
      if (size < 4 * 1024 * 1024 * 1024) continue
      // Deduplicate: btrfs subvolumes (/home, /var/cache/pacman/pkg, …) are
      // the same device. Keep only the first mount of each device.
      if (out.some(function (d) { return d.source === source })) continue
      out.push({ source: source, size: size, used: used, avail: avail, pct: pct, target: target })
    }
    root.disks = out
  }

  Timer {
    interval: root.refreshSeconds * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Process {
    id: dfProc
    command: ["/usr/bin/df", "-B1",
              "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs",
              "-x", "squashfs", "-x", "overlay", "-x", "iso9660",
              "--output=source,size,used,avail,pcent,target"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parse(String(text || ""))
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight + Style.space(20))

    content: Column {
      id: contentCol
      anchors.fill: parent
      spacing: Style.space(12)

      Text {
        textFormat: Text.PlainText
        text: strings.t("title")
        color: root.contentForeground
        font.family: root.contentFontFamily
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      Repeater {
        model: root.disks

        Column {
          id: diskRow
          required property var modelData
          width: contentCol.width
          spacing: Style.space(4)

          Row {
            width: parent.width
            spacing: Style.space(8)

            Text {
              textFormat: Text.PlainText
              text: root.displayName(diskRow.modelData.target)
              color: root.contentForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.body
              font.bold: true
            }

            Text {
              textFormat: Text.PlainText
              text: diskRow.modelData.target
              color: Qt.darker(root.contentForeground, 1.4)
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideMiddle
              width: parent.width - x
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          // Fill bar.
          Rectangle {
            width: parent.width
            height: Style.space(6)
            radius: height / 2
            color: Qt.darker(root.contentForeground, 1.35)

            Rectangle {
              anchors.left: parent.left
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              width: parent.width * Math.min(diskRow.modelData.pct, 100) / 100
              radius: parent.radius
              color: diskRow.modelData.pct >= 90 ? Commons.Color.accent : Qt.darker(Commons.Color.accent, 1.2)
            }
          }

          Text {
            textFormat: Text.PlainText
            text: strings.t("used.free")
                    .arg(root.fmtGiB(diskRow.modelData.used))
                    .arg(root.fmtGiB(diskRow.modelData.avail))
                    + " · " + diskRow.modelData.pct + "%"
            color: Qt.darker(root.contentForeground, 1.25)
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
}
