# dmgbuild settings: the app on the left, the Applications folder on the right.
# `defines` is provided by dmgbuild (-D app=...).
files = [(defines["app"], "NotchMate.app")]  # noqa: F821
symlinks = {"Applications": "/Applications"}

format = "UDZO"
filesystem = "HFS+"

default_view = "icon-view"
window_rect = ((200, 200), (540, 340))
icon_locations = {"NotchMate.app": (140, 150), "Applications": (400, 150)}
icon_size = 112
text_size = 13
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
