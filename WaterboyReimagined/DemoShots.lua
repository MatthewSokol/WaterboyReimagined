-- Dev-only, never packaged (#@do-not-package@ in the .toc, .pkgmeta ignore, release.ps1 leaves it out and
-- tools/check-zip.js fails on it): /wbr demo shots hides the DEMO marker for the listing's screenshots and GIF
-- (the tour panel stays); /wbr demo shots clean hides the tour panel too. Again: back to normal.
-- Players never see a tour without its marker.
local ADDON_NAME, ns = ...

function ns.DemoShots(clean)
    if not ns.demo then return ns.Print("Start the tour first: /wbr demo, then /wbr demo shots.") end
    local want = clean and "clean" or true
    ns.demo.shots = (ns.demo.shots ~= want) and want or nil
    ns.DemoUpdateMarks()
    ns.Print("Screenshot mode " .. (ns.demo.shots == "clean" and "on: no DEMO marker, no tour panel."
        or ns.demo.shots and "on: no DEMO marker; the tour panel stays (/wbr demo shots clean hides it too)." or "off.")
        .. (ns.demo.shots and " Hide your name in the shots." or ""))
end
