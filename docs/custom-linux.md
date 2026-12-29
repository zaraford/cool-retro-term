# Custom Linux build

Tested on Ubuntu 22.04 x86-64 with Qt 6.10.0, GCC and GNU Make. Install Qt base, Quick/Declarative, 5 Compatibility, Shader Tools and Multimedia. Keep Qt installed because the executable and plugin use its shared libraries. With aqtinstall, the command is

    aqt install-qt linux desktop 6.10.0 linux_gcc_64 -O "$HOME/.local/Qt" -m qt5compat qtshadertools qtmultimedia

Build from the repository root after cloning the custom branch recursively. In an existing checkout, commit or stash any local submodule changes before updating.

    export PATH="$HOME/.local/Qt/6.10.0/gcc_64/bin:$PATH"
    git submodule sync --recursive
    git submodule update --init --recursive
    qmake6 -r CONFIG+=resources_big
    make -j3
    ./cool-retro-term

The two-pass Qt resource compiler reduces memory use for bundled fonts. Close all instances before replacing the installation. Back up any existing user launcher, then run ./scripts/install-local.sh. It installs under ~/.local and replaces the cool-retro-term.desktop entry. The desktop utilities come from desktop-file-utils.

## Windows and keys

The first window starts centered on the primary screen. Subsequent windows cascade. The last window closed supplies the next session's normal bounds and maximized state. Quit uses the active window. Wayland compositors control positioning.

Settings first opens over the requesting terminal. Its position, size and maximized state are saved separately from the terminal, even if you quit while Settings is open.

Press Ctrl+, to open Settings. In nostalgic mode Shift+right-click also opens Settings. The Shortcuts tab supports filtering, recording one combination per action, clearing and resetting. Esc cancels recording. Changes are saved immediately. Linux keeps Ctrl+Shift+W for closing a tab. Close Window and the six editing commands start unassigned. The desktop may intercept combinations such as Alt+grave before they reach the application.

Copy on Ctrl+C clears a nonempty selection after copying. Without a selection it sends the terminal interrupt byte. Paste on Ctrl+V takes precedence over quoted insert or Vim visual block mode. X11 matches the US and Ukrainian layouts by physical key position. Unassigned keys continue to the terminal. Enable PF/PA functions under Retro before assigning their keys.

Plain Backspace sends DEL (0x7f), leaving Ctrl+H available as a separate shell binding. Assign Ctrl+Backspace to Delete previous word to send Ctrl+W.

Editing assumes an Emacs-style shell keymap. Word movement sends Esc b/f. Word deletion sends Ctrl+W or Esc d. Delete to end sends Ctrl+K. Delete to start sends Ctrl+U for Bash. For a directly launched zsh it sends Ctrl+Space, Ctrl+A and Esc w to kill the region up to the cursor. Remote shells and applications can interpret these bytes differently.

Under Advanced, Scroll Speed determines the number of steps and Smooth Scrolling controls animation duration. Side-by-side detection is experimental and is meant for applications such as tmux and Vim.

## Checks

Run node --test for logic tests. Build tests/tests.pro, tests/shortcuts/shortcuts.pro and qmltermwidget/tests/smoothscroll/smoothscroll.pro with qmake6 and make in separate build directories. Run tst_retroterm with an audio output available, tst_shortcuts with X11 or xvfb-run, and tst_smoothscroll with QT_QPA_PLATFORM=offscreen.
