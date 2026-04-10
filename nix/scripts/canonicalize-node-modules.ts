/**
 * Canonicalize bun's node_modules for reproducible Nix FOD hashes.
 *
 * Bun creates symlinks in node_modules/.bun/ in hash-table iteration order,
 * which varies across runs and platforms. This script:
 *   1. Deduplicates .bun/ entries by selecting the highest semver per package
 *   2. Rebuilds all symlinks in sorted, deterministic order
 *   3. Normalises .bin/ directories with canonical relative symlinks
 *
 * Adapted from https://github.com/sst/opencode/blob/dev/nix/scripts/canonicalize-node-modules.ts
 */

import { lstat, mkdir, readdir, readlink, rm, symlink, writeFile } from "fs/promises";
import { join, relative } from "path";

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

async function isDirectory(path: string): Promise<boolean> {
  try {
    return (await lstat(path)).isDirectory();
  } catch {
    return false;
  }
}

async function isSymlink(path: string): Promise<boolean> {
  try {
    return (await lstat(path)).isSymbolicLink();
  } catch {
    return false;
  }
}

const isValidSemver = (v: string) => Bun.semver.satisfies(v, "x.x.x");

// ---------------------------------------------------------------------------
// Stage 1 – Canonicalize .bun/ dedup cache
// ---------------------------------------------------------------------------

type Entry = { dir: string; version: string };

function parseEntry(label: string): { name: string; version: string } | null {
  const marker = label.startsWith("@") ? label.indexOf("@", 1) : label.indexOf("@");
  if (marker <= 0) return null;
  const name = label.slice(0, marker).replace(/\\+/g, "/");
  const version = label.slice(marker + 1);
  if (!name || !version) return null;
  return { name, version };
}

const root = process.cwd();
const bunRoot = join(root, "node_modules/.bun");
const linkRoot = join(bunRoot, "node_modules");

let bunRewrites = 0;

try {
  const directories = (await readdir(bunRoot)).sort();
  const versions = new Map<string, Entry[]>();

  for (const entry of directories) {
    const full = join(bunRoot, entry);
    if (!(await isDirectory(full))) continue;
    const parsed = parseEntry(entry);
    if (!parsed) continue;
    const list = versions.get(parsed.name) ?? [];
    list.push({ dir: full, version: parsed.version });
    versions.set(parsed.name, list);
  }

  // Pick highest semver for each package
  const selections = new Map<string, Entry>();
  for (const [slug, list] of versions) {
    list.sort((a, b) => {
      const aValid = isValidSemver(a.version);
      const bValid = isValidSemver(b.version);
      if (aValid && bValid) return -Bun.semver.order(a.version, b.version);
      if (aValid) return -1;
      if (bValid) return 1;
      return b.version.localeCompare(a.version);
    });
    const first = list[0];
    if (first) selections.set(slug, first);
  }

  // Rebuild canonical symlinks
  await rm(linkRoot, { recursive: true, force: true });
  await mkdir(linkRoot, { recursive: true });

  for (const [slug, entry] of Array.from(selections.entries()).sort((a, b) => a[0].localeCompare(b[0]))) {
    const parts = slug.split("/");
    const leaf = parts.pop();
    if (!leaf) continue;
    const parent = join(linkRoot, ...parts);
    await mkdir(parent, { recursive: true });
    const linkPath = join(parent, leaf);
    const desired = join(entry.dir, "node_modules", slug);
    if (!(await isDirectory(desired))) continue;
    const relativeTarget = relative(parent, desired);
    const resolved = relativeTarget.length === 0 ? "." : relativeTarget;
    await rm(linkPath, { recursive: true, force: true });
    await symlink(resolved, linkPath);
    bunRewrites++;
  }
} catch {
  // No .bun directory — that's fine for some bun versions
}

console.log(`[canonicalize] rebuilt ${bunRewrites} .bun links`);

// ---------------------------------------------------------------------------
// Stage 2 – Normalise all .bin/ directories
// ---------------------------------------------------------------------------

type PackageManifest = { name?: string; bin?: string | Record<string, string> };

async function readManifest(dir: string): Promise<PackageManifest | null> {
  const file = Bun.file(join(dir, "package.json"));
  if (!(await file.exists())) return null;
  return (await file.json()) as PackageManifest;
}

async function collectPackages(modulesRoot: string): Promise<string[]> {
  const found: string[] = [];
  let topLevel: string[];
  try {
    topLevel = (await readdir(modulesRoot)).sort();
  } catch {
    return found;
  }
  for (const name of topLevel) {
    if (name === ".bin" || name === ".bun" || name === ".cache" || name === ".package-lock.json") continue;
    const full = join(modulesRoot, name);
    if (!(await isDirectory(full)) && !(await isSymlink(full))) continue;
    if (name.startsWith("@")) {
      try {
        const scoped = (await readdir(full)).sort();
        for (const child of scoped) {
          const scopedDir = join(full, child);
          if ((await isDirectory(scopedDir)) || (await isSymlink(scopedDir))) {
            found.push(scopedDir);
          }
        }
      } catch {
        // skip unreadable scoped dirs
      }
      continue;
    }
    found.push(full);
  }
  return found.sort();
}

let binRewrites = 0;

async function normalizeBinDir(modulesRoot: string) {
  const binRoot = join(modulesRoot, ".bin");
  await rm(binRoot, { recursive: true, force: true });

  const packageDirs = await collectPackages(modulesRoot);
  const links: Array<{ name: string; target: string }> = [];

  for (const packageDir of packageDirs) {
    const manifest = await readManifest(packageDir);
    if (!manifest?.bin) continue;
    const binField = manifest.bin;
    if (typeof binField === "string") {
      const fallback = manifest.name?.split("/").pop() ?? packageDir.split("/").pop();
      if (fallback) {
        const resolved = join(packageDir, binField);
        const file = Bun.file(resolved);
        if (await file.exists()) {
          links.push({ name: fallback, target: resolved });
        }
      }
    } else {
      for (const [name, target] of Object.entries(binField).sort((a, b) => a[0].localeCompare(b[0]))) {
        if (!name || !target) continue;
        const resolved = join(packageDir, target);
        const file = Bun.file(resolved);
        if (await file.exists()) {
          const normName = name.includes("/") ? name.slice(name.lastIndexOf("/") + 1) : name;
          links.push({ name: normName, target: resolved });
        }
      }
    }
  }

  if (links.length === 0) return;

  await mkdir(binRoot, { recursive: true });
  const seen = new Set<string>();
  for (const { name, target } of links.sort((a, b) => a.name.localeCompare(b.name))) {
    if (seen.has(name)) continue;
    seen.add(name);
    const dest = join(binRoot, name);
    const rel = relative(binRoot, target) || ".";
    await symlink(rel, dest);
    binRewrites++;
  }
}

// Normalise top-level .bin
await normalizeBinDir(join(root, "node_modules"));

// Normalise .bun/**/node_modules/.bin
try {
  const bunEntries = (await readdir(bunRoot)).sort();
  for (const entry of bunEntries) {
    const modulesDir = join(bunRoot, entry, "node_modules");
    if (await isDirectory(modulesDir)) {
      await normalizeBinDir(modulesDir);
    }
  }
} catch {
  // No .bun directory
}

console.log(`[canonicalize] rebuilt ${binRewrites} .bin links`);
