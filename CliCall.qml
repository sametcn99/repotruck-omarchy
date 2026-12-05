import QtQuick
import Quickshell.Io

Item {
  id: root

  property bool busy: false
  property int timeoutMs: 35000
  signal finished(int code, string output)

  function run(args) {
    if (busy || process.running) return
    busy = true
    process.command = args
    watchdog.restart()
    process.running = true
  }

  Timer {
    id: watchdog
    interval: root.timeoutMs
    onTriggered: {
      root.busy = false
      process.running = false
      root.finished(124, "")
    }
  }

  Process {
    id: process
    stdout: StdioCollector { id: result }
    onExited: function(code) {
      if (!root.busy) return
      watchdog.stop()
      root.busy = false
      root.finished(code, result.text)
    }
  }
}
