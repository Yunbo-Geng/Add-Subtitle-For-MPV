# Add-Subtitle-For-MPV
A plugin for mpv that provides an interactive interface for selecting subtitle files and loading them. The code refers to [Mpv-Playlistmanager|https://github.com/jonniek/mpv-playlistmanager/blob/master/README.md] and is modified.

## Install
Copy the sub-loader.lua file to your mpv scripts directory which is usually ~/.config/mpv/scripts/ or %APPDATA%/mpv/scripts/. See https://mpv.io/manual/master/#files and https://mpv.io/manual/master/#script-location for more detailed information.

## Usage
Press ctrl + Shift + L to open the subtitle selection menu and select Load subtitles. Changing the setting object can personalize the script.

## Keybinds
  - __ShowSubtitleList__(Ctrl+Shift+L)
      - Displays the subtitle selection menu and loads selected subtitle.
  - __CloseSubtitleList(ESC)
      - Close subtitle selection menu.
  - __LoadSubtitle/OpenDirectory__(Right/Enter)
      - load subtitle if selecte subtitle file or open directory
  - __OpenParentDirectory__(Left)
