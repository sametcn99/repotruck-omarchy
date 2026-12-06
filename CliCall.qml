import QtQuick
import Quickshell.Io

Item {
  id: root

  property bool busy: false
  property bool timedOut: false
  property int timeoutMs: 35000
  signal finished(int code, string output)

  function run(args) {
    if (busy || process.running) return
    busy = true
    timedOut = false
    process.command = args
    watchdog.restart()
    process.running = true
  }

  function finish(code, output) {
    watchdog.stop()
    killTimer.stop()
    busy = false
    finished(code, output)
  }

  Timer {
    id: watchdog
    interval: root.timeoutMs
    onTriggered: {
      root.timedOut = true
      if (!process.running) {
        root.finish(124, "")
        return
      }
      killTimer.restart()
      process.signal(15)
    }
  }

  Timer {
    id: killTimer
    interval: 1000
    onTriggered: process.signal(9)
  }

  Process {
    id: process
    stdout: StdioCollector { id: result }
    onExited: function(code) {
      if (!root.busy) return
      root.finish(root.timedOut ? 124 : code, root.timedOut ? "" : result.text)
    }
  }
}
