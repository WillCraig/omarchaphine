import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Stay Awake — an Amphetamine-style bar toggle that prevents the screen from
// turning off. Left-click the bar button to open a dropdown menu:
//
//   • "Stay Awake" — toggle sleep prevention on/off (checkmark = on)
//   • "For 1 hour / 2 hours / 4 hours" — timed sessions that auto-release
//
// Right-click is a shortcut that toggles stay-awake off / on indefinitely.
//
// Third-party bar widgets can't reach the shell's first-party omarchy.idle
// service object, so this drives the same state through the public CLI:
// `omarchy toggle idle stay-awake|allow-idle` touches/removes
// ~/.local/state/omarchy/indicators/stay-awake, which the idle service
// watches and applies (the same file `omarchy toggle idle` uses).
// Live state is read back from `omarchy shell idle status` JSON every
// 3 seconds by parsing each SplitParser line as it arrives, so the icon
// and checkmark track changes made anywhere (built-in indicator, CLI).
// No extra resident daemon, no build step, reloads on save.
BarWidget {
  id: root
  moduleName: "delvargo.stayawake"

  property bool menuOpen: false

  property bool awake: false
  property int secondsRemaining: 0

  readonly property string iconOn: "●"   // filled circle  = awake
  readonly property string iconOff: "○"  // open circle    = asleep

  onAwakeChanged: {
    if (!awake) {
      sessionTimer.stop()
      secondsRemaining = 0
    }
  }

  // Explicit set, never a blind toggle: the desired state is named in the
  // command itself (stay-awake / allow-idle), so a stale `awake` or an
  // inverted IPC name can't flip it the wrong way.
  function setStayAwake(on) {
    Quickshell.execDetached(["/usr/bin/omarchy", "toggle", "idle", on ? "stay-awake" : "allow-idle"])
    refreshTimer.restart()
  }

  function toggleStayAwake() {
    setStayAwake(!awake)
    sessionTimer.stop()
    secondsRemaining = 0
  }

  function startTimedSession(minutes) {
    setStayAwake(true)
    secondsRemaining = minutes * 60
    sessionTimer.start()
  }

  function formatRemaining() {
    var m = Math.floor(secondsRemaining / 60)
    var s = secondsRemaining % 60
    return m + " min " + (s < 10 ? "0" : "") + s + " s left"
  }

  function refreshState() {
    if (!statusProcess.running) statusProcess.running = true
  }

  Timer {
    id: sessionTimer
    interval: 1000
    repeat: true
    onTriggered: {
      if (root.secondsRemaining > 0) {
        root.secondsRemaining--
        if (root.secondsRemaining === 0) {
          root.setStayAwake(false)
          Quickshell.execDetached(["/usr/share/omarchy/bin/omarchy-notification-send",
            "Stay Awake", "Timed session ended — sleep is allowed again."])
        }
      } else {
        sessionTimer.stop()
      }
    }
  }

  // Re-read state shortly after an action so the icon/checkmark settle
  // immediately instead of waiting for the next poll.
  Timer {
    id: refreshTimer
    interval: 300
    repeat: false
    onTriggered: root.refreshState()
  }

  // `omarchy shell idle status` prints one JSON line. Parse it in onRead
  // (the pattern the idle service's own state probe uses); reading a
  // `text` property off the parser in onExited never sees the output.
  Process {
    id: statusProcess
    command: ["/usr/bin/omarchy", "shell", "idle", "status"]
    running: false
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var data = JSON.parse(String(line).trim())
          root.awake = !!data.stayAwake
        } catch (e) {
          // Ignore unparseable output.
        }
      }
    }
  }

  Component.onCompleted: {
    refreshState()
    pollTimer.start()
  }

  Timer {
    id: pollTimer
    interval: 3000
    repeat: true
    triggeredOnStart: false
    onTriggered: refreshState()
  }

  function close() {
    menuOpen = false
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.awake ? root.iconOn : root.iconOff
    active: root.awake
    tooltipText: root.secondsRemaining > 0
      ? "Stay awake: " + root.formatRemaining()
      : (root.awake ? "Stay awake is on — left-click for menu, right-click to turn off"
                    : "Stay awake is off — left-click for menu, right-click to stay awake")
    onPressed: function(btn) {
      if (btn === Qt.LeftButton) {
        root.menuOpen = !root.menuOpen
      } else if (btn === Qt.RightButton) {
        root.toggleStayAwake()
        root.menuOpen = false
      }
    }
  }

  PopupCard {
    id: menu
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.menuOpen
    triggerMode: "click"
    contentWidth: menu.fittedContentWidth(Math.max(button.width, Style.space(160)))
    contentHeight: menu.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: 0

      PopupMenuRow {
        text: "Stay Awake"
        checked: root.awake
        onTriggered: {
          root.toggleStayAwake()
          root.menuOpen = false
        }
      }

      Rectangle {
        height: Style.spacing.hairline
        width: parent.width
        color: Commons.Color.popups.border
      }

      PopupMenuRow {
        text: "For 1 hour"
        onTriggered: {
          root.startTimedSession(60)
          root.menuOpen = false
        }
      }

      PopupMenuRow {
        text: "For 2 hours"
        onTriggered: {
          root.startTimedSession(120)
          root.menuOpen = false
        }
      }

      PopupMenuRow {
        text: "For 4 hours"
        onTriggered: {
          root.startTimedSession(240)
          root.menuOpen = false
        }
      }
    }
  }
}
