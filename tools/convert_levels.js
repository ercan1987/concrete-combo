// Wandelt die 10 Level der HTML5-Version (classic/js/levels.js) in Godot-Szenen um (godot/scenes/levels/*.tscn).
// Aufruf: node tools/convert_levels.js
const fs = require('fs'), path = require('path'), vm = require('vm');
const ROOT = path.join(__dirname, '..');
const ctx = { console, Math, Object, Array, JSON, String, Number, Set, Map };
vm.createContext(ctx);
const src = fs.readFileSync(path.join(ROOT, 'classic/js/core.js'), 'utf8').replace(/^function mk[\s\S]*?\n/m, '') + '\n' +
  fs.readFileSync(path.join(ROOT, 'classic/js/levels.js'), 'utf8') + '\nthis.LEVELS=LEVELS;';
vm.runInContext(src, ctx);
const LEVELS = ctx.LEVELS;

const DECOR_LIGHTS = { lamp: 1, neon: 1, furnace: 1 };
const f = v => Number.isInteger(v) ? String(v) : String(Math.round(v * 1000) / 1000);
const qs = s => JSON.stringify(String(s));
const col = h => { h = h.replace('#', ''); const r = parseInt(h.slice(0, 2), 16) / 255, g = parseInt(h.slice(2, 4), 16) / 255, b = parseInt(h.slice(4, 6), 16) / 255; return `Color(${f(r)}, ${f(g)}, ${f(b)}, 1)`; };
const col8 = a => `Color(${f(a[0] / 255)}, ${f(a[1] / 255)}, ${f(a[2] / 255)}, 1)`;

function record(def) {
  // Liste von Einträgen {cat, type, props, group}
  const out = []; let group = null;
  const push = (cat, type, props) => { const e = { cat, type, props, group }; out.push(e); return e; };
  const ramp = (x, y, w, h, dir, H, kind, o) => push('ramp', 'SkateRamp', { x, y, w, h, dir, H, kind, mat: (o && o.mat) || '', tag: (o && o.tag) || '' });
  const B = {
    qp(x, y, w, h, dir, H, o) { ramp(x, y, w, h, dir, H || 40, 'quarter', o); return B; },
    bank(x, y, w, h, dir, H, o) { ramp(x, y, w, h, dir, H || 40, 'bank', o); return B; },
    kicker(x, y, w, h, dir, H, o) { ramp(x, y, w, h, dir, H || 16, 'kicker', o); return B; },
    stairs(x, y, w, h, dir, H) { ramp(x, y, w, h, dir, H, 'stairs'); return B; },
    box(x, y, w, h, H, kind, o) { o = o || {}; push('obj', 'SkateBox', { x, y, w, h, H, kind: kind || 'ledge', tag: o.tag || '', color: o.color || 0, label: o.label || '', side: o.side || 'n' }); return B; },
    rail(x1, y1, x2, y2, h, o) { o = o || {}; push('obj', 'SkateRail', { x: x1, y: y1, ex: x2 - x1, ey: y2 - y1, h, kind: o.kind || 'rail', tag: o.tag || '' }); return B; },
    zone(x, y, w, h, mat) { push('ground', 'SkateZone', { x, y, w, h, mat }); return B; },
    decor(kind, x, y, o) { o = o || {}; push('obj', 'SkateDecor', { x, y, kind, c: o.c || 0, text: o.text || '', col: o.col || '' }); return B; },
    light(x, y, r, c) { push('light', 'SkateLight', { x, y, r: r || 130, c: c || [255, 220, 150] }); return B; },
    paint(x, y, w, h, c, dash) { push('ground', 'SkatePaint', { x, y, w, h, c, dash: !!dash }); return B; },
    rectLine(x, y, w, h, c, t, dash) { t = t || 2; const g = group; if (!g) group = { name: 'Markierung', x, y, cat: 'ground' }; B.paint(x, y, w, t, c, dash).paint(x, y + h - t, w, t, c, dash).paint(x, y, t, h, c, dash).paint(x + w - t, y, t, h, c, dash); group = g; return B; },
    text() { return B; },
    decal(kind, x, y, o) { o = o || {}; push('ground', 'SkateDecal', { x, y, kind, text: o.text || '', c: o.c || 0, s: o.s || 3, len: o.len || 80 }); return B; },
    halfpipe(x, y, len, wid, H, deck, o) {
      H = H || 40; const d = H + 4; deck = deck == null ? 48 : deck; o = o || {};
      group = { name: 'Halfpipe', x, y, cat: 'obj' };
      B.qp(x, y, d, wid, 'W', H, { tag: o.tag }).qp(x + len - d, y, d, wid, 'E', H, { tag: o.tag });
      if (deck) { B.box(x - deck, y, deck, wid, H, 'deck'); B.box(x + len, y, deck, wid, H, 'deck'); }
      B.zone(x + d, y, len - 2 * d, wid, o.floor || 'wood'); group = null; return B;
    },
    funbox(x, y, w, h, H, sides, o) {
      group = { name: 'Funbox', x, y, cat: 'obj' };
      B.box(x, y, w, h, H, 'funbox', o); const k = 40;
      if (sides.includes('w')) B.kicker(x - k, y + 8, k, h - 16, 'E', H);
      if (sides.includes('e')) B.kicker(x + w, y + 8, k, h - 16, 'W', H);
      if (sides.includes('s')) B.kicker(x + 8, y + h, w - 16, k, 'N', H);
      group = null; return B;
    },
    bowl(x, y, w, h, H, o) {
      const d = H + 4; o = o || {}; group = { name: 'Bowl', x, y, cat: 'obj' };
      B.qp(x, y, w, d, 'N', H, { tag: o.tag }).qp(x, y, d, h, 'W', H, { tag: o.tag }).qp(x + w - d, y, d, h, 'E', H, { tag: o.tag });
      B.zone(x, y, w, h, o.floor || 'smooth'); group = null; return B;
    }
  };
  def.build(B);
  return out;
}

const SCRIPTS = { SkateLevel: 'level', SkateRamp: 'ramp', SkateBox: 'box', SkateRail: 'rail', SkateZone: 'zone', SkateDecor: 'decor', SkateLight: 'light', SkatePaint: 'paint', SkateDecal: 'decal', SkatePickup: 'pickup', SkateGap: 'gap', SkateGoal: 'goal' };
const NAMES = { SkateRamp: p => ({ quarter: 'Quarterpipe', bank: 'Bank', kicker: 'Kicker', stairs: 'Treppe' }[p.kind]), SkateBox: p => p.kind[0].toUpperCase() + p.kind.slice(1),
  SkateRail: p => ({ rail: 'Rail', pipe: 'Rohr', log: 'Baumstamm' }[p.kind]), SkateZone: p => 'Zone_' + p.mat, SkateDecor: p => p.kind[0].toUpperCase() + p.kind.slice(1),
  SkateLight: () => 'Licht', SkatePaint: () => 'Markierung', SkateDecal: p => p.kind[0].toUpperCase() + p.kind.slice(1) };

function props(type, p, ox, oy) {
  const L = [`position = Vector2(${f(p.x - ox)}, ${f(p.y - oy)})`];
  switch (type) {
    case 'SkateRamp': L.push(`size = Vector2i(${p.w}, ${p.h})`, `dir = ${qs(p.dir)}`, `height = ${p.H}`, `kind = ${qs(p.kind)}`); if (p.mat) L.push(`mat = ${qs(p.mat)}`); if (p.tag) L.push(`tag = ${qs(p.tag)}`); break;
    case 'SkateBox': L.push(`size = Vector2i(${p.w}, ${p.h})`, `height = ${p.H}`, `kind = ${qs(p.kind)}`); if (p.tag) L.push(`tag = ${qs(p.tag)}`); if (p.color) L.push(`color = ${p.color}`); if (p.label) L.push(`label = ${qs(p.label)}`); if (p.side !== 'n') L.push(`side = ${qs(p.side)}`); break;
    case 'SkateRail': L.push(`end = Vector2i(${p.ex}, ${p.ey})`, `height = ${p.h}`, `kind = ${qs(p.kind)}`); if (p.tag) L.push(`tag = ${qs(p.tag)}`); break;
    case 'SkateZone': L.push(`size = Vector2i(${p.w}, ${p.h})`, `surface = ${qs(p.mat)}`); break;
    case 'SkateDecor': L.push(`kind = ${qs(p.kind)}`); if (p.c) L.push(`variant = ${p.c}`); if (p.text) L.push(`text = ${qs(p.text)}`); if (p.col) L.push(`neon_color = ${col(p.col)}`); break;
    case 'SkateLight': L.push(`radius = ${p.r}`, `color = ${col8(p.c)}`); break;
    case 'SkatePaint': L.push(`size = Vector2i(${p.w}, ${p.h})`, `color = ${col(p.c)}`); if (p.dash) L.push('dashed = true'); break;
    case 'SkateDecal': L.push(`kind = ${qs(p.kind)}`); if (p.kind === 'graffiti') L.push(`text = ${qs(p.text || 'SK8')}`, `color = ${p.c}`, `scale_px = ${p.s}`); if (p.kind === 'tracks') L.push(`length = ${p.len}`); break;
  }
  return L;
}

function convert(def, idx) {
  const items = record(def);
  const ext = [], sub = [], nodes = [];
  const sid = k => k;
  for (const [cls, file] of Object.entries(SCRIPTS)) ext.push(`[ext_resource type="Script" path="res://scripts/level/${file}.gd" id="${file}"]`);
  // Ziele
  const goalIds = [];
  def.goals.forEach((g, i) => {
    const id = 'goal_' + (i + 1); goalIds.push(id);
    sub.push(`[sub_resource type="Resource" id="${id}"]\nscript = ExtResource("goal")\nid = ${qs(g.id)}\ntype = ${qs(g.t)}\nvalue = ${f(g.v || 0)}\ntag = ${qs(g.tag || '')}\ntext = ${qs(g.text)}\ncash = ${g.cash}`);
  });
  const name = def.name;
  nodes.push(`[node name=${qs(def.id[0].toUpperCase() + def.id.slice(1))} type="Node2D"]\nscript = ExtResource("level")\nlevel_id = ${qs(def.id)}\ndisplay_name = ${qs(name)}\ntheme = ${qs(def.theme)}\nsize = Vector2i(${def.w}, ${def.h})` +
    (def.wallText ? `\nwall_text = ${qs(def.wallText)}` : '') + (def.wallTextX ? `\nwall_text_x = ${def.wallTextX}` : '') +
    `\ncollect_name = ${qs(def.coll.name)}\ncollect_icon = ${qs(def.coll.icon)}\ngoals = Array[ExtResource("goal")]([${goalIds.map(i => `SubResource("${i}")`).join(', ')}])`);
  nodes.push(`[node name="Start" type="Marker2D" parent="."]\nposition = Vector2(${f(def.start[0])}, ${f(def.start[1])})` + (def.start[2] ? `\nrotation = ${f(def.start[2])}` : ''));
  nodes.push(`[node name="Ground" type="Node2D" parent="."]`, `[node name="Ramps" type="Node2D" parent="."]`, `[node name="Objects" type="Node2D" parent="."]\ny_sort_enabled = true`, `[node name="Lights" type="Node2D" parent="."]`, `[node name="Pickups" type="Node2D" parent="."]\ny_sort_enabled = true`, `[node name="Gaps" type="Node2D" parent="."]`);
  const used = {};
  const uname = (parent, base) => { const k = parent + '/' + base; used[k] = (used[k] || 0) + 1; return used[k] > 1 ? base + used[k] : base; };
  const groups = new Map();
  for (const it of items) {
    let parent = it.cat === 'ramp' ? 'Ramps' : it.cat === 'ground' ? 'Ground' : it.cat === 'light' ? 'Lights' : 'Objects', ox = 0, oy = 0;
    if (it.group) {
      if (!groups.has(it.group)) {
        const gp = it.group.cat === 'ground' ? 'Ground' : 'Objects';
        const gn = uname(gp, it.group.name);
        nodes.push(`[node name=${qs(gn)} type="Node2D" parent=${qs(gp)}]\nposition = Vector2(${f(it.group.x)}, ${f(it.group.y)})` + (gp === 'Objects' ? '\ny_sort_enabled = true' : ''));
        groups.set(it.group, gp + '/' + gn);
      }
      parent = groups.get(it.group); ox = it.group.x; oy = it.group.y;
    }
    let base = NAMES[it.type](it.props);
    if (it.props.tag && it.type !== 'SkateBox') base += '_' + it.props.tag;
    else if (it.props.tag && it.type === 'SkateBox') base += '_' + it.props.tag;
    const nm = uname(parent, base.replace(/[^A-Za-z0-9_äöüÄÖÜß]/g, '_'));
    nodes.push(`[node name=${qs(nm)} type="Node2D" parent=${qs(parent)}]\nscript = ExtResource("${SCRIPTS[it.type]}")\n` + props(it.type, it.props, ox, oy).join('\n'));
  }
  // Sammelobjekte
  for (const k of 'SKATE') { const q = def.letters[k]; nodes.push(`[node name="Buchstabe_${k}" type="Node2D" parent="Pickups"]\nscript = ExtResource("pickup")\nposition = Vector2(${q[0]}, ${q[1]})\nletter = ${qs(k)}\nz = ${q[2]}`); }
  def.coll.pos.forEach((q, i) => nodes.push(`[node name="Sammelobjekt${i + 1}" type="Node2D" parent="Pickups"]\nscript = ExtResource("pickup")\nposition = Vector2(${q[0]}, ${q[1]})\nkind = "collectible"\nz = ${q[2]}`));
  nodes.push(`[node name="Tape" type="Node2D" parent="Pickups"]\nscript = ExtResource("pickup")\nposition = Vector2(${def.tape[0]}, ${def.tape[1]})\nkind = "tape"\nz = ${def.tape[2]}`);
  // Gaps (Paare aus both() zusammenfassen)
  const gaps = def.gaps.slice(); const gused = {};
  for (let i = 0; i < gaps.length; i++) {
    const g = gaps[i], n = gaps[i + 1];
    const both = n && n.name === g.name && JSON.stringify(n.a) === JSON.stringify(g.b) && JSON.stringify(n.b) === JSON.stringify(g.a);
    const nm = g.name.replace(/[^A-Za-z0-9äöüÄÖÜß]/g, '_'); gused[nm] = (gused[nm] || 0) + 1;
    nodes.push(`[node name=${qs('Gap_' + nm + (gused[nm] > 1 ? gused[nm] : ''))} type="Node2D" parent="Gaps"]\nscript = ExtResource("gap")\ngap_name = ${qs(g.name)}\npoints = ${g.pts}\ntakeoff = Rect2i(${g.a.join(', ')})\nlanding = Rect2i(${g.b.join(', ')})` + (both ? '\nboth_ways = true' : ''));
    if (both) i++;
  }
  return `[gd_scene format=3]\n\n${ext.join('\n')}\n\n${sub.join('\n\n')}\n\n${nodes.join('\n\n')}\n`;
}

const outDir = path.join(ROOT, 'godot/scenes/levels');
fs.mkdirSync(outDir, { recursive: true });
LEVELS.forEach((def, i) => { fs.writeFileSync(path.join(outDir, def.id + '.tscn'), convert(def, i)); console.log(def.id, def.name); });
