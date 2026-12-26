"""Apply Apple Silicon build defaults to the pinned, patched Zed tree."""
from pathlib import Path
import re


def replace(path, before, after, section=None):
    file = Path("zed") / path
    data = file.read_text()
    start = data.index(section) if section else 0
    pos = data.index(before, start)
    if section and pos > data.index("\n  },", start):
        raise ValueError(f"{before} is missing in {section}")
    file.write_text(data[:pos] + after + data[pos+len(before):])


paths = "crates/paths/src/paths.rs"
replace(paths, 'home_dir().join(".config").join(APP_NAME_LOWERCASE)',
        'data_dir().join("config")')
replace(paths, '.join("Library/Application Support")\n                .join(APP_NAME)',
        '.join("Library/Application Support")\n                .join("Zed Leftbar")')
replace(paths, 'home_dir().join(".local").join("state").join(APP_NAME)',
        'data_dir().join("state")')
replace(paths, 'expect("failed to determine cachesDirectory directory")\n                .join(APP_NAME)',
        'expect("failed to determine cachesDirectory directory")\n                .join("Zed Leftbar")')
replace(paths, 'home_dir().join("Library/Logs").join(APP_NAME)',
        'home_dir().join("Library/Logs").join("Zed Leftbar")')
channel = "crates/release_channel/src/lib.rs"
replace(channel, '"dev.zed.Zed-Dev"', '"io.github.duanyuanzhe.zed-leftbar"')
replace(channel, '"Zed Dev"', '"Zed Leftbar"')
install = "crates/install_cli/src/install_cli_binary.rs"
replace(install, 'use super::register_zed_scheme;\n', '')
replace(install, '        register_zed_scheme(cx).await.log_err();\n', '')
replace(install, '"/usr/local/bin/zed"', '"/usr/local/bin/zed-leftbar"')
replace(install, 'Installed `zed`', 'Installed `zed-leftbar`')
defaults = "assets/settings/default.json"
replace(defaults, '"auto_update": true', '"auto_update": false')
replace(defaults, '"base_keymap": "Zed"', '"base_keymap": "JetBrains"')
# A fresh profile reads default.json before a user settings file exists.
replace(defaults, '"vertical_panel_buttons": false', '"vertical_panel_buttons": true')
replace(defaults, '"ui_font_size": 16', '"ui_font_size": 18')
replace("crates/git_ui/src/git_graph.rs",
        'assert!(!workspace::StatusBarSettings::get_global(cx).vertical_panel_buttons);',
        'assert!(workspace::StatusBarSettings::get_global(cx).vertical_panel_buttons);')
replace("crates/settings_content/src/workspace.rs",
        '/// Default: false\n    pub vertical_panel_buttons:',
        '/// Default: true\n    pub vertical_panel_buttons:')
for field in ('"project_panel": {', '"git_panel": {'):
    replace(defaults, '"dock": "right"', '"dock": "left"', field)
    replace(defaults, '"folder_indicator": "icon"', '"folder_indicator": "both"', field)
replace(defaults, '"file_icons": false', '"file_icons": true', '"git_panel": {')
replace("assets/settings/initial_user_settings.json", '"ui_font_size": 16,',
        '"ui_font_size": 18,\n  "status_bar": { "vertical_panel_buttons": true },')
keymap = "assets/keymaps/macos/jetbrains.json"
replace(keymap, '"shift shift": "command_palette::Toggle",',
        '"shift shift": "file_finder::Toggle",\n      "cmd-9": "git_graph::Open",')
replace(keymap, '"cmd-9": null, // Git History (bottom dock)', '"cmd-9": "git_graph::Open",')

# Catch a stale fixed-size return type before compiling the dependency graph.
page = Path("zed/crates/settings_ui/src/page_data.rs").read_text()
section = page.split("fn status_bar_section()", 1)[1].split("\n    }", 1)[0]
size = int(re.search(r"\[SettingsPageItem; (\d+)\]", section).group(1))
count = len(re.findall(r"^            SettingsPageItem::", section, re.MULTILINE))
if count != size:
    raise ValueError(f"status_bar_section declares {size} entries but contains {count}")
print(f"Checked {count} entries in status_bar_section")
