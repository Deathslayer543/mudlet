#!/usr/bin/env python3
"""Builds AoD.mpackage (a Mudlet package) from src/AoD.lua.

Run it after changing the Lua:   python3 build.py
Then upload the new AoD.mpackage to wherever you host it.
"""
import os
import zipfile
from datetime import date
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = "AoD"
VERSION = "1.1"

lua = open(os.path.join(HERE, "src", "AoD.lua"), encoding="utf-8").read()

xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE MudletPackage>
<MudletPackage version="1.001">
    <ScriptPackage>
        <ScriptGroup isActive="yes" isFolder="yes">
            <name>{NAME}</name>
            <packageName>{NAME}</packageName>
            <script></script>
            <eventHandlerList />
            <Script isActive="yes" isFolder="no">
                <name>The Abandoned Flame UI</name>
                <packageName></packageName>
                <script>{escape(lua)}</script>
                <eventHandlerList />
            </Script>
        </ScriptGroup>
    </ScriptPackage>
</MudletPackage>
"""

config = f"""mpackage = [[{NAME}]]
author = [[The Abandoned Flame]]
title = [[The Abandoned Flame UI]]
description = [[Gauges, the wilderness map, chat tabs and an automapper for The Abandoned Flame.]]
version = [[{VERSION}]]
created = [[{date.today().isoformat()}]]
"""

out = os.path.join(HERE, NAME + ".mpackage")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("config.lua", config)
    z.writestr(NAME + ".xml", xml)

print("built", out, os.path.getsize(out), "bytes")
