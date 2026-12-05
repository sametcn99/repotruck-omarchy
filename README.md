# repotruck for Omarchy

Open a compact [repotruck](https://github.com/sametcn99/repotruck) dashboard from your Omarchy bar. Check workspace status, search tracked repositories, open them in your file manager, editor or terminal, and pin the ones you use most.

## Screenshots

Captured from the Omarchy widget using a demo workspace and a mock GitHub account.

### Workspace overview

![repotruck overview with eight tracked repositories, Git status, and the Star on GitHub action](assets/screenshots/overview.png)

### Local repositories

![Local repository search for studio, with folder, terminal, editor, and copy-path actions](assets/screenshots/local-repositories.png)

## Install the widget

```bash
omarchy plugin add https://github.com/sametcn99/repotruck-omarchy.git --enable
```

The widget targets Omarchy 4.5 and newer and was tested on Omarchy 4.6. It uses Bash and GNU coreutils for detection and `wl-copy` (from `wl-clipboard`) for path copying. For repository actions, install repotruck using any method in the [repotruck installation guide](https://sametcn99.github.io/repotruck/#install). The widget looks in the desktop session's PATH and common Linux installation locations. If you use a custom executable or launcher, enter its absolute path in the popup. The same popup links to the installation guide when repotruck cannot be found.

## Use the widget

Click the truck in the bar. **Local repositories** opens a searchable list for the configured default workspace. Click **Open folder** to reveal a repository in the file manager, or select its name to see the editor, terminal, copy and pin actions. **Open dashboard** opens repotruck's full terminal interface, including sync.

On versions of repotruck that provide `about star-status`, the widget checks the main repository using repotruck's existing GitHub session when the summary opens. **Star on GitHub** appears for an account that hasn't starred the project. The local workspace stays usable on older CLI versions. Path and alias search and the editor and copy actions require a CLI version that includes them in `status --json`.

## Remove the widget

```bash
omarchy plugin remove io.github.sametcn99.repotruck
```

[MIT License](LICENSE)
