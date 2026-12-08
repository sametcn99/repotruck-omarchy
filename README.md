# repotruck for Omarchy

Open a compact [repotruck](https://github.com/sametcn99/repotruck) dashboard from your Omarchy bar. Check workspace status, search tracked repositories, open them in your file manager, editor or terminal, and pin the ones you use most.

## Workspace panel

Captured from the Omarchy widget using a demo workspace and a mock GitHub account.

![repotruck workspace panel with Git status, repository search, filters, and repository actions](assets/screenshots/overview.png)

## Dependencies

- Omarchy 4.5 or newer with its bundled shell, Bash and GNU coreutils.
- [repotruck](https://sametcn99.github.io/repotruck/#install) with a configured default workspace for the dashboard and repository actions. The widget works with any installation method that provides a working `repotruck` launcher. Script-based installations need the runtime required by that launcher.
- `wl-copy` from `wl-clipboard` for **Copy path**.
- A GitHub session configured in repotruck for **Star on GitHub**.

## Install the widget

```bash
omarchy plugin add https://github.com/sametcn99/repotruck-omarchy.git --enable
```

The widget looks for repotruck in the desktop session's PATH and common Linux installation locations. If repotruck cannot be found, the popup links to the installation guide. To use a custom launcher, choose **Choose executable path**, enter its absolute path, and select **Verify path**. Successful verification saves that path under `${XDG_CONFIG_HOME:-$HOME/.config}/repotruck-omarchy/executable`.

Once a custom launcher is saved, the widget uses that path for discovery and repotruck actions. If the saved launcher fails verification, the popup shows the error. Choose another path and verify it, or select **Use automatic discovery** to clear the saved choice and search again.

If a JavaScript launcher needs the Bun fallback, install Bun in the desktop session's PATH or one of its standard installation locations.

## Use the widget

Click the truck in the bar to see workspace status, repository search, and filters in one panel. The panel starts on **Needs attention** when any repo needs attention, **Pinned** when there are pinned repos, or **All** when both groups are empty.

Paste a GitHub or configured GitHub Enterprise repository URL into search. If the workspace has no local checkout, click **Clone** to run `repotruck clone` in a terminal.

Select a repository and click **Open with…** or press Enter while the list has focus. Omarchy opens a terminal where `repotruck open` lists available apps. Type an app name, such as `file-manager`, and press Enter to launch it. Press Enter on a blank line to cancel. You can also copy the repository's path or pin it. **Open dashboard** opens repotruck's full terminal interface, including sync. Press Escape to close the popup.

The widget uses repotruck's current GitHub session and shows **Star on GitHub** for an account that hasn't starred the project. When repotruck has saved a confirmed star for that session, the widget uses the same local record as the terminal dashboard and keeps the star row hidden. The local workspace stays usable on CLI versions without `about star-status`. Path and alias search and **Copy path** require a CLI version that includes the relevant fields in `status --json`.

The widget runs inside Omarchy's shell and delegates workspace and GitHub operations to the local repotruck CLI. Opening or refreshing the popup checks star status through repotruck. It adds the star only when you choose **Star on GitHub**.

## Remove the widget

```bash
omarchy plugin remove io.github.sametcn99.repotruck
```

If you saved a custom launcher, remove the executable-path file above to clear that preference. The workspace and repotruck installation are managed separately.

[MIT License](LICENSE)
