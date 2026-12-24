// Renders comparison sheets with Winkfold's own engine in headless Chrome and
// writes the case list the Flutter side replays (tool/compare/render_test.dart).
//
//   node tool/compare/browser.mjs        (then: flutter test tool/compare/render_test.dart)
//
// Output goes to tool/compare/out/ (git- and pub-ignored).
import { execFileSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const dist = resolve("ref/dist");
const { ALL_AVATARS } = await import(pathToFileURL(`${dist}/generated/index.js`));
const { renderAvatarSvg } = await import(pathToFileURL(`${dist}/core.js`));
const { PALETTES } = await import(pathToFileURL(`${dist}/palettes.js`));

const OUT = resolve("tool/compare/out");
mkdirSync(OUT, { recursive: true });
const CHROME = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const DPR = 2;
const BG = "#F3F2EF";

const byPack = (pack) => ALL_AVATARS.filter((a) => a.pack === pack).map((a) => a.id);
const shapes = ["auto", "circle", "squircle", "square"];
const palettes = [undefined, "vivid", "pastel", "earth", undefined, "candy", "ocean", "mono"];

// Sheet 1: every pack, mixed shapes and palettes. Motion off = the still art.
const staticCells = [];
for (const pack of ["doodles", "blocks", "profiles", "bloom"]) {
  const ids = byPack(pack);
  for (let i = 0; i < 8; i++) {
    const id = ids[Math.floor((i * ids.length) / 8)];
    const colorsName = palettes[i];
    staticCells.push({
      options: {
        avatar: id, name: `cell-${pack}-${i}`, shape: shapes[i % 4],
        colors: colorsName ? PALETTES[colorsName] : undefined,
        background: i === 4 ? "#EAF1F7" : undefined,
      },
      motion: "off",
    });
  }
}

// Sheet 2: bloom close-ups for the grain filter.
const bloomCells = ["bloom/giddy", "bloom/drowsy", "bloom/wink"].map((id, i) => ({
  options: { avatar: id, name: "grain", shape: i === 2 ? "squircle" : "auto", colors: i === 1 ? PALETTES.pastel : undefined },
  motion: "off",
}));

// Sheet 3: keyframe sequences. Each row is one avatar at increasing times.
const at = (cycle, fractions, offset = 0) => fractions.map((f) => Math.round(cycle * f + offset));
const frameRows = [
  { label: "doodles idle", avatar: "doodles/beaming", motion: "always", times: at(5720, [0, .13, .16, .18, .2, .23, .27, .31, .37, .5]) },
  { label: "blocks idle", avatar: "blocks/bright-eyed", motion: "always", times: at(3200, [0, .1, .14, .2, .28, .37, .44, .58, .6, .68]) },
  { label: "profiles blink", avatar: "profiles/bald-moustache", motion: "always", times: at(7060, [.44, .448, .452, .456, .46, .468, .48, .504, .52, .56]) },
  { label: "profiles delight", avatar: "profiles/blue-boater", motion: "always", interactive: true, reaction: "delight", times: at(1020, [0, .1, .2, .28, .36, .46, .56, .7, .85, 1.02]) },
  { label: "profiles curious", avatar: "profiles/blue-visor", motion: "always", interactive: true, reaction: "curious", times: at(1140, [0, .1, .2, .28, .36, .46, .56, .7, .85, 1.02]) },
  { label: "profiles sleepy", avatar: "profiles/bald-moustache", motion: "always", interactive: true, reaction: "sleepy", times: at(1560, [0, .15, .3, .4, .46, .55, .65, .76, .85, 1.0]) },
  { label: "bloom idle", avatar: "bloom/wink", motion: "always", times: at(4900, [0, .15, .2, .22, .25, .31, .4, .64, .668, .7], 200) },
  { label: "blocks pop", avatar: "blocks/sunny-grin", motion: "off", interactive: true, attrs: { "data-wf-pop": "true" }, times: at(280, [0, .1, .2, .3, .35, .45, .55, .7, .85, 1]) },
  { label: "blocks eyes", avatar: "blocks/bright-eyed", motion: "off", interactive: true, pointer: true, times: Array(10).fill(0) },
  { label: "doodles tilt", avatar: "doodles/beaming", motion: "off", interactive: true, pointer: true, times: Array(10).fill(0) },
  { label: "bloom tilt", avatar: "bloom/giddy", motion: "off", interactive: true, pointer: true, times: Array(10).fill(0) },
];
const pointers = Array.from({ length: 10 }, (_, i) => {
  const a = (i / 10) * Math.PI * 2;
  return [Math.cos(a) * (i % 2 ? 1 : 0.55), Math.sin(a) * (i % 2 ? 1 : 0.55)];
});
const frameCells = [];
for (const row of frameRows) {
  row.times.forEach((t, col) => {
    const cell = {
      options: { avatar: row.avatar, name: "frame", shape: "auto" },
      motion: row.motion, interactive: row.interactive ?? false, reaction: row.reaction ?? null,
      attrs: row.attrs ?? {}, vars: {}, time: t,
    };
    if (row.pointer) {
      const [nx, ny] = pointers[col];
      cell.vars = row.avatar.startsWith("blocks/")
        ? { "--wf-eye-x": `${(nx * 7.5).toFixed(2)}px`, "--wf-eye-y": `${(ny * 6.5).toFixed(2)}px` }
        : { "--wf-shift-x": `${(nx * 2.4).toFixed(2)}px`, "--wf-shift-y": `${(ny * 2.0).toFixed(2)}px`, "--wf-tilt": `${(nx * 5.5).toFixed(2)}deg` };
    }
    frameCells.push(cell);
  });
}

const sheets = [
  { name: "static", cells: staticCells, size: 96, cols: 8, gap: 12 },
  { name: "bloom", cells: bloomCells, size: 300, cols: 3, gap: 16 },
  { name: "frames", cells: frameCells, size: 84, cols: 10, gap: 8 },
];

function svgFor(cell, size) {
  let svg = renderAvatarSvg({ ...cell.options, size, motion: cell.motion, interactive: cell.interactive, reaction: cell.reaction ?? undefined });
  const extra = Object.entries(cell.attrs ?? {}).map(([k, v]) => ` ${k}="${v}"`).join("");
  const style = Object.entries(cell.vars ?? {}).map(([k, v]) => `${k}:${v}`).join(";");
  svg = svg.replace("<svg ", `<svg data-t="${cell.time ?? 0}"${extra}${style ? ` style="${style}"` : ""} `);
  return svg;
}

for (const sheet of sheets) {
  const rows = Math.ceil(sheet.cells.length / sheet.cols);
  const width = sheet.cols * sheet.size + (sheet.cols + 1) * sheet.gap;
  const height = rows * sheet.size + (rows + 1) * sheet.gap;
  sheet.width = width;
  sheet.height = height;
  const cells = sheet.cells.map((cell, i) => {
    const x = sheet.gap + (i % sheet.cols) * (sheet.size + sheet.gap);
    const y = sheet.gap + Math.floor(i / sheet.cols) * (sheet.size + sheet.gap);
    return `<div style="position:absolute;left:${x}px;top:${y}px;width:${sheet.size}px;height:${sheet.size}px">${svgFor(cell, sheet.size)}</div>`;
  });
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:${BG}}svg{display:block}</style></head><body><div style="position:relative;width:${width}px;height:${height}px">${cells.join("")}</div><script>
for (const svg of document.querySelectorAll("svg[data-t]")) {
  const t = Number(svg.dataset.t);
  for (const a of svg.getAnimations({ subtree: true })) { a.pause(); a.currentTime = t; }
}
</script></body></html>`;
  const file = `${OUT}/${sheet.name}.html`;
  writeFileSync(file, html);
  execFileSync(CHROME, [
    "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run", "--no-default-browser-check",
    `--force-device-scale-factor=${DPR}`, `--window-size=${width},${height}`,
    "--virtual-time-budget=3000", `--screenshot=${OUT}/browser_${sheet.name}.png`, pathToFileURL(file).href,
  ], { stdio: "ignore" });
  console.log(`browser_${sheet.name}.png ${width}x${height}@${DPR}x`);
}

writeFileSync(`${OUT}/cases.json`, JSON.stringify({ dpr: DPR, background: BG, rows: frameRows.map((r) => r.label), sheets }, null, 1));
