// Writes docs/curseforge-description.md: the README as CurseForge's description editor wants it.
//   node tools/cf-description.js [--images <base url>]
//   node tools/cf-description.js --check   (exit 1 if the file is out of date with the README; the Checks workflow)
// Repo paths for images and files become absolute GitHub URLs (CurseForge shows external images; if one doesn't
// show, upload it on the project's Images tab and swap in its CurseForge URL). The Development section is dropped:
// it's for people working on the repo. The logo is dropped too: CurseForge shows the project's own avatar.
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..");
const args = process.argv.slice(2);
const at = args.indexOf("--images");
const RAW = at >= 0 ? args[at + 1].replace(/\/$/, "")
  : "https://raw.githubusercontent.com/MatthewSokol/WaterboyReimagined/main";
// docs/curseforge-images.json maps repo image paths to their CurseForge gallery URLs (so the page shows no GitHub links).
const IMAGES_JSON = path.join(root, "docs", "curseforge-images.json");
const CF = at < 0 && fs.existsSync(IMAGES_JSON) ? JSON.parse(fs.readFileSync(IMAGES_JSON, "utf8")) : {};
const BLOB = "https://github.com/MatthewSokol/WaterboyReimagined/blob/main";

let md = fs.readFileSync(path.join(root, "README.md"), "utf8").replace(/\r\n/g, "\n");
md = md.replace(/^# .*\n+/, "");                                  // CurseForge shows the name as the page title
md = md.replace(/^<img src="docs\/logo\.png"[^>]*>\n+/m, "");     // and the logo as the avatar
md = md.replace(/\n## Development\n[\s\S]*?(?=\n## |$)/, "\n");   // repo-only
md = md.replace(/(!\[[^\]]*\]\()(docs\/[^)\s]+)\)/g, (m, a, p) => `${a}${CF[p] || RAW + "/" + p})`);
md = md.replace(/(\]\()((?:RELEASING|TESTING|CHANGELOG|LICENSE)[^)\s]*)\)/g, (m, a, p) => `${a}${BLOB}/${p})`);
md = md.replace(/\[([^\]]+)\]\(#[a-z0-9-]+\)/g, "$1");                // in-page links may not work there
md = md.replace(/\n{3,}/g, "\n\n").trim() + "\n";

const header = "<!-- Generated from README.md by tools/cf-description.js: paste everything below this line into CurseForge\n"
  + "     (project 1799428, Description, Markdown). Regenerate after a README change; don't edit by hand. -->\n\n";
const out = path.join(root, "docs", "curseforge-description.md");
if (args.includes("--check")) {
  const now = fs.existsSync(out) ? fs.readFileSync(out, "utf8").replace(/\r\n/g, "\n") : "";
  if (now === header + md) { console.log("docs/curseforge-description.md is up to date with the README"); process.exit(0); }
  console.log("docs/curseforge-description.md is out of date with the README: run node tools/cf-description.js and commit it");
  process.exit(1);
}
fs.writeFileSync(out, header + md);
const imgs = [...md.matchAll(/!\[[^\]]*\]\(([^)\s]+)\)/g)].map((m) => m[1]);
console.log(`docs/curseforge-description.md: ${md.length} characters, ${imgs.length} images`);
for (const u of new Set(imgs)) console.log("  image " + u);
