import QtQuick
import Quickshell

ShellRoot {
  id: test
  property bool retried: false

  CliCall {
    id: call
    timeoutMs: 150
    onFinished: function(code, output) {
      if (!test.retried) {
        if (code !== 124 || output !== "" || busy) {
          console.error("Unexpected timeout result", code, output, busy)
          Qt.exit(1)
          return
        }
        test.retried = true
        timeoutMs = 1000
        run(["/usr/bin/printf", "next call"])
      } else if (code !== 0 || output !== "next call" || busy) {
        console.error("Unexpected retry result", code, output, busy)
        Qt.exit(1)
      } else {
        console.log("PASS timeout waits for exit and accepts an immediate retry")
        Qt.quit()
      }
    }
  }

  Timer {
    interval: 350
    running: true
    onTriggered: {
      if (!call.busy || test.retried) {
        console.error("Process became available before it exited")
        Qt.exit(1)
      }
    }
  }

  Component.onCompleted: call.run(["/usr/bin/bash", "-c", "trap '' TERM; exec /usr/bin/sleep 10"])
}
