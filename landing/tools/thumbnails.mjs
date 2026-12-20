// Run with Bun. Never modify the app assets or the hashes in the catalog.
const landing = new URL("../", import.meta.url);
const catalog = await Bun.file(new URL("logo-catalog.json", landing)).json();
const sources = new Map();
for (const { asset, rendering } of catalog) {
  const height = 3 * (rendering?.logoSize ?? 24);
  for (const { preview } of [asset, ...Object.values(asset.variants ?? {})]) {
    sources.set(preview, Math.max(sources.get(preview) ?? 0, height));
  }
}

let size = 0;
for (const [source, height] of sources) {
  const input = new URL(source, landing);
  if (!input.href.startsWith(new URL("../assets/", landing).href) || !source.endsWith(".png")) {
    throw new Error(`Unexpected preview path: ${source}`);
  }
  const output = new URL(source.replace("../assets/", "thumbs/").replace(/\.png$/, ".webp"), landing);
  const image = Bun.file(input).image();
  const { width: w, height: h } = await image.metadata();
  const thumbnail = await image
    .resize(Math.ceil(height * w / h), height, { fit: "inside", withoutEnlargement: true })
    .webp({ lossless: true })
    .bytes();
  size += await Bun.write(output, thumbnail);
}
console.log(`${sources.size} preview thumbnails, ${size} bytes`);
