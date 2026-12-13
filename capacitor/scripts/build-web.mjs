// Builds capacitor/dist (the Capacitor webDir) from the single source of
// truth at the repo root. index.html is copied at build time, never forked
// into a second hand-maintained copy, and dist/ is gitignored.
import { cpSync, existsSync, mkdirSync, rmSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const capacitorDir = join(dirname(fileURLToPath(import.meta.url)), "..");
const repoRoot = join(capacitorDir, "..");
const dist = join(capacitorDir, "dist");

// index.html loads ./seed/mersin.json, manifest.json, sw.js and icon.svg.
const required = ["index.html", "manifest.json", "sw.js", "icon.svg", "seed"];
// Referenced by index.html/manifest.json but not currently in the repo;
// copied automatically if they are added later.
const optional = ["favicon-32.png", "icon-192.png", "icon-512.png"];

rmSync(dist, { recursive: true, force: true });
mkdirSync(dist, { recursive: true });

for (const name of required) {
  const from = join(repoRoot, name);
  if (!existsSync(from)) throw new Error(`Missing required web asset: ${from}`);
  cpSync(from, join(dist, name), { recursive: true });
}
for (const name of optional) {
  const from = join(repoRoot, name);
  if (existsSync(from)) cpSync(from, join(dist, name));
  else console.warn(`warning: optional asset not in repo, skipped: ${name}`);
}

console.log(`Built ${dist} from ${repoRoot}`);
