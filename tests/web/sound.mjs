// SPDX-License-Identifier: AGPL-3.0-or-later
// Usage: build the site to OUT, add ztk.js, webgpu.js, and lamplighter.wasm
// to OUT/play, serve OUT, then: node tests/web/sound.mjs CHROMIUM URL/play/
// CDP check: the play page reads app(sfx), and the Sound button starts an AudioContext.
import { spawn } from "node:child_process";
const [chrome, url] = process.argv.slice(2);
const p = spawn(chrome, ["--headless=new", "--no-sandbox", "--remote-debugging-port=9333", "--user-data-dir=" + process.cwd() + "/prof", "--enable-unsafe-swiftshader", "about:blank"], { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let ws; for (let i = 0; i < 50 && !ws; i++) { try { const l = await (await fetch("http://127.0.0.1:9333/json")).json(); const t = l.find((x) => x.type === "page"); if (t) ws = new WebSocket(t.webSocketDebuggerUrl); } catch {} await sleep(200); }
if (ws.readyState !== 1) await new Promise((r) => ws.addEventListener("open", r));
let id = 0; const wait = new Map();
ws.addEventListener("message", (e) => { const m = JSON.parse(e.data); if (wait.has(m.id)) { wait.get(m.id)(m); wait.delete(m.id); } });
const send = (method, params = {}) => new Promise((r) => { const i = ++id; wait.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const ev = async (expr) => (await send("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;
await send("Page.enable");
// Count the AudioContexts and the oscillators that start.
await send("Page.addScriptToEvaluateOnNewDocument", { source: `window.__osc=0;window.__ctx=0;const A=window.AudioContext;window.AudioContext=class extends A{constructor(...a){super(...a);window.__ctx++;}};const s=OscillatorNode.prototype.start;OscillatorNode.prototype.start=function(...a){window.__osc++;return s.apply(this,a)};const b=AudioBufferSourceNode.prototype.start;AudioBufferSourceNode.prototype.start=function(...a){window.__osc++;return b.apply(this,a)};` });
await send("Page.navigate", { url });
let ok = false; for (let i = 0; i < 100 && !ok; i++) { await sleep(300); ok = await ev("!!window.lamplighter"); }
console.log("mounted", ok, await ev("document.getElementById('status')?.textContent ?? ''"));
const click = async (sel) => { const r = await ev(`(()=>{const b=document.querySelector('${sel}').getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2]})()`); for (const type of ["mousePressed", "mouseReleased"]) await send("Input.dispatchMouseEvent", { type, x: r[0], y: r[1], button: "left", clickCount: 1 }); };
await click("#fx");
console.log("fx button", await ev("document.getElementById('fx').textContent"), "ctx", await ev("window.__ctx"));
await ev("window.lamplighter.eval('lappend ::app(sfx) jump land'); 0");
await sleep(500);
console.log("sfx after a frame", JSON.stringify(await ev("window.lamplighter.eval('set ::app(sfx)').result")), "voices", await ev("window.__osc"));
await click("#music");
await ev("window.lamplighter.eval('set ::app(music) title'); 0");
await sleep(800);
console.log("music button", await ev("document.getElementById('music').textContent"), "voices", await ev("window.__osc"));
p.kill(); process.exit(0);
