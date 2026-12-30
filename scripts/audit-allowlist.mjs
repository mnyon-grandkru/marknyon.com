#!/usr/bin/env node
// Fail on high or critical advisories unless the advisory id is allowlisted.
// Allowlist entries are one GHSA id per line. Blank lines and # comments are ignored.
import { spawnSync } from "node:child_process";
import { readFileSync, existsSync } from "node:fs";

const args = process.argv.slice(2);
let tool = "npm";
let cwd = process.cwd();
let allowFile = "";
for (let i = 0; i < args.length; i++) {
  if (args[i] === "--tool") tool = args[++i];
  else if (args[i] === "--cwd") cwd = args[++i];
  else if (args[i] === "--allow") allowFile = args[++i];
  else {
    console.error("unknown arg", args[i]);
    process.exit(2);
  }
}

const allow = new Set();
if (allowFile && existsSync(allowFile)) {
  for (const line of readFileSync(allowFile, "utf8").split(/\r?\n/)) {
    const t = line.trim();
    if (!t || t.startsWith("#")) continue;
    allow.add(t.split(/\s+/)[0]);
  }
}

function run(cmd, cmdArgs) {
  return spawnSync(cmd, cmdArgs, { cwd, encoding: "utf8", env: process.env });
}

const blocking = [];
const ignored = [];

if (tool === "npm") {
  const r = run("npm", ["audit", "--json"]);
  let data;
  try { data = JSON.parse(r.stdout || "{}"); }
  catch (e) {
    console.error("npm audit did not return JSON");
    console.error(r.stderr || r.stdout);
    process.exit(2);
  }
  const vulns = data.vulnerabilities || {};
  const idsFor = (name, seen = new Set()) => {
    if (seen.has(name)) return [];
    seen.add(name);
    const info = vulns[name];
    if (!info) return [];
    const out = [];
    for (const via of info.via || []) {
      if (typeof via === "string") out.push(...idsFor(via, seen));
      else if (via && (via.severity === "high" || via.severity === "critical")) {
        const id = String(via.url || "").split("/").pop();
        if (id) out.push(id);
      }
    }
    return [...new Set(out)];
  };
  for (const [name, info] of Object.entries(vulns)) {
    if (info.severity !== "high" && info.severity !== "critical") continue;
    const ids = idsFor(name);
    if (ids.length === 0) {
      blocking.push({ name, severity: info.severity, ids: ["(no advisory id)"] });
      continue;
    }
    const open = ids.filter((id) => !allow.has(id));
    if (open.length) blocking.push({ name, severity: info.severity, ids: open });
    else ignored.push({ name, ids });
  }
} else if (tool === "pnpm") {
  const r = run("pnpm", ["audit", "--json"]);
  let data;
  try { data = JSON.parse(r.stdout || "{}"); }
  catch (e) {
    console.error("pnpm audit did not return JSON");
    console.error(r.stderr || r.stdout);
    process.exit(2);
  }
  for (const adv of Object.values(data.advisories || {})) {
    if (adv.severity !== "high" && adv.severity !== "critical") continue;
    const id = adv.github_advisory_id || String(adv.url || "").split("/").pop();
    const row = { name: adv.module_name, severity: adv.severity, ids: [id] };
    if (allow.has(id)) ignored.push(row);
    else blocking.push(row);
  }
} else {
  console.error("tool must be npm or pnpm");
  process.exit(2);
}

for (const row of ignored) {
  console.log("ignored " + row.severity + " " + row.name + " " + row.ids.join(","));
}
if (blocking.length) {
  for (const row of blocking) {
    console.error("blocking " + row.severity + " " + row.name + " " + row.ids.join(","));
  }
  process.exit(1);
}
console.log("security audit: no unignored high or critical advisories");
