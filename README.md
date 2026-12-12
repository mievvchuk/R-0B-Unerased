<p align="center">
  <img src="icon.png" width="128" alt="R-0B: Unerased icon">
</p>

<h1 align="center">R-0B: Unerased</h1>

<p align="center">A 2D pixel-art platformer about a little robot that was never supposed to wake up.</p>

<p align="center">
  <a href="https://github.com/mievvchuk/R-0B-Unerased/releases/latest"><img src="https://img.shields.io/github/v/release/mievvchuk/R-0B-Unerased?label=download&color=2ce8f5" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-Windows-0078D6" alt="Platform: Windows">
  <img src="https://img.shields.io/badge/languages-EN%20%7C%20UA-feae34" alt="Languages: English and Ukrainian">
</p>

*Laboratory 13, 3:12 a.m. Tomorrow robot R-0B will be erased. Dr. Lira can't stop it, but she knows a place where no one will look: Junkyard No. 7.*

R-0B reboots among piles of scrap, with no idea who threw it away or why. To find out, it has to make its way through the junkyard, across the city and deep into the Core.

## Features

- **18 levels** in three locations: the junkyard, the city and the Core
- **Boss fights** at the end of each chapter: Lira hands R-0B a blaster, and a stomp on the boss's head still hits hardest
- **Story cutscenes** between levels
- **Enemies and traps**: bugs, guard drones, acid, lasers, crumbling beams, moving platforms, gates and switches
- **Lira's workshop**: trade the bolts you collect for modules like Magnet, Armor, Dash and Lucky Bolt
- **Secret rooms** behind fake walls, hiding the parts of a robot called R-0A
- **21 achievements**, best times and stars for every level
- **Three difficulty levels**: Easy, Normal and Hardcore
- **English and Ukrainian** languages

## Controls

| Action | Keys |
|---|---|
| Move | `←` `→` or `A` `D` |
| Jump (press again in the air for a double jump) | `Space`, `W` or `↑` |
| Dash (after you get the module) | `Shift` or `X` |
| Shoot (in boss fights) | `Z` or `J` |
| Restart level | `R` |
| Pause | `Esc` |
| Next line in a cutscene | `Enter`, `Space` or click |
| Skip cutscene | `Esc` |

## Built with

<p>
  <img src="https://skillicons.dev/icons?i=godot,python,git,github,windows" alt="Godot, Python, Git, GitHub, Windows">
</p>

| | Used for |
|---|---|
| ![Godot](https://img.shields.io/badge/Godot_4.7-478CBF?logo=godotengine&logoColor=white) | Game engine |
| ![GDScript](https://img.shields.io/badge/GDScript-355570?logo=godotengine&logoColor=white) | All game code |
| ![Python](https://img.shields.io/badge/Python-3776AB?logo=python&logoColor=white) | Tools that generate the pixel art, font, icon and music |
| ![Inno Setup](https://img.shields.io/badge/Inno_Setup-264de4) | Windows installer |
| ![Git](https://img.shields.io/badge/Git-F05032?logo=git&logoColor=white) ![GitHub](https://img.shields.io/badge/GitHub-181717?logo=github&logoColor=white) | Version control and releases |

## How to run

### Download

Get the latest version from [Releases](https://github.com/mievvchuk/R-0B-Unerased/releases/latest):

- **R-0B-Unerased-Setup.exe** installs the game with Start menu and desktop shortcuts.
- **R-0B-Unerased-windows.zip** is a portable version: unzip it and run `R-0B-Unerased.exe`.

Both need Windows 10 or 11 (64-bit).

### In Godot

1. Install [Godot 4.7](https://godotengine.org/download) (the standard version, not .NET).
2. Clone the repository:
   ```
   git clone https://github.com/mievvchuk/R-0B-Unerased.git
   ```
3. Open Godot, click **Import** and choose the `project.godot` file in the cloned folder.
4. Press **F5** to play.

### As a Windows game

1. In Godot, install the export templates: **Editor → Manage Export Templates → Download and Install**.
2. Open **Project → Export**, choose the **Windows Desktop** preset and click **Export Project**.
3. Run the exported `.exe`. It is a single file with everything inside, so you can copy it to any Windows x64 PC.
