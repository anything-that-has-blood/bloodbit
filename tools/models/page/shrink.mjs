// bun shrink.mjs MODELS.json OUT [final]: the shapes, the finished model and the pictures of each model, small enough for the page docs/sculpt/compare of the site, and numbers.json with the true number of triangles.
// MODELS.json: { "dragon": { "dir": "made/dragon", "drawing": "made/dragon-2.png", "glb": "made/dragon.glb" } }
// A creature with clips has also "moves": "dragon-moves.glb", and "yaw" and "at", which bring the straight body back to the angle of the drawing. `final` makes only the finished models.
import { NodeIO } from "@gltf-transform/core";
import { ALL_EXTENSIONS } from "@gltf-transform/extensions";
import { weld, simplify, prune, dedup, resample, meshopt } from "@gltf-transform/functions";
import { MeshoptEncoder, MeshoptDecoder, MeshoptSimplifier } from "meshoptimizer";
import sharp from "sharp";
import { readFileSync, statSync } from "node:fs";

await Promise.all([MeshoptEncoder.ready, MeshoptDecoder.ready, MeshoptSimplifier.ready]);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ "meshopt.encoder": MeshoptEncoder, "meshopt.decoder": MeshoptDecoder });
const out = process.argv[3];
const short = process.argv[4] === "final";
const models = JSON.parse(readFileSync(process.argv[2], "utf8"));
const triangles = (doc) => doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives()).reduce((sum, p) => sum + p.getIndices().getCount() / 3, 0);
const packed = { encoder: MeshoptEncoder, level: "high", quantizePosition: 14, quantizeTexcoord: 14, quantizeNormal: 10 };
const numbers = {};

for (const [name, m] of Object.entries(models)) {
  numbers[name] = {};
  for (const [stage, wanted] of short ? [] : [["coarse", 150000], ["dense", 400000]]) {
    const doc = await io.read(`${m.dir}/3d/${stage}.glb`);
    numbers[name][stage] = triangles(doc);
    await doc.transform(weld(), simplify({ simplifier: MeshoptSimplifier, ratio: Math.min(1, wanted / triangles(doc)), error: 0.002 }), prune(), meshopt(packed));
    await io.write(`${out}/${name}-${stage}.glb`, doc);
    console.log(name, stage, numbers[name][stage], triangles(doc), statSync(`${out}/${name}-${stage}.glb`).size);
  }
  const doc = await io.read(m.moves ?? m.glb);
  if (m.moves) {
    const scene = doc.getRoot().listScenes()[0], half = m.yaw * Math.PI / 360;
    const angle = doc.createNode("angle").setRotation([0, Math.sin(half), 0, Math.cos(half)]).setTranslation(m.at);
    for (const node of scene.listChildren()) angle.addChild(node);
    scene.addChild(angle);
    await doc.transform(resample({ tolerance: 0.0004 }));
  }
  await doc.transform(dedup());
  numbers[name].final = triangles(doc);
  const material = doc.getRoot().listMaterials()[0];
  const repack = async (texture, side, options) => texture.setImage(new Uint8Array(await sharp(texture.getImage(), { limitInputPixels: false }).resize(side, side).webp(options).toBuffer())).setMimeType("image/webp");
  await repack(material.getBaseColorTexture(), 2048, { quality: 84, smartSubsample: true });
  await repack(material.getNormalTexture(), 2048, { quality: 86, smartSubsample: true });
  await repack(material.getOcclusionTexture(), 1024, { quality: 80 });
  const { EXTTextureWebP } = await import("@gltf-transform/extensions");
  doc.createExtension(EXTTextureWebP).setRequired(true);
  await doc.transform(prune(), meshopt(packed));
  await io.write(`${out}/${name}-final.glb`, doc);
  console.log(name, "final", numbers[name].final, statSync(`${out}/${name}-final.glb`).size, doc.getRoot().listTextures().map((t) => t.getImage().length));
  if (short) continue;
  for (const [picture, file] of [["drawing", m.drawing], ["clay", `${m.dir}/clay.png`]]) await sharp(file).jpeg({ quality: 84, mozjpeg: true }).toFile(`${out}/${name}-${picture}.jpg`);
  const sides = await Promise.all(["left", "back", "right", "top"].map((side) => sharp(`${m.dir}/${side}.png`).flatten({ background: "#ffffff" }).resize(720, 720, { fit: "contain", background: "#ffffff" }).toBuffer()));
  await sharp({ create: { width: 1440, height: 1440, channels: 3, background: "#ffffff" } }).composite(sides.map((input, i) => ({ input, left: (i % 2) * 720, top: Math.floor(i / 2) * 720 }))).jpeg({ quality: 80, mozjpeg: true }).toFile(`${out}/${name}-sides.jpg`);
}
if (!short) await Bun.write(`${out}/numbers.json`, JSON.stringify(numbers, null, 1));
