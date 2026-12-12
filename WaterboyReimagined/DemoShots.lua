-- Dev-only, never packaged (#@do-not-package@ in the .toc, .pkgmeta ignore, release.ps1 leaves it out and
-- tools/check-zip.js fails on it): /wbr demo shots hides the DEMO marker for the listing's screenshots.
-- Players never see a tour without its marker.
local ADDON_NAME, ns = ...

function ns.DemoShots()
    if not ns.demo then return ns.Print("Start the tour first: /wbr demo, then /wbr demo shots.") end
    ns.demo.shots = not ns.demo.shots
    ns.DemoUpdateMarks()
    ns.Print("Screenshot mode " .. (ns.demo.shots and "on: no DEMO marker. Hide your name in the shots." or "off."))
end
