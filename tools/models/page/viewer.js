// bun build viewer.js --minify --outfile ../../../docs/sculpt/viewer.js: the page that compares a drawing with its model. Its words, numbers and cameras are in docs/sculpt/words.json.
import * as THREE from "three";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { MeshoptDecoder } from "three/addons/libs/meshopt_decoder.module.js";

const { models: MODELS, captions: TEXT } = await (await fetch("words.json")).json();
const $ = (id) => document.getElementById(id);
const state = { model: "dragon", left: "drawing", right: "final", view: "side", wipe: 50, zoom: 1, x: 0, y: 0, turning: false, mesh: false, bones: false, move: "Still" };

const stage = $("stage"), over = $("over"), picture = $("picture"), line = $("line"), wait = $("wait");
const renderer = new THREE.WebGLRenderer({ antialias: true, canvas: $("canvas"), preserveDrawingBuffer: true });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFShadowMap;
const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
const sun = new THREE.DirectionalLight(0xffffff, 1);
sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
sun.shadow.normalBias = 0.004;
sun.shadow.bias = -0.0004;
sun.shadow.radius = 4;
Object.assign(sun.shadow.camera, { left: -0.8, right: 0.8, top: 0.8, bottom: -0.8, near: 0.1, far: 6 });
scene.add(sun, sun.target);
const camera = new THREE.PerspectiveCamera(30, 1, 0.02, 20);
const controls = new OrbitControls(camera, $("canvas"));
controls.enableDamping = true;
controls.minDistance = 0.25;
controls.maxDistance = 6;

const lines = new THREE.MeshBasicMaterial({ wireframe: true, transparent: true, depthWrite: false });
const loader = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
const loaded = new Map();
const boneShape = new THREE.OctahedronGeometry(1).scale(0.09, 0.5, 0.09).translate(0, 0.5, 0);
const bonePaint = new THREE.MeshBasicMaterial({ color: 0xffb000, transparent: true, opacity: 0.9, depthTest: false });
const clock = new THREE.Timer();
const ONCE = ["Bite", "Claw", "Roar", "Hit", "Die"];
let shown = null, asked = 0, queued = false, playing = null;

const shine = () => {
  const c = MODELS[state.model].camera;
  const side = new THREE.Vector3().subVectors(camera.position, controls.target).normalize();
  const right = new THREE.Vector3(0, 1, 0).cross(side).normalize();
  sun.target.position.set(...c.middle);
  sun.position.copy(sun.target.position).addScaledVector(side, 1.6).addScaledVector(right, -1.1).add(new THREE.Vector3(0, 2.0, 0));
};
const draw = () => {
  if (queued) return;
  queued = true;
  requestAnimationFrame(() => {
    queued = false;
    const moving = state.view === "side" && controls.update();
    clock.update();
    playing?.getMixer().update(Math.min(clock.getDelta(), 0.1));
    if (state.bones && shown?.userData.bones) placeBones(shown);
    shine();
    renderer.render(scene, camera);
    if (moving || state.turning || playing) draw();
  });
};
controls.addEventListener("change", draw);

const upward = new THREE.Vector3(0, 1, 0), from = new THREE.Vector3(), to = new THREE.Vector3(), scale = new THREE.Vector3(), spin = new THREE.Quaternion(), place = new THREE.Matrix4();
const placeBones = ({ userData: { bones, pairs } }) => {
  bones.parent.updateMatrixWorld(true);
  pairs.forEach(([a, b], i) => {
    from.setFromMatrixPosition(a.matrixWorld);
    to.setFromMatrixPosition(b.matrixWorld).sub(from);
    const long = to.length();
    bones.setMatrixAt(i, place.compose(from, spin.setFromUnitVectors(upward, to.normalize()), scale.set(Math.min(long, 0.09), long, Math.min(long, 0.09))));
  });
  bones.instanceMatrix.needsUpdate = true;
};
const play = (name) => {
  const clip = shown?.animations.find((a) => a.name === name);
  const before = playing;
  playing = null;
  if (!clip) { shown?.userData.mixer?.stopAllAction(); draw(); return; }
  const { mixer } = shown.userData, once = ONCE.includes(name), next = mixer.clipAction(clip);
  next.reset().setLoop(once ? THREE.LoopOnce : THREE.LoopRepeat, Infinity).setEffectiveWeight(1).play();
  next.clampWhenFinished = true;
  if (before && before !== next && before.getMixer() === mixer) next.crossFadeFrom(before, 0.25, false);
  playing = next;
  clock.update();
  draw();
};
const settle = ({ action }) => {
  if (action !== playing || action.getClip().name === "Die") return;
  state.move = "Idle";
  press();
  play("Idle");
};

const clay = (map) => new THREE.MeshStandardMaterial({ color: 0x8d8d8d, roughness: 0.62, metalness: 0, normalMap: map?.normalMap ?? null, aoMap: map?.aoMap ?? null });
const fetchFile = async (model, file) => {
  const id = `${model}-${file}`;
  if (!loaded.has(id)) {
    const { scene: root, animations } = await loader.loadAsync(`${id}.glb`);
    root.traverse((o) => {
      if (!o.isMesh) return;
      o.castShadow = o.receiveShadow = true;
      if (!o.geometry.attributes.normal) o.geometry.computeVertexNormals();
      if (file === "final") {
        for (const map of [o.material.map, o.material.normalMap]) map.anisotropy = 8;
        o.userData.painted = o.material;
        o.userData.clay = clay(o.material);
      } else o.material = clay();
    });
    const meshes = [];
    root.traverse((o) => { if (o.isMesh) meshes.push(o); });
    for (const mesh of meshes) {
      for (const material of [mesh.material, mesh.userData.clay]) if (material) Object.assign(material, { polygonOffset: true, polygonOffsetFactor: 1, polygonOffsetUnits: 1 });
      const over = mesh.isSkinnedMesh ? new THREE.SkinnedMesh(mesh.geometry, lines) : new THREE.Mesh(mesh.geometry, lines);
      if (mesh.isSkinnedMesh) {
        over.bind(mesh.skeleton, mesh.bindMatrix);
        over.frustumCulled = mesh.frustumCulled = false;
        const pairs = mesh.skeleton.bones.flatMap((bone) => bone.children.filter((child) => child.isBone).map((child) => [bone, child]));
        const bones = new THREE.InstancedMesh(boneShape, bonePaint, pairs.length);
        Object.assign(bones, { frustumCulled: false, renderOrder: 9, visible: false });
        bones.userData.lines = true;
        root.add(bones);
        const mixer = new THREE.AnimationMixer(root);
        mixer.addEventListener("finished", settle);
        root.animations = animations;
        Object.assign(root.userData, { mixer, bones, pairs });
      }
      over.userData.lines = true;
      over.visible = false;
      mesh.add(over);
    }
    loaded.set(id, root);
  }
  return loaded.get(id);
};
const forget = (model) => {
  for (const [id, root] of loaded) if (!id.startsWith(`${model}-`)) {
    root.traverse((o) => {
      if (!o.isMesh || o.userData.lines) return;
      for (const material of [o.material, o.userData.painted, o.userData.clay]) if (material) {
        for (const value of Object.values(material)) if (value?.isTexture) value.dispose();
        material.dispose();
      }
      o.geometry.dispose();
      o.skeleton?.dispose();
    });
    root.userData.bones?.dispose();
    loaded.delete(id);
  }
};

const aim = () => {
  const c = MODELS[state.model].camera;
  camera.fov = c.fov;
  camera.position.set(...c.eye);
  controls.target.set(...c.target);
  controls.update();
};
const look = (angle) => {
  aim();
  const back = new THREE.Vector3().subVectors(camera.position, controls.target);
  const middle = new THREE.Vector3(...MODELS[state.model].camera.middle);
  if (angle === "top") back.applyAxisAngle(new THREE.Vector3(0, 1, 0).cross(back).normalize(), -1.1);
  else back.applyAxisAngle(new THREE.Vector3(0, 1, 0), angle * Math.PI / 180);
  if (angle !== 0) controls.target.copy(middle);
  camera.position.copy(controls.target).add(back.multiplyScalar(angle === 0 ? 1 : 1.3));
  controls.update();
  draw();
};

const fit = () => {
  const c = MODELS[state.model].camera, wide = stage.clientWidth, high = stage.clientHeight;
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.setSize(wide, high, false);
  camera.aspect = wide / high;
  camera.clearViewOffset();
  if (state.view === "wipe") camera.setViewOffset(wide * state.zoom, high * state.zoom, -state.x * wide, -state.y * high, wide, high);
  camera.updateProjectionMatrix();
  const moved = `translate(${state.x * 100}%, ${state.y * 100}%) scale(${state.zoom})`;
  picture.style.transform = $("overPicture").style.transform = moved;
  over.style.clipPath = `inset(0 ${100 - state.wipe}% 0 0)`;
  line.style.left = `${state.wipe}%`;
  document.documentElement.style.setProperty("--ratio", String(c.width / c.height));
  draw();
};
const zoomAt = (px, py, factor) => {
  const next = Math.min(8, Math.max(1, state.zoom * factor)), k = next / state.zoom;
  state.x = Math.min(0, Math.max(1 - next, px - (px - state.x) * k));
  state.y = Math.min(0, Math.max(1 - next, py - (py - state.y) * k));
  state.zoom = next;
  fit();
};
const unzoom = () => Object.assign(state, { zoom: 1, x: 0, y: 0 });
for (const box of [$("frame"), stage]) {
  const place = (e) => { const r = box.getBoundingClientRect(); return [(e.clientX - r.left) / r.width, (e.clientY - r.top) / r.height]; };
  const flat = () => box !== stage || state.view === "wipe";
  box.addEventListener("wheel", (e) => {
    if (!flat()) return;
    e.preventDefault(); e.stopPropagation();
    zoomAt(...place(e), Math.exp(-e.deltaY * 0.0016));
  }, { passive: false, capture: true });
  let from = null, wiping = false;
  box.addEventListener("pointerdown", (e) => {
    if (!flat()) return;
    e.preventDefault(); e.stopPropagation();
    from = place(e); box.setPointerCapture(e.pointerId);
    wiping = box === stage && (state.zoom === 1 || Math.abs(from[0] * 100 - state.wipe) < 3);
    if (wiping) { state.wipe = from[0] * 100; fit(); }
  }, { capture: true });
  box.addEventListener("pointermove", (e) => {
    if (!from) return;
    const to = place(e);
    if (wiping) state.wipe = Math.min(100, Math.max(0, to[0] * 100));
    else { state.x = Math.min(0, Math.max(1 - state.zoom, state.x + to[0] - from[0])); state.y = Math.min(0, Math.max(1 - state.zoom, state.y + to[1] - from[1])); }
    from = to; fit();
  });
  for (const end of ["pointerup", "pointercancel"]) box.addEventListener(end, () => { from = null; });
  box.addEventListener("dblclick", () => { if (flat()) { unzoom(); fit(); } });
}

const press = () => {
  for (const b of document.querySelectorAll("[data-set]")) {
    const [key, value] = b.dataset.set.split(":");
    b.setAttribute("aria-pressed", String(state[key] === value));
    if (value === "sides") b.disabled = state.view === "wipe";
    if (key === "move") b.hidden = value !== "Still" && !MODELS[state.model].moves?.includes(value);
  }
  $("mesh").setAttribute("aria-pressed", String(state.mesh));
  $("bones").setAttribute("aria-pressed", String(state.bones));
  $("moves").hidden = !MODELS[state.model].moves;
};
const show = async () => {
  const mine = ++asked, m = MODELS[state.model];
  if (state.view === "wipe" && state.left === "sides") state.left = "drawing";
  if (!["Still", ...(m.moves ?? [])].includes(state.move)) state.move = m.moves ? "Idle" : "Still";
  press();
  document.body.dataset.view = state.view;
  controls.enabled = state.view === "side";
  picture.src = $("overPicture").src = `${state.model}-${state.left}.jpg`;
  scene.background = new THREE.Color(`rgb(${state.left === "drawing" ? m.camera.back.join(",") : "255,255,255"})`);
  $("leftText").innerHTML = TEXT.left[state.left];
  $("rightText").innerHTML = TEXT.right[state.right].replace("{n}", m.numbers[state.right === "clay" ? "final" : state.right].toLocaleString("en-GB"));
  if (state.mesh) $("rightText").innerHTML += TEXT.mesh[state.right];
  if (m.moves && (state.bones || state.move !== "Still")) $("rightText").innerHTML += TEXT.bones.replace("{n}", m.numbers.bones) + (m.bones ? ` ${m.bones}` : "");
  $("words").textContent = m.words;
  $("good").textContent = m.good;
  $("weak").textContent = m.weak;
  fit();
  const file = state.right === "clay" ? "final" : state.right;
  wait.hidden = loaded.has(`${state.model}-${file}`);
  wait.textContent = "Loading the model";
  const root = await fetchFile(state.model, file).catch(() => null);
  if (!root) { if (mine === asked) wait.textContent = "The model did not load. Choose it again."; return; }
  if (mine !== asked) return;
  if (shown && shown !== root) { play("Still"); scene.remove(shown); }
  forget(state.model);
  shown = root;
  if (root.userData.bones) root.userData.bones.visible = state.bones;
  if ((playing?.getClip().name ?? "Still") !== state.move) play(state.move);
  root.traverse((o) => { if (o.isMesh && !o.userData.lines && file === "final") o.material = state.right === "clay" ? o.userData.clay : o.userData.painted; });
  const grey = state.right !== "final";
  scene.environmentIntensity = grey ? 0.42 : 0.62;
  sun.intensity = grey ? 2.4 : 1.4;
  scene.add(root);
  root.traverse((o) => { if (o.userData.lines && !o.isInstancedMesh) o.visible = state.mesh; });
  lines.color.set(grey ? 0x0b2a6b : 0xffffff);
  lines.opacity = grey ? 0.6 : 0.5;
  wait.hidden = true;
  draw();
  document.body.dataset.ready = `${state.model}-${state.right}-${state.view}`;
};

const turn = (on) => { state.turning = controls.autoRotate = on; $("turn").setAttribute("aria-pressed", String(on)); draw(); };
for (const b of document.querySelectorAll("[data-set]")) b.addEventListener("click", () => {
  const [key, value] = b.dataset.set.split(":");
  state[key] = value;
  if (key === "move") {
    if (state.right !== "clay") state.right = "final";
    if (shown?.animations.length) play(value);
  }
  if (key === "right" && ["coarse", "dense"].includes(value)) Object.assign(state, { move: "Still", bones: false });
  if (key === "model" || key === "view") { unzoom(); turn(false); aim(); }
  show();
});
for (const b of document.querySelectorAll("[data-look]")) b.addEventListener("click", () => { turn(false); look(b.dataset.look === "top" ? "top" : Number(b.dataset.look)); });
$("mesh").addEventListener("click", () => { state.mesh = !state.mesh; show(); });
$("bones").addEventListener("click", () => {
  state.bones = !state.bones;
  if (state.bones && state.right !== "clay") state.right = "final";
  show();
});
$("turn").addEventListener("click", () => turn(!state.turning));
new ResizeObserver(fit).observe(stage);
aim();
show();
