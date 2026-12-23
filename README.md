<div align="center">

<img src="assets/logo.png" alt="凪 nagi logo" width="120">

<br><br>

<img src="assets/banner.svg" alt="nagi" width="100%">

<br>

<img src="https://readme-typing-svg.demolab.com?font=JetBrains+Mono&weight=500&size=20&duration=2600&pause=1400&color=A2C9FD&center=true&vCenter=true&width=560&lines=%E2%9D%AF+%E5%87%AA+eleventh+form%3A+Dead+Calm;%E2%9D%AF+Arch+%C2%B7+CachyOS+%C2%B7+COSMIC;%E2%9D%AF+no+ripples%2C+no+noise;%E2%9D%AF+a+desktop+that+stays+out+of+your+way" alt="tagline">

<br><br>

<img alt="Desktop: COSMIC" src="https://img.shields.io/badge/desktop-COSMIC-a2c9fd?style=for-the-badge&labelColor=0a131d&color=a2c9fd">
<img alt="Base: Arch and CachyOS" src="https://img.shields.io/badge/base-Arch_%2B_CachyOS-bbc7db?style=for-the-badge&labelColor=0a131d&color=bbc7db">
<img alt="Shell: zsh" src="https://img.shields.io/badge/shell-zsh-f0b08a?style=for-the-badge&labelColor=0a131d&color=f0b08a">
<a href="https://github.com/nagi-hq/nagi/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/nagi-hq/nagi?style=for-the-badge&labelColor=0a131d&color=9fd3b0"></a>
<a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-d6bee4?style=for-the-badge&labelColor=0a131d&color=d6bee4"></a>

<br><br>

<img src="assets/rice.png" alt="Desktop with terminal" width="92%">

<br><br>

<img src="assets/desktop.png" alt="Desktop with the dash" width="92%">

<br><br>

<details>
<summary>&nbsp;📸 <b>More screenshots</b></summary>
<br>

<img src="assets/apps.png" alt="Apps" width="92%">
<br><br>
<img src="assets/launcher.png" alt="Launcher" width="92%">
<br><br>
<img src="assets/overview.png" alt="Overview" width="92%">

</details>

</div>

<img src="assets/haori.svg" alt="" width="100%">

<br>

<div align="center">
<img src="assets/giyu-chibi.png" alt="Chibi Giyu eating noodles" width="180">
<p><i>For the record, Giyu is <b>not</b> hated. He just never explains anything.<br>
This README explains things for him.</i></p>
</div>

<br>

## 壱ノ型 · At a glance
<sub>水面斬り · Water Surface Slash</sub>

<div align="center">

<img src="assets/glance.svg" alt="os: Arch Linux + CachyOS repos · desktop: COSMIC · theme: Nagi · shell: zsh + starship · terminal: COSMIC Terminal · login: cosmic-greeter · boot: Limine · snapshots: Snapper · gpu: chwd · packages: paru + chaotic-aur" width="100%">

</div>

<br>

## 弐ノ型 · Install
<sub>水車 · Water Wheel</sub>

**1. Base system.** Boot the Arch ISO and run archinstall with nagi's preset (Limine, Minimal profile, PipeWire, NetworkManager, zram, multilib, `git`):

```sh
archinstall --config https://raw.githubusercontent.com/nagi-hq/nagi/main/archinstall.json
```

You still pick the disk (**btrfs**, default subvolumes, **Snapper** snapshots), user and password. The preset's timezone and keyboard are for India, so change them in the menu if that's not you.

**2. nagi.** Reboot, log in on the TTY, then:

```sh
curl -fsSL https://raw.githubusercontent.com/nagi-hq/nagi/main/setup.sh | bash
```

It clones nagi to `~/nagi` and opens the setup menu. Every row shows its current value; open one to change it, then **Start installation**:

```
  1. Apps                │ 18 selected
  2. Kernel              │ CachyOS + LTS
  3. Parallel downloads  │ 5
  4. Cloudflare WARP     │ no
  5. Start installation
```

| Row | Choices |
|---|---|
| Apps | Checklists per category: browsers, chat, development, media, office, creative, utilities. My apps start ticked; untick them or add others: Firefox, Zen, Vivaldi, LibreWolf, Chromium, Vesktop, Telegram, LibreOffice, Obsidian, GIMP, Krita… |
| Kernel | CachyOS + LTS (CachyOS boots by default), CachyOS only, or Stock: the kernel archinstall set up |
| Parallel downloads | How many packages pacman fetches at once |

Graphics drivers aren't a menu row: CachyOS's `chwd` detects your GPUs and installs the right ones, the same way the CachyOS installer does. You get a summary before anything installs. To skip the menu and take the defaults, add `-s -- --all` after `bash`. To see what a setup would install without installing anything, run `./install.sh --dry-run` from `~/nagi`.

CachyOS's repo script runs early on and may ask you to confirm; it picks the repos built for your CPU.

**3. Reboot.** cosmic-greeter greets you, and on login COSMIC is already in the Nagi theme with Giyu on the wallpaper. Everything the installer printed is in `~/nagi-install.log`.

<br>

## 参ノ型 · Keybindings
<sub>流流舞い · Flowing Dance</sub>

COSMIC tiles or floats windows, your pick per workspace. `Super` is the Windows key. These are COSMIC's defaults, which nagi keeps.

| Keys | Does |
|---|---|
| `Super` | App launcher |
| `Super` `T` | Terminal |
| `Super` `Q` | Close window |
| `Super` `A` | App library |
| `Super` `W` | Workspaces overview |
| `Super` `Y` | Toggle tiling on this workspace |
| `Super` `M` · `Super` `F11` | Maximize · fullscreen |
| `Super` arrows | Move focus |
| `Super` `Shift` arrows | Move the window |
| `Super` `1`…`9` | Go to workspace |
| `Super` `Esc` | Lock |
| `Print` | Screenshot |

The full list, and where to change any of it, is in **Settings → Keyboard → Keyboard shortcuts**.

<br>

## 肆ノ型 · Commands
<sub>打ち潮 · Striking Tide</sub>

| Command | Does |
|---|---|
| `upd` (or `update`) | Update the system: packages, AUR, Flatpaks, Rust and firmware |
| `nagi-update` | Update nagi itself ([details](#漆ノ型--updating)) |
| `mirrors` | Rank Arch mirrors by speed and save them (backs up the old list) |
| `cleanup` | Remove orphaned packages |
| `limup` | Rebuild the Limine boot menu |

<br>

## 伍ノ型 · Shell
<sub>干天の慈雨 · Blessed Rain After the Drought</sub>

zsh, set up the way you'd want it on day one:

- **starship** prompt: floating pills for the folder, git branch and command time, ending in a 凪 that turns red when a command fails
- **zoxide** behind `cd`: `cd nagi` jumps there from anywhere once you've been there
- **fzf**: `Ctrl` `R` searches history, `Ctrl` `T` finds files, `Alt` `C` jumps into a folder
- **eza** for `ls`, `la`, `lt`, **bat** for `cat`, **mise** for per-project tool versions
- **yazi** for files: `y` opens it, and quitting leaves you in the folder you were looking at
- **lazygit** for Git: `lg` shows changes, commits and pushes from one screen
- **As you type**: commands are colored, and the rest is suggested from your history (`→` accepts it). `Tab` opens a searchable list, `↑` finds what you've already started typing
- `Esc` `Esc` puts `sudo` in front, `!!` repeats the last command, and pacman has shortcuts: `install`, `remove`, `search`, `pget`
- **fastfetch** on every new terminal, in the same ice blue

Anything machine-specific goes in `~/.config/zsh/user.zsh`. It loads last and nagi never touches it.

<br>

## 陸ノ型 · Wallpapers & colors
<sub>ねじれ渦 · Whirlpool</sub>

<div align="center">
<img src="wallpapers/giyu.jpeg" alt="Giyu in falling snow" width="49%">
<img src="wallpapers/giyu2.jpeg" alt="Giyu in shadow" width="49%">
</div>

The whole desktop is tuned to the snow one. Nagi is a COSMIC theme pulled from it: navy from the night sky, ice blue `#a2c9fd` from the snow light, scarf red for errors. It's frosted, with round corners, and COSMIC also applies it to GTK apps. COSMIC Terminal gets a matching color scheme.

Both live in `themes/cosmic/`. Import `Nagi.ron` in **Settings → Desktop → Appearance**, and `nagi-term.ron` in COSMIC Terminal's settings, if you ever want them back after a change. VS Code and Antigravity get the matching Nagi theme from their extension stores (the installer does this). Zed gets Nagi and Nagi Asa in `~/.config/zed/themes`; pick one with `theme selector: toggle`.

The colors come from **[nagi-theme](https://github.com/nagi-hq/nagi-theme)**, the standalone Nagi color scheme with ports for other apps.

<br>

## 漆ノ型 · Updating
<sub>雫波紋突き · Drop Ripple Thrust</sub>

One change, pushed once, ripples out to every machine running nagi. Two separate updates, two commands:

| Command | Updates |
|---|---|
| `upd` | The system: packages, AUR, Flatpaks, Rust and firmware |
| `nagi-update` | nagi itself: pulls this repo, installs packages new to the lists, re-applies configs, scripts and wallpapers. It never upgrades what's already installed, and it lists any configs you changed locally before overwriting them |

Changed something on your machine and want it in the repo? Save it, then push:

```sh
cd ~/nagi
./install.sh save
git diff
git add -A && git commit -m "update" && git push
```

<br>

## 捌ノ型 · How it works
<sub>滝壷 · Waterfall Basin</sub>

<details>
<summary>&nbsp;🛠️ <b>What <code>install.sh</code> does</b></summary>
<br>

1. Opens the setup menu (apps, kernel, downloads, WARP), then logs everything to `~/nagi-install.log`
2. Tweaks pacman (Color, ILoveCandy, VerbosePkgLists, no download timeout, your number of parallel downloads) and builds AUR packages on all CPU cores
3. Adds chaotic-aur, the CachyOS repos (via CachyOS's own script) and multilib
4. Installs the desktop and the apps you picked from `packages/`, then runs `chwd` for your GPU drivers
5. Makes zsh your login shell
6. Sets up Snapper and snap-pac, so every update is snapshotted
7. Copies dotfiles, COSMIC settings, wallpapers, scripts and system configs into place
8. Hands booting to limine-mkinitcpio-hook and limine-snapper-sync, so every kernel and snapshot is in the Limine menu
9. Enables services, cosmic-greeter included

It asks for your sudo password only once, and it's safe to run again.

</details>

<details>
<summary>&nbsp;🗂️ <b>Repo layout</b></summary>
<br>

```
nagi/
├── setup.sh              curl one-liner: clones to ~/nagi, runs install.sh
├── install.sh            install · `save` copies this machine into the repo · `update` applies the repo
├── archinstall.json      the base-system preset
├── packages/             pacman.txt, aur.txt, apps.txt (the installer's app menu)
├── dotfiles/
│   ├── shell/            zsh, starship, fastfetch, bat, eza, yazi, lazygit
│   ├── desktop/          Qt on Wayland, fontconfig
│   ├── cosmic/           COSMIC settings: theme, panel, dock, shortcuts, fonts, terminal
│   └── apps/             Neovim, btop, Zed, micro, opencode, default apps, browser flags, npm, Bluetooth audio
├── themes/               Nagi theme files from nagi-theme: cosmic/ (desktop + terminal)
├── system/               /etc configs: zram, snapper
├── hardware/omen-8bcd/   HP OMEN 16 fix (applied only on that board)
├── scripts/              upd, nagi-update
├── lib/                  shared by the scripts: menus, dotfiles, editor theme
├── dev/                  CI tests, and sync-theme to pull in nagi-theme
├── wallpapers/           Giyu, in a couple of moods
└── assets/               screenshots and README art
```

</details>

<details>
<summary>&nbsp;🧪 <b>Tests</b></summary>
<br>

Every push runs ShellCheck, `dev/test-editor-theme` and `dev/check-packages`, which fails if any package nagi can install is missing from the Arch and CachyOS repos and the AUR.

</details>

> [!NOTE]
> `hardware/omen-8bcd/` is for my laptop, an HP OMEN 16 (board 8BCD), and is skipped on everything else. It adds a sleep fix for the RTX 4050. COSMIC handles the hybrid GPUs itself: right-click an app and pick **Launch using discrete graphics** for the NVIDIA one.

<br>

## 玖ノ型 · Make it yours
<sub>水流飛沫・乱 · Splashing Water Flow, Turbulent</sub>

nagi is my setup, but it adapts. Fork it, clone your fork to `~/nagi`, and change what you like:

| To change | Do this |
|---|---|
| Apps in the installer menu | Edit `packages/apps.txt`: one `Category\|Label\|packages` line per app |
| Your packages | Edit the lists in `packages/`. `./install.sh save` tells you what's installed but not listed |
| Configs | Change them live, then `./install.sh save` copies them into `dotfiles/` |
| Wallpapers | Drop images into `wallpapers/`, set one in COSMIC, then `./install.sh save` |
| Theme | Change it in **Settings → Desktop → Appearance**, then `./install.sh save`. Palette changes belong in [nagi-theme](https://github.com/nagi-hq/nagi-theme); pull them in with `dev/sync-theme` |

Check with `git diff`, commit and push. Every machine running your fork picks it up with `nagi-update`.

<br>

## 拾ノ型 · Credits
<sub>生生流転 · Constant Flux</sub>

nagi stands on other people's work:

- [COSMIC](https://system76.com/cosmic): the desktop, by System76
- [CachyOS](https://cachyos.org): optimized repos, kernels, `chwd` and the Limine snapshot tools
- [archinstall](https://github.com/archlinux/archinstall) and [Chaotic-AUR](https://aur.chaotic.cx)
- [gum](https://github.com/charmbracelet/gum): the installer menus
- [starship](https://starship.rs), [zoxide](https://github.com/ajeetdsouza/zoxide), [fzf](https://github.com/junegunn/fzf) and [fastfetch](https://github.com/fastfetch-cli/fastfetch)
- [yazi plugins](https://github.com/yazi-rs/plugins): `git` and `full-border`, shipped as they are (MIT)
- [ryoku](https://github.com/ryoku-dev/ryoku): nagi's shell, prompt and fastfetch setups are modeled on ryoku's (written fresh, not copied)
- Giyu Tomioka is from *Demon Slayer* by Koyoharu Gotouge. The wallpapers are fan art; all credit to their artists

<br>

<img src="assets/haori.svg" alt="" width="100%">

<br>

## 拾壱ノ型 · 凪
<sub>Dead Calm · the form that isn't in the textbook</sub>

Water Breathing has ten forms. Giyu created an eleventh that no one ever taught him: **凪 (nagi)**, *Dead Calm*. Anything that enters his reach simply stops, and the water never ripples.

nagi aims for the same: a desktop that stays out of your way.

<br>

<div align="center">
<img src="assets/dead-calm.gif" alt="dead calm (凪)" width="480">
</div>

<br>

## 📜 License

[MIT](LICENSE) for my scripts and configs. The yazi plugins and the Neovim setup keep their own (also MIT).

<br>

<img src="assets/footer.svg" alt="" width="100%">
