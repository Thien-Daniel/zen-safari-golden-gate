<p align="center">
  <img src="assets/banner.jpg" alt="Zen to Safari banner" width="420" />
</p>

<p align="center">
  <img src="assets/preview-full.png" alt="Zen Browser with Safari Golden Gate top bar and Start Page" />
</p>

# Zen Safari Golden Gate

A lightweight **macOS 27 Golden Gate Safari** top bar and Start Page theme for **Zen Browser** (1.28b+), designed to pair cleanly with **WacOS** traffic lights while keeping Zen's native vertical tabs intact by default.

## Features

- **Golden Gate Top Bar (`userChrome.css`)**
  - True circular `36×36px` capsule buttons (overrides Zen 1.28b's `corner-shape: superellipse`).
  - Paired Back / Forward pill (`< | >`) with subtle vertical divider.
  - Centered `max-width: 620px` URL pill with macOS blue focus ring and crisp rounded dropdown.
  - Hides native Windows `— □ ×` caption buttons and reserves left space (`92px`) in Compact Mode so WacOS traffic lights never overlap buttons.
  - Automatic Light & Dark mode palettes matching WacOS `Tema::Golden`.
- **Safari Start Page (`userContent.css`)**
  - Hides the duplicate Zen logo and middle search box so `Ctrl+T` stays focused on the top URL bar.
  - Rounded `68×68px` Favorites tiles, glass Recent Activity cards, and a neutral Golden Gate Customize pill.
- **Opt-in Horizontal Tabs Toggle**
  - Vertical tabs remain 100% untouched by default (`uc.safari.horizontal-tabs = false`).
  - Toggle to Safari-style horizontal pill tabs anytime via `about:config` or `toggle-tabs.ps1`.

## Install (Windows)

```powershell
git clone https://github.com/Thien-Daniel/zen-safari-golden-gate.git
cd zen-safari-golden-gate
.\install.ps1
```

To clean-install (remove old `user.js`, `userChrome.css`, `userContent.css`, and old backups, and reset `uc.safari.horizontal-tabs` to `false`):

```powershell
.\install.ps1 -Clean
```

To uninstall and restore your original CSS/prefs:

```powershell
.\install.ps1 -Uninstall
```

## Toggle Vertical ↔ Horizontal Tabs

- **In Zen:** open `about:config` → search `uc.safari.horizontal-tabs` → toggle `true` (horizontal) / `false` (vertical).
- **Or via script:**

```powershell
.\toggle-tabs.ps1                  # toggle
.\toggle-tabs.ps1 -Mode horizontal # Safari horizontal tabs
.\toggle-tabs.ps1 -Mode vertical   # Zen native vertical tabs
```

## License

MIT © 2026 [Thien-Daniel](https://github.com/Thien-Daniel)
