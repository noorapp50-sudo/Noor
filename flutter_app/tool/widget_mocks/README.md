# Widget style mocks

The four home-screen widgets have no emulator to screenshot them on (booting one
is off limits), so their style is judged from these renders. Each script redraws
one layout from `android/app/src/main/res/layout/widget_*.xml` at its true dp
size and 4px/dp, with the real font files, then puts the prayer background
behind it and the ink that background needs.

    cd flutter_app && python3 tool/widget_mocks/next_prayer.py
    cd flutter_app && python3 tool/widget_mocks/times_ayah_tasbih.py

Requires Pillow built with Raqm, so Arabic shapes and joins properly.

These are pictures of the layout and type, not of a running launcher. When a
layout changes, change it in the XML first and mirror it here.
