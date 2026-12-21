<p align="center">
  <img src="docs/images/nightshift.png" width="100%" alt="Nightshift for Devin (Next) — You sleep. They ship. A mint crescent rises over a dithered mountain lake.">
</p>

<p align="center">
  <strong>A dark theme for Devin (Next), with five bots and one very sleepy otter.</strong>
</p>

<p align="center">
  <a href="#installation">Install Nightshift</a> &nbsp; · &nbsp;
  <a href="#nightshift-live">Nightshift Live for Mac</a> &nbsp; · &nbsp;
  <a href="https://github.com/Adolanium/devin-nightshift/releases/tag/v0.1.0">Release 0.1.0</a>
</p>

[![Agents Home with the crew above the composer, a dither pattern around the edges and a crescent over the Sessions sidebar](docs/images/01-Agents-Home.png)](docs/images/01-Agents-Home.png)

The last light in the office is the blue bot’s visor. On Agents Home, a field of tiny mint dots drifts around the crew. Move your pointer and the whole field changes course. Open a conversation and the pattern retreats to the margins.

## Meet the night shift

<p align="center">
  <a href="docs/images/02-Pet-the-Otter.png"><img src="docs/images/02-Pet-the-Otter.png" width="39%" alt="Hovering over the sleeping otter reveals a tiny pink heart."></a>
  <a href="docs/images/03-Wake-the-Crew.png"><img src="docs/images/03-Wake-the-Crew.png" width="57%" alt="The otter wakes up, the blue bot gets heart eyes and its four friends react."></a>
</p>

With **Nightshift Live** running, hover over the otter’s head to see a tiny heart. Click to wake it. Each bot has its own expression. Give it a second and everyone settles back in.

The entries under **Your Bots** still open your real conversations. The previews in these screenshots are fictional.

## Installation

**For a still background**, [download Nightshift Still](https://github.com/Adolanium/devin-nightshift/releases/download/v0.1.0/Nightshift-Still.png). The dots are already drawn in. This works on its own.

**For the interactive version on macOS**, [download Nightshift Agents](https://github.com/Adolanium/devin-nightshift/releases/download/v0.1.0/Nightshift-Agents.png) instead. It leaves the sky clear for [Nightshift Live](#nightshift-live) to draw the dots.

1. In **Agents Home**, right-click an empty area and choose **Background → Customize → Upload image**. Some versions show **Change background…** first.
2. Upload the PNG you chose. Devin stores it as a personal background and it may follow your account.
3. Center it at **1×** zoom. Set the filter to **None**, turn shuffle off and keep dimming low.

### Match the workbench

In IDE mode, run **Extensions: Install from VSIX…** in the Command Palette and select a downloaded package. Open **Color Theme** to choose the palette.

| Download | What you get |
| --- | --- |
| [Nightshift After Hours](https://github.com/Adolanium/devin-nightshift/releases/download/v0.1.0/Nightshift-After-Hours.vsix) | The charcoal palette shown above. Mint focus indicators, cobalt actions and neutral menus. |
| [Nightshift Dither](https://github.com/Adolanium/devin-nightshift/releases/download/v0.1.0/Nightshift-Dither.vsix) | A midnight-blue alternative with the optional **Nightshift Grid** pixel icons. |

The two VSIX packages contain only theme data and icons. You can use **File Icon Theme → Nightshift Grid** with either palette if Dither is installed. Devin controls some surfaces directly, including parts of the title bar, composer and chat bubbles.

## Nightshift Live

Live is a separate macOS menu bar app. It adds the moving dither, the moonlit sidebar and the six clickable characters. Version 0.1.0 builds locally with the Swift compiler from Xcode Command Line Tools.

With **Nightshift Agents** selected and Home visible, run these commands in Terminal.

```sh
git clone --branch v0.1.0 --depth 1 https://github.com/Adolanium/devin-nightshift.git
cd devin-nightshift
sh live/build.sh
open "Nightshift Live.app"
```

Look for the **eyes** in the menu bar. You can move the built app to Applications and reopen it whenever you like.

| In the eyes menu | What it does |
| --- | --- |
| **Wake the crew** | Plays all six reactions in sequence. |
| **Stronger dither** | Increases contrast and motion across the sky. |
| **Sidebar and chat artwork** | Toggles the mountains, lake and chat margins. |
| **Pause reactions** | Hides the live layer and leaves the wallpaper in place. |

Live follows macOS **Reduce Motion**. The field holds still and clicks give brief, static expressions.

<details>
<summary><strong>If the artwork drifts or the crew stops responding</strong></summary>

Open Home, bring Devin to the front and choose **Enable on current Home** from the eyes menu. Use **Compact sidebar (hidden)** when the Sessions column is collapsed. Choose **Use chat layout** if you switched views with the keyboard and the artwork stayed on Home.

Live positions a transparent window over Devin. Keep the app wider than 850 points and at least 600 points tall. Alignment was tested at 1692 × 840 and 1920 × 960 with a 353-point left area. Custom sidebar widths, zoom and client updates can shift the artwork. Window-only screen captures may omit the overlay.

</details>

<details>
<summary><strong>Privacy and how it works</strong></summary>

Live uses window bounds and, when available, the window title. To handle interactions it observes mouse clicks, pointer position and cursor shape while Devin is frontmost. For menu dismissal it checks elapsed time since keyboard activity. It never reads typed characters, messages or screen pixels. It makes no network requests and leaves the Devin application bundle untouched.

The [field renderer](live/Field.swift) uses an 8 × 8 Bayer matrix. A [distance map](src/contours.swift) keeps the moving dots close to the crew without drawing over their faces. The clickable regions belong to the illustration. They do not send commands to your bots.

</details>

<details>
<summary><strong>Build and check the theme</strong></summary>

Both [Dither](theme) and [After Hours](after-hours) are declarative. To rebuild them, install Node.js 22 or newer and run the following from the repository root.

```sh
npx --yes --package=@vscode/vsce@4.1.1 -- sh package.sh
```

The VSIX files land in `release/`. To run the macOS interaction checks after building Live, use `"Nightshift Live.app/Contents/MacOS/NightshiftLive" --check` from the same directory.

</details>

<details>
<summary><strong>Remove Nightshift</strong></summary>

Choose **Quit Nightshift Live** and delete the app. Restore your previous Home background and remove the uploaded images from your gallery if desired. Switch back to your previous color and icon themes, uninstall the Nightshift extensions, then reload if prompted.

</details>

---

<p align="center">
  <strong>Nightshift · 0.1.0</strong><br>
  An independent project by <a href="https://github.com/Adolanium">Adolanium</a> for <a href="https://devin.ai/bots">Devin (Next)</a>.<br>
  <a href="NOTICE.md">Usage and credits</a>
</p>
