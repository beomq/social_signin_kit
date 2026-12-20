import { readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";

// Only augment the staged HTML. The catalog and the English locale stay
// authoritative; a missing or delayed locale request must not block use.
const dir = process.argv[2];
const load = (file) => readFile(join(dir, file), "utf8");
const strings = JSON.parse(await load("locales/chooser.en.json"));
const essential = Object.fromEntries(Object.entries(strings).filter(([key]) =>
  key.startsWith("chooser.dynamic.") || key.startsWith("copy.") ||
  ["chooser.install.copied", "chooser.preview.collapse", "chooser.preview.expand"].includes(key),
));
const fallback = JSON.stringify(essential).replaceAll("<", "\\u003c");
const chooser = await load("index.html");
if (!chooser.includes("</head>")) throw new Error("Missing chooser head");
await writeFile(join(dir, "index.html"), chooser.replace("</head>", () =>
  `<script type="application/json" id="chooser-defaults">${fallback}</script>\n  </head>`,
));

let providers = await load("providers.html");
for (const { id, capabilities } of JSON.parse(await load("logo-catalog.json"))) {
  const anchor = `data-i18n-html="providers.body.${id}">`;
  const url = new URL(capabilities.sources[0]);
  if (!providers.includes(anchor) || url.protocol !== "https:") {
    throw new Error(`Missing provider or source: ${id}`);
  }
  const href = url.href.replaceAll("&", "&amp;");
  providers = providers.replace(anchor, () =>
    `${anchor}<p><a href="${href}">Official guidance · ${url.hostname}</a></p>`,
  );
}
await writeFile(join(dir, "providers.html"), providers);
