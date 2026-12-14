The Abandoned Flame - Mudlet package
=====================================

AoD.mpackage gives Mudlet players a panel down the right of the screen with:

  - the wilderness map in its own window (it stays put while text scrolls),
    and Mudlet's automapper in that spot when you're in a normal area
  - a status line plus health, mana, movement, experience and enemy gauges
  - chat tabs: All, Channels and Tells

It all runs off MSDP, which the game already sends.


Files
-----
  AoD.mpackage   the package players install (upload this to your host)
  src/AoD.lua    the package's code - edit this, not the .mpackage
  build.py       rebuilds AoD.mpackage from src/AoD.lua:  python3 build.py


Download
--------
https://github.com/Deathslayer543/mudlet/raw/main/AoD.mpackage

Hosted at https://github.com/Deathslayer543/mudlet - to publish a new
version, rebuild with build.py and push the new AoD.mpackage there.


Installing (players)
--------------------
1. In Mudlet, open the Package Manager (toolbar: Package Manager).
2. Click "Install" and pick the downloaded AoD.mpackage
   or paste this into Mudlet's command line:
     lua installPackage("https://github.com/Deathslayer543/mudlet/raw/main/AoD.mpackage")
3. Make sure MSDP is on: Settings > Game protocols > "Enable MSDP".
   The package tries to switch it on by itself; if the gauges stay empty,
   tick it, then disconnect and reconnect.
4. Type  aod  in Mudlet for the package's own options.

Updating: uninstall the old AoD package in the Package Manager, then install
the new one.
