# Isometric Tabletop 0.1.3

Optional Godot board renderer for Open Dungeon Master. ODM owns authentication, visibility, rules, movement and multiplayer state. This addon only draws authorized snapshots and returns pointer interactions.

Requires Open Game Master 0.28.1 or newer. The [public repository](https://github.com/laurentsparks-art/isometric-tabletop) contains the source. Catalogue entries for 0.1.0 are Windows-only. Use 0.1.1 or newer for cross-platform installation.

Install this folder through Admin > Addons, enable it, then open a campaign map and choose View > Isometric. No setup, Godot install, package install or separate service is needed. No permissions or downloads are requested.

Q/E or arrow buttons rotate. Wheel zooms; middle/right drag pans; 0 fits. Options set initial orientation and names. Global ODM audio preferences control the rotation swish.

Use Board for measurement/ruler previews, advanced targeting and private map pictures. Persistent shared drawings are supported. Switching views preserves campaign state.

Version 0.1.1 was tested on Windows and Linux servers with WebGL 2 browsers, 0.1.2 and 0.1.3 on a Linux server. macOS compatibility is expected but untested. The server uses plain Node. The Android app uses Board because it lacks addon view controls.

Code MIT; original art/swish CC0 where rights are held. Godot and font notices are in ui/. THIRD_PARTY.md identifies dependencies. Editable Godot source, tools and full documentation are in the repository parent of this installable folder.

If blank: return to Board, check ODM is at least 0.28.1, browser WebGL 2 and the network request for index.pck. Never weaken the iframe sandbox or force SwiftShader.
