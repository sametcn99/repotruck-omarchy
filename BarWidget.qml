pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons as Commons
import qs.Ui as Ui
import "Model.js" as Model

Ui.BarWidget {
  id: root

  moduleName: "io.github.sametcn99.repotruck"
  implicitWidth: root.vertical ? root.barSize : Commons.Style.bar.iconSlot
  implicitHeight: root.vertical ? Commons.Style.bar.iconSlot : root.barSize

  readonly property string installUrl: "https://sametcn99.github.io/repotruck/#install"
  // The bar host exposes this flag starting with Omarchy 4.6.
  readonly property bool fullscreenBlocked: "underFullscreen" in root && root["underFullscreen"] === true
  property bool opened: false
  property bool browsing: false
  property bool showPath: false
  property string installation: "checking"
  readonly property bool selectionBlocked: installation === "savedUnusable" || installation === "resetFailed"
  property string executable: ""
  property string interpreter: ""
  property string executablePath: ""
  property string workspace: ""
  property string lastSync: ""
  property var repos: []
  property var pinned: []
  property bool pinsReady: false
  property string query: ""
  property string filter: "all"
  property string selectedKey: ""
  property string workspaceError: ""
  property string feedbackText: ""
  property string starState: "checking"
  property string starAccount: ""
  property string starError: ""
  readonly property var attention: repos.filter(Model.attention)
  readonly property var results: Model.matching(repos, pinned, filter, query)
  readonly property var currentRepo: results.find(repo => repo.key === selectedKey) || results[0] || null
  readonly property string localPath: Model.localPath(workspace, currentRepo)
  readonly property bool currentPinned: currentRepo !== null && pinned.includes(currentRepo.key.toLowerCase())
  readonly property bool busy: discovery.busy || statusCall.busy || pinCall.busy || starCall.busy
  readonly property string localeSync: lastSync
    ? new Date(lastSync).toLocaleString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat)
    : strings.t("never")

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  onFullscreenBlockedChanged: if (root.fullscreenBlocked) root.close()

  function slotOffset(extraSpace, alongBar) {
    if (!alongBar || root.fixedEdge === "center") return extraSpace / 2
    return root.fixedEdge === "end" ? extraSpace : 0
  }

  function cli(args) {
    const command = ["/usr/bin/env", "PATH=" + executablePath]
    if (interpreter) command.push(interpreter)
    return command.concat([executable], args)
  }

  function open() {
    if (opened || !bar || fullscreenBlocked) return
    browsing = false
    showPath = false
    feedbackText = ""
    opened = true
    refresh("")
  }

  function close() { opened = false }

  function refresh(launcherRequest) {
    if (busy) return
    installation = "checking"
    feedbackText = ""
    starState = "checking"
    starAccount = ""
    starError = ""
    const finder = decodeURIComponent(String(Qt.resolvedUrl("find-repotruck.sh")).replace(/^file:\/\//, ""))
    discovery.run(["/usr/bin/bash", finder, launcherRequest || ""])
  }

  function openDashboard(args) {
    Quickshell.execDetached(["omarchy-launch-tui", "--title=repotruck"].concat(cli(args)))
    close()
  }

  function openRepo(repo, target) {
    if (!repo || repo.missing || !workspace || launchCall.busy) return
    if (target === "editor") {
      const path = Model.localPath(workspace, repo)
      if (path) launchCall.run(["omarchy-launch-editor", path])
      return
    }
    launchCall.run(cli(["open", "--dir", workspace, "--", repo.key, target]))
  }

  function togglePin() {
    if (!currentRepo || pinCall.busy || !workspace || !pinsReady) return
    runPins(currentPinned ? "unpin" : "pin", currentRepo.key)
  }

  function runPins(action, key) {
    const args = ["profile", action, "--dir", workspace, "--json"]
    if (key) args.push("--", key)
    pinCall.run(cli(args))
  }

  function checkStar() {
    if (starCall.busy || !executable) return
    starState = "checking"
    starError = ""
    // repotruck shares its confirmed star status with the terminal dashboard.
    starCall.run(cli(["about", "star-status", "--json"]))
  }

  function giveStar() {
    if (starState !== "available" || starCall.busy || !starAccount) return
    starState = "submitting"
    starCall.run(cli(["about", "star", "--account", starAccount, "--json"]))
  }

  function repoState(repo) {
    if (repo.missing) return strings.t("missing")
    const notes = []
    if (repo.dirty) notes.push(strings.t("dirty"))
    if (repo.ahead > 0) notes.push(strings.t("ahead").arg(Commons.I18n.formatNumber(repo.ahead)))
    if (repo.behind > 0) notes.push(strings.t("behind").arg(Commons.I18n.formatNumber(repo.behind)))
    return notes.length ? notes.join(" · ") : strings.t("clean")
  }

  CliCall {
    id: discovery
    timeoutMs: 18000
    onFinished: function(code, output) {
      const parts = output.replace(/\n$/, "").split("\n")
      if (code !== 0 || parts.length !== 3 || !parts[0].startsWith("/") || !parts[2]) {
        switch (code) {
        case 1: root.installation = "missing"; break
        case 3: root.installation = "savedUnusable"; break
        case 4: root.installation = "resetFailed"; break
        default: root.installation = "unusable"; break
        }
        root.executable = ""
        return
      }
      root.executable = parts[0]
      root.interpreter = parts[1]
      root.executablePath = parts[2]
      root.installation = "ready"
      root.showPath = false
      root.workspaceError = ""
      statusCall.run(root.cli(["status", "--json"]))
      root.checkStar()
    }
  }

  CliCall {
    id: statusCall
    onFinished: function(code, output) {
      const data = Model.json(output)
      if (code !== 0 || !data || data.ok !== true || !Array.isArray(data.repos)
          || typeof data.root !== "string" || !data.root.startsWith("/")) {
        root.workspace = ""
        root.repos = []
        root.pinsReady = false
        root.workspaceError = data && typeof data.error === "string" ? data.error.slice(0, 320) : strings.t("workspaceError")
        return
      }
      root.workspace = data.root
      root.repos = Model.rows(data.repos)
      root.lastSync = typeof data.lastSync === "string" ? data.lastSync : ""
      root.pinsReady = false
      root.runPins("list", "")
    }
  }

  CliCall {
    id: pinCall
    onFinished: function(code, output) {
      const data = Model.json(output)
      if (code !== 0 || !data || data.ok !== true || !Array.isArray(data.pinned)) {
        root.feedbackText = strings.t("pinError")
        return
      }
      root.pinned = data.pinned.filter(key => typeof key === "string").map(key => key.toLowerCase())
      root.pinsReady = true
    }
  }

  CliCall {
    id: starCall
    onFinished: function(code, output) {
      const data = Model.json(output)
      if (code !== 0 || !data || data.ok !== true || typeof data.account !== "string"
          || !data.account || typeof data.starred !== "boolean") {
        root.starAccount = ""
        root.starState = data && (data.reason === "auth-required" || data.reason === "auth-expired")
          ? data.reason : (!data && code !== 124 ? "unsupported" : "error")
        root.starError = data && typeof data.error === "string" ? data.error.slice(0, 320) : ""
        return
      }
      root.starAccount = data.account
      root.starState = data.starred === true ? "starred" : "available"
    }
  }

  CliCall {
    id: launchCall
    timeoutMs: 8000
    onFinished: function(code, _) {
      if (code !== 0 && code !== 124) feedbackText = strings.t("launchError")
    }
  }

  Ui.WidgetButton {
    id: trigger

    width: Math.min(root.width, root.implicitWidth)
    height: Math.min(root.height, root.implicitHeight)
    x: root.slotOffset(root.width - width, !root.vertical)
    y: root.slotOffset(root.height - height, root.vertical)
    bar: root.bar
    keepSpace: true
    hasVisualContent: true
    labelVisible: false
    tooltipText: "repotruck"
    pressFeedbackButtons: Qt.LeftButton
    onPressed: function(button) {
      if (button !== Qt.LeftButton) return
      if (root.opened) root.close()
      else root.open()
    }

    TruckIcon {
      anchors.centerIn: parent
      width: Math.max(0, Math.min(trigger.width, trigger.height) - Commons.Style.space(5))
      height: width
      tint: trigger.foreground
      scale: trigger.pressScale
    }
  }

  Ui.KeyboardPanel {
    id: panel

    anchorItem: trigger
    owner: root
    bar: root.bar
    open: root.opened && root.bar !== null
    focusTarget: content
    contentWidth: fittedContentWidth(Commons.Style.space(424))
    contentHeight: fittedContentHeight(content.implicitHeight)

    ColumnLayout {
      id: content

      width: parent.width
      spacing: Commons.Style.space(8)
      Keys.onEscapePressed: root.close()

      RowLayout {
        Layout.fillWidth: true
        TruckIcon {
          Layout.preferredWidth: Commons.Style.space(26)
          Layout.preferredHeight: Layout.preferredWidth
          tint: Commons.Color.popups.text
        }
        ColumnLayout {
          Layout.fillWidth: true
          spacing: Commons.Style.space(2)
          Label {
            text: root.browsing ? strings.t("repos") : "repotruck"
            font.bold: true
            font.pixelSize: Commons.Style.font.subtitle
          }
          Label {
            Layout.fillWidth: true
            visible: root.installation === "ready"
            text: root.workspace || root.executable
            elide: Text.ElideMiddle
            font.pixelSize: Commons.Style.font.caption
          }
        }
        Action {
          visible: root.installation === "ready"
          enabled: !root.browsing ? !!root.workspace && !statusCall.busy : true
          text: root.browsing ? strings.t("back") : strings.t("repos")
          onClicked: {
            root.browsing = !root.browsing
            if (root.browsing) search.forceActiveFocus()
          }
        }
        Action {
          visible: root.installation === "ready" && !root.browsing
          enabled: !root.busy
          text: strings.t("refresh")
          onClicked: root.refresh("")
        }
      }

      Label {
        Layout.fillWidth: true
        visible: root.installation === "checking"
        text: strings.t("detecting")
      }

      ColumnLayout {
        Layout.fillWidth: true
        visible: root.installation === "missing" || root.installation === "unusable" || root.selectionBlocked
        spacing: Commons.Style.space(8)
        Label {
          Layout.fillWidth: true
          text: strings.t(root.installation === "missing" ? "notInstalled" : root.installation)
          font.bold: true
          wrapMode: Text.Wrap
        }
        Label {
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: strings.t(root.selectionBlocked ? "savedLauncherHelp" : "installHelp")
        }
        RowLayout {
          Action {
            visible: !root.selectionBlocked
            text: strings.t("install")
            onClicked: Qt.openUrlExternally(root.installUrl)
          }
          Action {
            text: strings.t("refresh")
            onClicked: root.refresh("")
          }
          Action {
            visible: root.selectionBlocked
            text: strings.t("resetLauncher")
            onClicked: root.refresh("--reset")
          }
        }
      }

      Action {
        visible: root.installation !== "checking" && !root.browsing
        enabled: !root.busy
        text: strings.t("choose")
        onClicked: {
          root.showPath = !root.showPath
          if (root.showPath) customPath.forceActiveFocus()
        }
      }
      RowLayout {
        Layout.fillWidth: true
        visible: root.showPath
        Field {
          id: customPath
          Layout.fillWidth: true
          placeholderText: "/opt/repotruck/repotruck"
          maximumLength: 4096
          onAccepted: if (text.trim().startsWith("/")) root.refresh(text.trim())
        }
        Action {
          text: strings.t("verifyPath")
          enabled: !root.busy && customPath.text.trim().startsWith("/")
          onClicked: root.refresh(customPath.text.trim())
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        visible: root.installation === "ready" && !root.browsing
        spacing: Commons.Style.space(9)

        Label {
          Layout.fillWidth: true
          visible: statusCall.busy || root.workspaceError !== ""
          wrapMode: Text.Wrap
          text: statusCall.busy ? strings.t("loading") : root.workspaceError
        }
        RowLayout {
          Layout.fillWidth: true
          visible: !!root.workspace && !statusCall.busy
          Repeater {
            model: [
              { title: strings.t("tracked"), count: root.repos.length },
              { title: strings.t("dirty"), count: root.repos.filter(repo => repo.dirty).length },
              { title: strings.t("attention"), count: root.attention.length }
            ]
            delegate: ColumnLayout {
              id: metric
              required property var modelData
              Layout.fillWidth: true
              spacing: Commons.Style.space(2)
              Label {
                text: Commons.I18n.formatNumber(metric.modelData.count)
                font.bold: true
                font.pixelSize: Commons.Style.font.subtitle
              }
              Label {
                Layout.fillWidth: true
                text: metric.modelData.title
                elide: Text.ElideRight
                font.pixelSize: Commons.Style.font.caption
              }
            }
          }
        }
        Repeater {
          model: !statusCall.busy ? root.attention.slice(0, 3) : []
          delegate: RowLayout {
            id: alertRow
            required property var modelData
            Layout.fillWidth: true
            Action {
              Layout.fillWidth: true
              text: alertRow.modelData.key
              onClicked: {
                root.selectedKey = alertRow.modelData.key
                root.query = ""
                root.filter = "attention"
                root.browsing = true
                search.forceActiveFocus()
              }
            }
            Label {
              Layout.maximumWidth: Math.floor(content.width * 0.44)
              elide: Text.ElideRight
              text: root.repoState(alertRow.modelData)
              font.pixelSize: Commons.Style.font.caption
            }
          }
        }
        RowLayout {
          Layout.fillWidth: true
          Label {
            Layout.fillWidth: true
            visible: !!root.workspace
            text: strings.t("lastSync").arg(root.localeSync)
            wrapMode: Text.Wrap
            font.pixelSize: Commons.Style.font.caption
          }
          Action {
            text: strings.t("dashboard")
            onClicked: root.openDashboard([])
          }
        }

        Rectangle {
          Layout.fillWidth: true
          visible: githubRow.visible
          implicitHeight: 1
          color: Commons.Style.normalBorderFor(Commons.Color.popups.text, Commons.Color.accent)
        }
        RowLayout {
          id: githubRow

          Layout.fillWidth: true
          visible: root.starState !== "checking" && root.starState !== "starred"
          Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Commons.Style.font.caption
            text: !githubRow.visible ? ""
                : root.starState === "submitting" ? strings.t("starSubmitting")
                : root.starState === "unsupported" ? strings.t("starUnsupported")
                : root.starState === "auth-required" ? strings.t("starAuthRequired")
                : root.starState === "auth-expired" ? strings.t("starAuthExpired")
                : root.starState === "error" ? (root.starError || strings.t("starError"))
                : strings.t("starFor").arg(root.starAccount)
          }
          Action {
            visible: root.starState === "available"
            text: strings.t("star")
            onClicked: root.giveStar()
          }
          Action {
            visible: root.starState === "auth-required"
            text: strings.t("signIn")
            onClicked: root.openDashboard(["auth", "login"])
          }
          Action {
            visible: root.starState === "error" || root.starState === "auth-expired"
            text: strings.t("retry")
            onClicked: root.checkStar()
          }
          Action {
            visible: root.starState === "unsupported"
            text: strings.t("update")
            onClicked: Qt.openUrlExternally(root.installUrl)
          }
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        visible: root.installation === "ready" && root.browsing
        spacing: Commons.Style.space(7)

        Field {
          id: search
          Layout.fillWidth: true
          text: root.query
          onTextEdited: root.query = text
          placeholderText: strings.t("search")
          maximumLength: 256
          Keys.onDownPressed: if (list.count) list.forceActiveFocus()
        }
        RowLayout {
          Repeater {
            model: ["all", "pinned", "attention"]
            delegate: Action {
              id: filterButton
              required property string modelData
              text: strings.t(modelData)
              selected: root.filter === modelData
              enabled: modelData !== "pinned" || root.pinsReady
              onClicked: root.filter = modelData
            }
          }
        }
        Label {
          Layout.fillWidth: true
          visible: list.count === 0
          text: strings.t("empty")
        }
        ListView {
          id: list
          Layout.fillWidth: true
          Layout.preferredHeight: Math.min(count, 6) * Commons.Style.space(32)
          visible: count > 0
          clip: true
          keyNavigationEnabled: true
          activeFocusOnTab: true
          model: root.results
          onCurrentItemChanged: if (activeFocus && currentIndex >= 0 && currentIndex < root.results.length)
            root.selectedKey = root.results[currentIndex].key
          onActiveFocusChanged: if (activeFocus && currentIndex >= 0 && currentIndex < root.results.length)
            root.selectedKey = root.results[currentIndex].key
          Keys.onReturnPressed: root.openRepo(root.currentRepo, "file-manager")

          delegate: RowLayout {
            id: repoRow
            required property int index
            required property var modelData
            width: list.width
            height: Commons.Style.space(32)

            function selectRepo() {
              list.currentIndex = index
              root.selectedKey = modelData.key
            }

            Action {
              Layout.fillWidth: true
              selected: root.currentRepo !== null && root.currentRepo.key === repoRow.modelData.key
              text: repoRow.modelData.key
              onClicked: repoRow.selectRepo()
            }
            Label {
              Layout.maximumWidth: Math.floor(list.width * 0.25)
              elide: Text.ElideRight
              text: root.repoState(repoRow.modelData)
              font.pixelSize: Commons.Style.font.caption
              TapHandler { onTapped: repoRow.selectRepo() }
            }
          }
        }
        RowLayout {
          Layout.fillWidth: true
          visible: root.currentRepo !== null
          Label {
            Layout.fillWidth: true
            elide: Text.ElideMiddle
            text: root.localPath || (root.currentRepo ? root.currentRepo.key : "")
            font.pixelSize: Commons.Style.font.caption
          }
          Action {
            enabled: root.pinsReady && !pinCall.busy
            text: strings.t(root.currentPinned ? "unpin" : "pin")
            onClicked: root.togglePin()
          }
        }
        Flow {
          Layout.fillWidth: true
          visible: root.currentRepo !== null
          spacing: Commons.Style.space(3)
          Action {
            enabled: root.currentRepo !== null && !root.currentRepo.missing && !launchCall.busy
            text: strings.t("folder")
            onClicked: root.openRepo(root.currentRepo, "file-manager")
          }
          Action {
            enabled: root.currentRepo !== null && !root.currentRepo.missing && !launchCall.busy
            text: strings.t("terminal")
            onClicked: root.openRepo(root.currentRepo, "terminal")
          }
          Action {
            enabled: root.currentRepo !== null && !root.currentRepo.missing && !!root.localPath && !launchCall.busy
            text: strings.t("editor")
            onClicked: root.openRepo(root.currentRepo, "editor")
          }
          Action {
            enabled: !!root.localPath
            text: strings.t("copy")
            onClicked: {
              Quickshell.execDetached(["wl-copy", "--", root.localPath])
              root.feedbackText = strings.t("copied")
            }
          }
        }
      }
      Label {
        Layout.fillWidth: true
        visible: root.feedbackText !== ""
        text: root.feedbackText
        wrapMode: Text.Wrap
        font.pixelSize: Commons.Style.font.caption
      }
    }
  }
}
