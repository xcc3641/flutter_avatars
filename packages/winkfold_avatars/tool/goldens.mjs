// Emits test/fixtures/engine_goldens.json from Winkfold's own engine so the
// Dart port can be checked output-for-output.
//
//   node tool/goldens.mjs [path/to/dist]
import { createHash } from "node:crypto";
import { writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const dist = resolve(process.argv[2] ?? "ref/dist");
const { ALL_AVATARS } = await import(pathToFileURL(`${dist}/generated/index.js`));
const { buildAvatarSvg, buildAvatarCss } = await import(pathToFileURL(`${dist}/engine.js`));
const { PROFILES_REACTION_CSS } = await import(pathToFileURL(`${dist}/generated/profile-reactions.js`));

const sha1 = (s) => createHash("sha1").update(s).digest("hex");
const names = [
  "", "Ada Lovelace", "Grace Hopper", "Alan Turing", "Linus Torvalds", "Margaret Hamilton",
  "maria@example.com", "user_12345", "广志", "山田太郎", "Zoë", "🙂 emoji", "  padded  ", "a", "Winkfold",
];
const shapes = [undefined, "auto", "circle", "squircle", "square"];
const variants = [undefined, "all", "doodles", "blocks", "profiles", "bloom"];
const colorsList = [undefined, ["#108DFB", "#743FE5", "#00D85A"], ["#fff", "#18181b"], ["#22204F"], ["#FFD6A5", "#CAFFBF"]];
const cases = [];

const push = (options) => {
  const built = buildAvatarSvg(ALL_AVATARS, options, undefined, false);
  const r = built.resolved;
  cases.push({
    options,
    id: r.id, seed: r.seed, shape: r.shape, color: r.color,
    inkColor: r.inkColor ?? null, backdropColor: r.backdropColor ?? null,
    viewBox: built.viewBox, rootClass: built.rootClass ?? null, titleText: built.titleText ?? null,
    markupSha1: sha1(built.innerMarkup), markupLength: built.innerMarkup.length,
  });
};

for (const name of names) for (const variant of variants) push({ name, variant });
for (const name of names.slice(0, 6)) for (const colors of colorsList) for (const shape of shapes) push({ name, colors, shape });
for (const item of ALL_AVATARS) {
  for (const shape of shapes.slice(1)) push({ avatar: item.id, shape, name: "Pinned" });
  push({ avatar: item.slug.toUpperCase(), colors: ["#18181B", "#F4F4F5", "#FA167F"], name: "Palette", shape: "auto", background: "#EAF1F7" });
  push({ avatar: ` ${item.id} `, colors: ["#0077B6", "#F9C74F"], name: "Framed", shape: "squircle", background: "#F4EFE6", title: true });
}
push({ name: "Titled", title: "  Custom title  " });
push({ name: "Square flag", square: true });
push({ name: "Circle flag", square: false });
push({ name: "Prefixed", idPrefix: "wf:r1:" });

writeFileSync("test/fixtures/engine_goldens.json", JSON.stringify(cases, null, 1));
console.log(`${cases.length} cases from ${ALL_AVATARS.length} avatars`);

// Per-character stylesheets for every motion / interactive / reaction combo.
const css = {};
for (const item of ALL_AVATARS) {
  for (const motion of ["auto", "hover", "always", "off"]) {
    for (const interactive of [false, true]) {
      for (const reaction of [null, "delight"]) {
        css[`${item.id}|${motion}|${interactive}|${reaction !== null}`] =
          sha1(buildAvatarCss(item, motion, interactive, reaction, PROFILES_REACTION_CSS));
      }
    }
  }
}
writeFileSync("test/fixtures/css_goldens.json", JSON.stringify(css, null, 1));
console.log(`${Object.keys(css).length} stylesheet cases`);
