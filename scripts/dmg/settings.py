# dmgbuild settings for the ScreenPower installer window. Used by scripts/release.sh:
#   dmgbuild -s scripts/dmg/settings.py -D app=... -D icon=... "ScreenPower x.y.z" out.dmg
# Icon positions must match the arrow drawn by scripts/make-dmg-background.swift.

app = defines["app"]
app_name = app.rstrip("/").split("/")[-1]

format = "UDZO"
filesystem = "HFS+"

files = [app]
symlinks = {"Applications": "/Applications"}
hide_extensions = [app_name]

icon = defines.get("icon")
background = "scripts/dmg/background.tiff"

window_rect = ((200, 140), (660, 448))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False

arrange_by = None
icon_size = 112
text_size = 13
icon_locations = {
    app_name: (180, 200),
    "Applications": (480, 200),
}
