.pragma library

// The maths and the facts behind the Motion editor, with no QML in it (node can test it:
// scripts/tests/motion-curves.test.js).
//
// Hyprland's side follows Hyprland 0.57.2 and hyprutils exactly: a bezier is baked into 255
// points and read by binary search (CBezierCurve), a spring is solved in closed form on real
// time (advanceSpring) and ends within 0.001 of its target. So a preview here moves the way
// the real animation will, to the frame.

// ── the animation tree (wiki.hypr.land/configuring/core/animations, and the tree Hyprland
// builds in src/config/shared/animation/AnimationTree.cpp) ──
// kind: which styles the leaf takes ("" = none)
const LEAVES = [
    { name: "global", parent: "", label: "Everything", kind: "", help: "The root: every animation that has no values of its own takes these." },
    { name: "windows", parent: "global", label: "Windows", kind: "window", help: "Windows opening, closing and moving." },
    { name: "windowsIn", parent: "windows", label: "Window opens", kind: "window", help: "A window opening." },
    { name: "windowsOut", parent: "windows", label: "Window closes", kind: "window", help: "A window closing." },
    { name: "windowsMove", parent: "windows", label: "Window moves", kind: "", help: "Everything in between: moving, dragging, resizing." },
    { name: "layers", parent: "global", label: "Layers", kind: "layer", help: "Layer surfaces: bars, launchers, notifications, the shells' own panels." },
    { name: "layersIn", parent: "layers", label: "Layer opens", kind: "layer", help: "A layer surface opening." },
    { name: "layersOut", parent: "layers", label: "Layer closes", kind: "layer", help: "A layer surface closing." },
    { name: "fade", parent: "global", label: "Fades", kind: "", help: "Every fade." },
    { name: "fadeIn", parent: "fade", label: "Window fades in", kind: "", help: "The fade in of a window opening." },
    { name: "fadeOut", parent: "fade", label: "Window fades out", kind: "", help: "The fade out of a window closing." },
    { name: "fadeSwitch", parent: "fade", label: "Focus change", kind: "", help: "Changing the active window, and its opacity." },
    { name: "fadeShadow", parent: "fade", label: "Shadow on focus", kind: "", help: "The shadow changing with the active window." },
    { name: "fadeGlow", parent: "fade", label: "Glow on focus", kind: "", help: "The glow changing with the active window." },
    { name: "fadeDim", parent: "fade", label: "Dimming", kind: "", help: "Inactive windows dimming." },
    { name: "fadeLayers", parent: "fade", label: "Layer fades", kind: "", help: "Fades on layer surfaces." },
    { name: "fadeLayersIn", parent: "fadeLayers", label: "Layer fades in", kind: "", help: "The fade in of a layer opening." },
    { name: "fadeLayersOut", parent: "fadeLayers", label: "Layer fades out", kind: "", help: "The fade out of a layer closing." },
    { name: "fadePopups", parent: "fade", label: "Popup fades", kind: "", help: "Fades on Wayland popups (menus, tooltips)." },
    { name: "fadePopupsIn", parent: "fadePopups", label: "Popup fades in", kind: "", help: "A popup opening." },
    { name: "fadePopupsOut", parent: "fadePopups", label: "Popup fades out", kind: "", help: "A popup closing." },
    { name: "fadeDpms", parent: "fade", label: "Screen off / on", kind: "", help: "The fade when the screen turns off or on (DPMS)." },
    { name: "border", parent: "global", label: "Border colour", kind: "", help: "The border's colour switching between active and inactive." },
    { name: "borderangle", parent: "global", label: "Border angle", kind: "angle", help: "The border gradient's angle turning." },
    { name: "shadowangle", parent: "global", label: "Shadow angle", kind: "angle", help: "The shadow gradient's angle turning." },
    { name: "glowangle", parent: "global", label: "Glow angle", kind: "angle", help: "The glow gradient's angle turning." },
    { name: "workspaces", parent: "global", label: "Workspaces", kind: "workspace", help: "Switching workspaces." },
    { name: "workspacesIn", parent: "workspaces", label: "Workspace comes in", kind: "workspace", help: "The workspace you switch to." },
    { name: "workspacesOut", parent: "workspaces", label: "Workspace goes out", kind: "workspace", help: "The workspace you leave." },
    { name: "specialWorkspace", parent: "workspaces", label: "Special workspace", kind: "workspace", help: "Showing and hiding a special workspace (scratchpads)." },
    { name: "specialWorkspaceIn", parent: "specialWorkspace", label: "Special comes in", kind: "workspace", help: "A special workspace showing." },
    { name: "specialWorkspaceOut", parent: "specialWorkspace", label: "Special goes out", kind: "workspace", help: "A special workspace hiding." },
    { name: "zoomFactor", parent: "global", label: "Screen zoom", kind: "", help: "The screen zooming (cursor zoom_factor)." },
    { name: "monitorAdded", parent: "global", label: "Monitor added", kind: "", help: "The zoom when a monitor is plugged in." },
]

const PARENT = {}
const LEAF = {}
for (const l of LEAVES) { PARENT[l.name] = l.parent; LEAF[l.name] = l }

// how deep a leaf sits (global = 0)
function depth(name) { let d = 0; for (let p = PARENT[name]; p; p = PARENT[p]) d++; return d }

// what Hyprland uses when nothing sets a leaf (AnimationTree.cpp reset())
const BUILTIN_LEAVES = {
    global: { enabled: true, speed: 8, curve: "default", style: "" },
    borderangle: { enabled: false, speed: 1, curve: "default", style: "" },
    shadowangle: { enabled: false, speed: 1, curve: "default", style: "" },
    glowangle: { enabled: false, speed: 1, curve: "default", style: "" },
}

// curves Hyprland always has (hyprutils' "default", Hyprland's "linear")
const BUILTIN_CURVES = {
    default: { type: "bezier", p: [0, 0.75, 0.15, 1] },
    linear: { type: "bezier", p: [0, 0, 1, 1] },
}

// a leaf's values as Hyprland resolves them: its own, else the nearest parent's (or built-in)
function effective(doc, name) {
    for (let n = name; n; n = PARENT[n]) {
        const own = doc.leaves[n]
        if (own) return Object.assign({}, own, { from: n })
        if (BUILTIN_LEAVES[n]) return Object.assign({}, BUILTIN_LEAVES[n], { from: "" })
    }
    return Object.assign({}, BUILTIN_LEAVES.global, { from: "" })
}

// a curve by name: the document's own, else a built-in one (null if neither)
function curveOf(doc, name) {
    return (doc.curves && doc.curves[name]) || BUILTIN_CURVES[name] || null
}

// ── styles ── what each kind of leaf takes, from the docs and styleValidInConfigVar()
const STYLES = {
    window: ["slide", "popin", "gnomed"],
    layer: ["slide", "popin", "fade"],
    workspace: ["slide", "slidevert", "fade", "slidefade", "slidefadevert"],
    angle: ["once", "loop"],
}
const SIDES = ["", "top", "bottom", "left", "right"]   // "" = Hyprland picks the side

// "popin 87%" → { base: "popin", side: "", percent: 87 }; "slide left" → side "left"
function parseStyle(style) {
    const parts = String(style || "").trim().split(/\s+/).filter(s => s !== "")
    const out = { base: parts[0] || "", side: "", percent: -1 }
    for (const p of parts.slice(1)) {
        if (/^\d+(\.\d+)?%$/.test(p)) out.percent = Math.round(parseFloat(p))
        else if (SIDES.indexOf(p) > 0) out.side = p
    }
    if (out.base === "gnome") out.base = "gnomed"
    return out
}

// which extra a style takes: "percent" (popin's start size, a workspace slide's distance),
// "side" (a window or layer slide), or "" (none)
function styleExtra(kind, base) {
    if (base === "popin") return "percent"
    if (kind === "workspace" && base !== "fade") return "percent"
    if ((kind === "window" || kind === "layer") && base === "slide") return "side"
    return ""
}

// the style string Hyprland takes; percent < 0 or side "" leave the extra out (its default)
function formatStyle(kind, base, side, percent) {
    if (!base) return ""
    const extra = styleExtra(kind, base)
    if (extra === "percent" && percent >= 0) return base + " " + Math.round(percent) + "%"
    if (extra === "side" && side) return base + " " + side
    return base
}

// what a style's extra means, in words, for the leaf it is on
function percentLabel(base) { return base === "popin" ? "Starts at" : "Moves" }
function defaultPercent(base) { return base === "popin" ? 80 : 100 }

// is this style valid on this leaf (the same test Hyprland runs)
function styleValid(name, style) {
    const kind = LEAF[name] ? LEAF[name].kind : ""
    if (!style) return true
    if (!kind) return false
    return STYLES[kind].indexOf(parseStyle(style).base) >= 0
}

// ── Hyprland's bezier ── (hyprutils CBezierCurve)
const BAKED = 255

function cubic(t, a, b, c, d) {
    const u = 1 - t
    return u * u * u * a + 3 * t * u * u * b + 3 * t * t * u * c + t * t * t * d
}

// p = [x0, y0, x1, y1]: the two handles of a curve from (0,0) to (1,1)
function bake(p) {
    const pts = new Array(BAKED)
    for (let i = 0; i < BAKED; i++) {
        const t = (i + 1) / BAKED
        pts[i] = [cubic(t, 0, p[0], p[2], 1), cubic(t, 0, p[1], p[3], 1)]
    }
    return pts
}

// progress (y) at time fraction x, as CBezierCurve::getYForPoint reads it
function bezierY(baked, x) {
    if (x >= 1) return 1
    if (x <= 0) return 0
    let index = 0, below = true
    for (let step = Math.floor((BAKED + 1) / 2); step > 0; step = Math.floor(step / 2)) {
        index += below ? step : -step
        if (index < 0) index = 0
        else if (index > BAKED - 1) index = BAKED - 1
        below = baked[index][0] < x
    }
    let lower = index - ((!below || index === BAKED - 1) ? 1 : 0)
    if (lower < 0) lower = 0
    else if (lower > BAKED - 2) lower = BAKED - 2
    const a = baked[lower], b = baked[lower + 1]
    const dx = b[0] - a[0]
    if (dx <= 1e-6) return a[1]
    const f = (x - a[0]) / dx
    if (!isFinite(f)) return a[1]
    return a[1] + (b[1] - a[1]) * f
}

// ── Hyprland's spring ── (hyprutils advanceSpring: closed form, on real time)
// s = { value, velocity } heading for 1; sp = { mass, stiffness, damping }; dt in seconds
function springAdvance(s, sp, dt) {
    if (dt <= 0) return
    const m = Math.max(sp.mass, 0.0001), k = Math.max(sp.stiffness, 0.0001), c = Math.max(sp.damping, 0)
    const d0 = s.value - 1
    const w0 = Math.sqrt(k / m), g = c / (2 * m)
    if (g < w0) {
        const wd = Math.sqrt(w0 * w0 - g * g)
        const e = Math.exp(-g * dt), sn = Math.sin(wd * dt), cs = Math.cos(wd * dt)
        const d = e * (d0 * cs + ((s.velocity + g * d0) / wd) * sn)
        const v = e * (s.velocity * cs - ((g * s.velocity + w0 * w0 * d0) / wd) * sn)
        s.value = 1 + d; s.velocity = v
        return
    }
    if (Math.abs(g - w0) <= Math.max(w0, 1) * 0.0001) {
        const e = Math.exp(-g * dt), b = s.velocity + g * d0
        s.value = 1 + e * (d0 + b * dt)
        s.velocity = e * (s.velocity - g * b * dt)
        return
    }
    const root = Math.sqrt(g * g - w0 * w0), r1 = -g + root, r2 = -g - root
    const A = (s.velocity - r2 * d0) / (r1 - r2), B = d0 - A
    const e1 = Math.exp(r1 * dt), e2 = Math.exp(r2 * dt)
    s.value = 1 + A * e1 + B * e2
    s.velocity = A * r1 * e1 + B * r2 * e2
}

// the damping ratio (1 = no bounce) of a Hyprland spring, and the damping that gives a ratio
function dampingRatio(sp) { return sp.damping / (2 * Math.sqrt(sp.stiffness * sp.mass)) }
function dampingFor(ratio, stiffness, mass) { return ratio * 2 * Math.sqrt(stiffness * mass) }

// ── a curve's 0 → 1 move over time ──
// Returns { pts: [[seconds, value]...], duration, overshoot, bounces, settle }.
// A bezier lasts speed × 100 ms; a spring runs until Hyprland would stop it (within 0.001 of
// the target, speed 0.001) and ignores speed. `settle` is when it stays within 1%.
function run(curve, speed, stepS) {
    const step = stepS || 0.004
    const pts = [[0, 0]]
    if (!curve) return { pts: [[0, 0], [0.1, 1]], duration: 0.1, overshoot: 0, bounces: 0, settle: 0.1 }
    if (curve.type === "spring") {
        const s = { value: 0, velocity: 0 }
        let t = 0
        while (t < 10) {
            t += step
            springAdvance(s, curve, step)
            pts.push([t, s.value])
            if (Math.abs(1 - s.value) <= 0.001 && Math.abs(s.velocity) <= 0.001) break
        }
        return measure(pts)
    }
    const total = Math.max(0.001, (speed || 1) / 10)
    const baked = bake(curve.p)
    for (let t = step; t < total; t += step) pts.push([t, bezierY(baked, t / total)])
    pts.push([total, 1])
    return measure(pts)
}

// overshoot (past 1), bounces (turns further than 1% from the target), settle (stays in 1%)
function measure(pts) {
    let peak = 0, low = 0, bounces = 0, settle = 0, lastDir = 0
    for (let i = 1; i < pts.length; i++) {
        const x = pts[i][1], dir = Math.sign(x - pts[i - 1][1])
        peak = Math.max(peak, x); low = Math.min(low, x)
        if (Math.abs(x - 1) >= 0.01) settle = pts[i][0]
        if (dir !== 0) {
            if (lastDir !== 0 && dir !== lastDir && Math.abs(x - 1) >= 0.01) bounces++
            lastDir = dir
        }
    }
    const duration = pts[pts.length - 1][0]
    return { pts: pts, duration: duration, overshoot: Math.max(0, peak - 1), undershoot: Math.max(0, -low),
             bounces: bounces, settle: settle }
}

// the value at time t (seconds) of a run made by run()
function valueAt(r, t) {
    const p = r.pts
    if (t <= 0) return p[0][1]
    if (t >= p[p.length - 1][0]) return 1
    let lo = 0, hi = p.length - 1
    while (hi - lo > 1) { const mid = (lo + hi) >> 1; if (p[mid][0] <= t) lo = mid; else hi = mid }
    const a = p[lo], b = p[hi]
    return a[1] + (b[1] - a[1]) * ((t - a[0]) / Math.max(1e-9, b[0] - a[0]))
}

// ── the shells' springs ── M3E springs (stiffness + damping ratio, mass 1), run the way
// SpringValue.qml runs them: 4 ms semi-implicit Euler steps. settle: stays within 1%.
function m3eRun(sp, maxT) {
    const k = sp.stiffness, c = 2 * sp.dampingRatio * Math.sqrt(k)
    let x = 0, v = 0
    const pts = [[0, 0]]
    let settle = 0
    for (let t = 0.004; t <= (maxT || 4); t += 0.004) {
        v += (k * (1 - x) - c * v) * 0.004
        x += v * 0.004
        pts.push([t, x])
        if (Math.abs(x - 1) >= 0.01) settle = t
        if (t > settle + 0.5 && Math.abs(v) < 0.001) break
    }
    const r = measure(pts)
    r.settle = settle
    return r
}

// one 4 ms-stepped move of a live preview (as SpringValue does); s = { x, v, to }
function m3eStep(s, sp, dt) {
    const k = sp.stiffness, c = 2 * sp.dampingRatio * Math.sqrt(k)
    dt = Math.min(dt, 0.1)
    const n = Math.max(1, Math.ceil(dt / 0.004)), h = dt / n
    for (let i = 0; i < n; i++) { s.v += (k * (s.to - s.x) - c * s.v) * h; s.x += s.v * h }
}

// a QML easing bezier (Puffy's curves: [x1, y1, x2, y2] over `ms`) as a run
function easingRun(p, ms) { return run({ type: "bezier", p: p }, ms / 100) }

// ── numbers ──
function round(v, places) { const f = Math.pow(10, places); return Math.round(v * f) / f }
// "0.42", "1", "-0.1": short, no trailing zeros
function num(v, places) { return String(round(v, places === undefined ? 3 : places)) }

// the period of a bouncing spring (seconds), 0 if it doesn't bounce
function m3ePeriod(sp) {
    return sp.dampingRatio < 1 ? 2 * Math.PI / (Math.sqrt(sp.stiffness) * Math.sqrt(1 - sp.dampingRatio * sp.dampingRatio)) : 0
}
function springPeriod(sp) {
    const w0 = Math.sqrt(sp.stiffness / sp.mass), g = sp.damping / (2 * sp.mass)
    return g < w0 ? 2 * Math.PI / Math.sqrt(w0 * w0 - g * g) : 0
}

// ── names ── curve names become Lua strings and Hyprland keys: letters, digits, _ and -,
// starting with a letter
function validName(name) { return /^[A-Za-z][A-Za-z0-9_-]{0,47}$/.test(String(name)) }

// a free name like "curve2" for a new curve
function freeName(doc, base) {
    for (let i = 1; ; i++) {
        const n = base + (i === 1 ? "" : i)
        if (!(doc.curves[n]) && !BUILTIN_CURVES[n]) return n
    }
}

// ── the Lua Hyprland reads ──
function luaCurve(name, c) {
    if (c.type === "spring")
        return 'hl.curve("' + name + '", { type = "spring", mass = ' + num(c.mass) + ", stiffness = " + num(c.stiffness)
            + ", damping = " + num(c.damping) + " })"
    return 'hl.curve("' + name + '", { type = "bezier", points = { {' + num(c.p[0]) + ", " + num(c.p[1]) + "}, {"
        + num(c.p[2]) + ", " + num(c.p[3]) + "} } })"
}

function luaLeaf(doc, name, v) {
    if (!v.enabled) return 'hl.animation({ leaf = "' + name + '", enabled = false })'
    const c = curveOf(doc, v.curve)
    const key = c && c.type === "spring" ? "spring" : "bezier"
    let s = 'hl.animation({ leaf = "' + name + '", enabled = true, speed = ' + num(Math.max(0.01, v.speed), 2)
        + ", " + key + ' = "' + v.curve + '"'
    if (v.style && LEAF[name].kind) s += ', style = "' + v.style + '"'
    return s + " })"
}

// the problems that would make Hyprland refuse the document (empty = fine)
function problems(doc) {
    const out = []
    for (const n in doc.curves) {
        const c = doc.curves[n]
        if (!validName(n)) out.push("curve name \"" + n + "\" can only have letters, digits, - and _")
        if (c.type === "spring") {
            for (const f of ["mass", "stiffness", "damping"])
                if (!(c[f] > 0.5)) out.push(n + ": " + f + " must be above 0.5")
        } else if (!c.p || c.p.length !== 4 || c.p.some(v => !isFinite(v) || v < -1 || v > 2)) {
            out.push(n + ": the handles must stay between -1 and 2")
        }
    }
    for (const l in doc.leaves) {
        const v = doc.leaves[l]
        if (!LEAF[l]) { out.push("no animation called \"" + l + "\""); continue }
        if (!v.enabled) continue
        if (!curveOf(doc, v.curve)) out.push(l + ": no curve called \"" + v.curve + "\"")
        if (!(v.speed > 0 && v.speed <= 100)) out.push(l + ": speed must be above 0 and at most 100")
        if (!styleValid(l, v.style)) out.push(l + ": \"" + v.style + "\" isn't one of its styles")
    }
    return out
}

// The vertical variant (Puffy's pill on a side, its workspaces stacked up and down) is the
// style itself with its workspace slides turned: slide → slidevert, slidefade N% →
// slidefadevert N%, as hypr/modules/animations.lua loads it.
const VERTICAL_LEAVES = ["workspaces", "workspacesIn", "workspacesOut"]
function verticalStyle(style) {
    if (style === "slide") return "slidevert"
    const m = /^slidefade(\s.+)?$/.exec(String(style || ""))
    return m ? "slidefadevert" + (m[1] || "") : style
}

// The file: only the leaves with values of their own, so the rest inherit as in the docs.
// `live`: every leaf with the values it ends up with, for `hyprctl eval` (an eval can't
// make a leaf inherit again, so each one is set to what it would inherit); `vertical`: as
// the vertical variant has them.
function lua(doc, live, vertical) {
    const lines = []
    if (!live) {
        lines.push("-- Made in Settings → Motion (shared/settings; any shell opens it). It is")
        lines.push("-- rewritten on every change there, so change it there. A leaf that isn't listed takes")
        lines.push("-- its parent's values (wiki.hypr.land/configuring/core/animations).")
        lines.push("")
    }
    const names = Object.keys(doc.curves)
    for (const n of names) lines.push(luaCurve(n, doc.curves[n]))
    if (names.length) lines.push("")
    for (const l of LEAVES) {
        if (live) {
            const v = effective(doc, l.name)
            const turned = vertical && VERTICAL_LEAVES.indexOf(l.name) >= 0 && v.style
            lines.push(luaLeaf(doc, l.name, turned ? Object.assign({}, v, { style: verticalStyle(v.style) }) : v))
        }
        else if (doc.leaves[l.name]) lines.push(luaLeaf(doc, l.name, doc.leaves[l.name]))
    }
    const o = doc.options || {}
    const opts = []
    if (o.workspace_wraparound !== undefined) opts.push("workspace_wraparound = " + (o.workspace_wraparound ? "true" : "false"))
    const misc = []
    if (o.animate_manual_resizes !== undefined) misc.push("animate_manual_resizes = " + (o.animate_manual_resizes ? "true" : "false"))
    if (o.animate_mouse_windowdragging !== undefined) misc.push("animate_mouse_windowdragging = " + (o.animate_mouse_windowdragging ? "true" : "false"))
    if (opts.length || misc.length) {
        lines.push("")
        lines.push("hl.config({")
        if (opts.length) lines.push("    animations = { " + opts.join(", ") + " },")
        if (misc.length) lines.push("    misc = { " + misc.join(", ") + " },")
        lines.push("})")
    }
    return lines.join("\n") + "\n"
}

// a clean document from what extract.lua read out of a style file
function fromExtract(x) {
    const doc = { curves: {}, leaves: {}, options: {} }
    for (const n of (x.order || Object.keys(x.curves || {}))) {
        const c = x.curves[n]
        if (!c || BUILTIN_CURVES[n] && sameCurve(c, BUILTIN_CURVES[n])) continue
        if (c.type === "spring")
            doc.curves[n] = { type: "spring", mass: +c.mass || 1, stiffness: +c.stiffness || 100, damping: +(c.damping || c.dampening) || 10 }
        else doc.curves[n] = { type: "bezier", p: (c.points || c.p || [0, 0, 1, 1]).map(Number) }
    }
    for (const l in (x.leaves || {})) {
        if (!LEAF[l]) continue
        const v = x.leaves[l]
        doc.leaves[l] = v.enabled === false
            ? { enabled: false, speed: 1, curve: "default", style: "" }
            : { enabled: true, speed: +v.speed || 1, curve: v.curve || "default", style: styleValid(l, v.style) ? (v.style || "") : "" }
    }
    const o = x.options || {}
    for (const k of ["workspace_wraparound", "animate_manual_resizes", "animate_mouse_windowdragging"])
        if (o[k] !== undefined) doc.options[k] = !!o[k]
    return doc
}

function sameCurve(a, b) {
    if (a.type !== b.type) return false
    if (a.type === "spring") return a.mass === b.mass && a.stiffness === b.stiffness && (a.damping || a.dampening) === b.damping
    const p = a.points || a.p
    return p && p.every((v, i) => Math.abs(v - b.p[i]) < 1e-6)
}

// which leaves use a curve (directly, not through a parent)
function usersOf(doc, curveName) {
    return LEAVES.filter(l => doc.leaves[l.name] && doc.leaves[l.name].enabled && doc.leaves[l.name].curve === curveName).map(l => l.name)
}

// ── the shells' motion.js ── Every shell keeps its own motion in one file of one shape
// (quickshell/motion.js, puffy/theme/motion.js, droplet/motion.js):
//
//   const springs = {                                   a section: springs, curves or durations
//       // ── Circles ──                                 starts a group
//       // A circle swinging out to its place.          the help of the value under it
//       travel: { stiffness: 300, dampingRatio: 0.58 },
//   };
//   const curves = { standard: { bezier: [0.2, 0, 0, 1] }, };   x1, y1, x2, y2 (from 0,0 to 1,1)
//   const durations = { base: { duration: 240 }, };             ms
//
// One value per line. The editor rewrites only the numbers of a value it changed, so the
// file's comments and alignment stay as they are.
const SECTIONS = { springs: "spring", curves: "curve", durations: "duration" }
const _N = "(-?[0-9]+(?:\\.[0-9]+)?)"
const _INNER = {
    spring: new RegExp("^\\s*stiffness:\\s*" + _N + ",\\s*dampingRatio:\\s*" + _N + "\\s*$"),
    curve: new RegExp("^\\s*bezier:\\s*\\[\\s*" + _N + "\\s*,\\s*" + _N + "\\s*,\\s*" + _N + "\\s*,\\s*" + _N + "\\s*\\]\\s*$"),
    duration: new RegExp("^\\s*duration:\\s*" + _N + "\\s*$"),
}
const _VALUE = /^(\s*)([A-Za-z_][A-Za-z0-9_]*):(\s*)\{(.*?)\}(\s*,?.*)$/
const _OPEN = /^const\s+([A-Za-z]+)\s*=\s*\{\s*$/
const _CLOSE = /^\}\s*;?\s*$/

function _parseInner(kind, inner) {
    const m = _INNER[kind].exec(inner)
    if (!m) return null
    if (kind === "spring") return { stiffness: +m[1], dampingRatio: +m[2] }
    if (kind === "curve") return [+m[1], +m[2], +m[3], +m[4]]
    return +m[1]
}

function _formatInner(kind, v) {
    if (kind === "spring") return " stiffness: " + num(v.stiffness, 2) + ", dampingRatio: " + num(v.dampingRatio, 3) + " "
    if (kind === "curve") return " bezier: [" + v.map(n => num(n, 3)).join(", ") + "] "
    return " duration: " + Math.round(v) + " "
}

// { tokens: [{ id, section, kind, group, help }], values: { id: value } } in the file's
// order, or null when anything in a section isn't in this shape (the file is left alone).
// A value is { stiffness, dampingRatio }, [x1, y1, x2, y2] or a number of ms.
function readMotion(text) {
    const tokens = [], values = {}
    let section = "", group = "", help = []
    for (const line of String(text).split("\n")) {
        const open = _OPEN.exec(line)
        if (open) { section = SECTIONS[open[1]] ? open[1] : ""; group = ""; help = []; continue }
        if (!section) continue
        if (_CLOSE.test(line)) { section = ""; continue }
        const g = /^\s*\/\/\s*──\s*(.*?)\s*──\s*$/.exec(line)
        if (g) { group = g[1]; help = []; continue }
        const c = /^\s*\/\/\s?(.*)$/.exec(line)
        if (c) { help.push(c[1].trim()); continue }
        if (!line.trim()) { help = []; continue }
        const v = _VALUE.exec(line)
        const kind = SECTIONS[section], value = v ? _parseInner(kind, v[4]) : null
        if (value === null || values[v[2]] !== undefined) return null
        tokens.push({ id: v[2], section: section, kind: kind, group: group, help: help.join(" ") })
        values[v[2]] = value
        help = []
    }
    return tokens.length ? { tokens: tokens, values: values } : null
}

// the file with `values` ({ id: value }) on their lines; a value that didn't change keeps
// its line byte for byte. null when the file isn't in the shape readMotion reads.
function writeMotion(text, values) {
    const was = readMotion(text)
    if (!was) return null
    let section = ""
    return String(text).split("\n").map(line => {
        const open = _OPEN.exec(line)
        if (open) { section = SECTIONS[open[1]] ? open[1] : ""; return line }
        if (!section) return line
        if (_CLOSE.test(line)) { section = ""; return line }
        const v = _VALUE.exec(line)
        if (!v) return line
        const id = v[2], now = values[id]
        if (now === undefined || JSON.stringify(now) === JSON.stringify(was.values[id])) return line
        return v[1] + id + ":" + v[3] + "{" + _formatInner(SECTIONS[section], now) + "}" + v[5]
    }).join("\n")
}

// a value's name as the editor shows it, in words and without its group's word:
// "lockSlide" in Lock → "Slide", "standardFastSpatial" in Standard → "Fast spatial"
function labelOf(id, group) {
    const words = String(id).replace(/([a-z0-9])([A-Z])/g, "$1 $2").toLowerCase().split(" ")
    if (words.length > 1 && words[0] === String(group || "").toLowerCase().split(/\s+/)[0]) words.shift()
    const s = words.join(" ")
    return s.charAt(0).toUpperCase() + s.slice(1)
}

// a value as one short line: "ζ 0.6  ·  k 800", "0.2  0  0  1", "240 ms"
function valueText(kind, v) {
    if (v === null || v === undefined) return ""
    if (kind === "spring") return "ζ " + num(v.dampingRatio, 2) + "  ·  k " + num(v.stiffness, 0)
    if (kind === "curve") return v.map(n => num(n, 2)).join("  ")
    return Math.round(v) + " ms"
}

// The shells: where their motion.js is, and the originals each value is compared with (the
// dashed ghost, and what "Back to …" puts back): M3E's springs for Dial-E, M3's curves for
// Puffy, the numbers Droplet shipped with.
const SHELLS = [
    { id: "dial-e", name: "Dial-E", folder: "quickshell", file: "quickshell/motion.js", origin: "M3E", originals: {
        standardFastSpatial: { stiffness: 1400, dampingRatio: 0.9 }, standardFastEffects: { stiffness: 3800, dampingRatio: 1 },
        standardDefaultSpatial: { stiffness: 700, dampingRatio: 0.9 }, standardDefaultEffects: { stiffness: 1600, dampingRatio: 1 },
        standardSlowSpatial: { stiffness: 300, dampingRatio: 0.9 }, standardSlowEffects: { stiffness: 800, dampingRatio: 1 },
        expressiveFastSpatial: { stiffness: 800, dampingRatio: 0.6 }, expressiveFastEffects: { stiffness: 3800, dampingRatio: 1 },
        expressiveDefaultSpatial: { stiffness: 380, dampingRatio: 0.8 }, expressiveDefaultEffects: { stiffness: 1600, dampingRatio: 1 },
        expressiveSlowSpatial: { stiffness: 200, dampingRatio: 0.8 }, expressiveSlowEffects: { stiffness: 800, dampingRatio: 1 },
        shake: { stiffness: 2000, dampingRatio: 0.12 } } },
    { id: "puffy", name: "Puffy", folder: "puffy", file: "puffy/theme/motion.js", origin: "M3", originals: {
        standard: [0.2, 0, 0, 1], standardDecelerate: [0, 0, 0, 1], standardAccelerate: [0.3, 0, 1, 1],
        emphasizedDecelerate: [0.05, 0.7, 0.1, 1], emphasizedAccelerate: [0.3, 0, 0.8, 0.15],
        expressiveSpatialFast: [0.42, 1.67, 0.21, 0.9], expressiveSpatialSlow: [0.39, 1.29, 0.35, 0.98], base: 240 } },
    { id: "droplet", name: "Droplet", folder: "droplet", file: "droplet/motion.js", origin: "how it shipped", originals: {
        travel: { stiffness: 300, dampingRatio: 0.58 }, held: { stiffness: 720, dampingRatio: 0.64 },
        pop: { stiffness: 800, dampingRatio: 0.6 }, wobble: { stiffness: 300, dampingRatio: 0.2 },
        lockSlide: { stiffness: 300, dampingRatio: 0.62 }, lockGrow: { stiffness: 420, dampingRatio: 0.55 },
        keeper: { stiffness: 260, dampingRatio: 0.6 }, assistantDrop: { stiffness: 500, dampingRatio: 0.75 },
        assistantRise: { stiffness: 260, dampingRatio: 0.62 }, assistantReturn: { stiffness: 420, dampingRatio: 0.8 },
        assistantSpread: { stiffness: 420, dampingRatio: 0.55 }, assistantCard: { stiffness: 380, dampingRatio: 0.62 } } },
]
function shellInfo(id) { return SHELLS.find(s => s.id === id) || null }

// the names a value goes by in its shell's QML (to find the files that read it)
function usesOf(shell, id) {
    if (shell === "puffy") return [id === "base" ? "Vars.animationDuration" : "Vars.custom" + id.charAt(0).toUpperCase() + id.slice(1)]
    if (shell === "droplet") return ["springs." + id]
    // Dial-E reads Vars.springs.<mode>.<speed>.<kind>, and curves variables.js makes from them
    if (id === "shake") return ["shakeSpring"]
    const m = /^(standard|expressive)(Fast|Default|Slow)(Spatial|Effects)$/.exec(id)
    if (!m) return ["springs." + id]
    const terms = ["springs." + m[1] + "." + m[2].toLowerCase() + "." + m[3].toLowerCase()]
    if (m[1] === "expressive") terms.push(id)
    if (id === "expressiveFastSpatial") terms.push("calmFastSpatial", "Prefs.fastSpatial")
    if (id === "expressiveDefaultSpatial") terms.push("calmDefaultSpatial", "Prefs.defaultSpatial")
    return terms
}

// one grep -E pattern for every name of these values
function grepPattern(shell, ids) {
    const terms = []
    for (const id of ids) for (const t of usesOf(shell, id)) if (terms.indexOf(t) < 0) terms.push(t)
    return "(" + terms.map(t => t.replace(/\./g, "\\.")).join("|") + ")\\b"
}

// `grep -rnoE` output ("path/File.qml:line:name" lines) → { id: [file names] }
function usersFrom(grepOut, shell, ids) {
    const byTerm = {}
    for (const id of ids) for (const t of usesOf(shell, id)) (byTerm[t] = byTerm[t] || []).push(id)
    const users = {}
    for (const line of String(grepOut).split("\n")) {
        const m = /^(?:.*\/)?([^/:]+)\.qml:\d+:(.+)$/.exec(line)
        if (!m || !byTerm[m[2]]) continue
        for (const id of byTerm[m[2]]) { const u = users[id] = users[id] || []; if (u.indexOf(m[1]) < 0) u.push(m[1]) }
    }
    for (const id in users) users[id].sort()
    return users
}

// the kick (units per second) that swings a resting spring out to `amplitude` on its first
// swing (Dial-E's Vars.kickFor), for a bouncy one like its shake
function kickFor(amplitude, sp) {
    const z = Math.min(sp.dampingRatio, 0.999), w = Math.sqrt(sp.stiffness)
    return amplitude * w / Math.exp(-z * Math.acos(z) / Math.sqrt(1 - z * z))
}

// A spring's 0 → 1 move as a QML easing curve, { bezier, duration }, the way Dial-E makes its
// curves (quickshell/variables.js springCurve): the spring is run (as SpringValue runs it),
// ended once it stays within 0.1 % of the target, and followed by 8 cubic pieces that match its
// position and speed at both ends, so the curve is the spring's own motion to about 0.5 %.
// 8 pieces stay under Qt 6.12's limit (11 pieces = 66 numbers crashes it).
function springCurve(spring) {
    const k = spring.stiffness, c = 2 * spring.dampingRatio * Math.sqrt(k)
    const h = 0.0005, xs = [0], vs = [0]
    let x = 0, v = 0, settle = 0
    for (let i = 1; i * h <= 3; i++) {
        v += (k * (1 - x) - c * v) * h
        x += v * h
        xs.push(x)
        vs.push(v)
        if (Math.abs(1 - x) >= 0.001) settle = i
    }
    const n = settle + 1, T = n * h, pieces = 8, bezier = []
    let u0 = 0, x0 = 0, d0 = 0
    for (let p = 1; p <= pieces; p++) {
        const i = Math.round(n * p / pieces), u1 = p / pieces, du = u1 - u0
        const x1 = p === pieces ? 1 : xs[i], d1 = vs[i] * T
        bezier.push(u0 + du / 3, x0 + d0 * du / 3, u1 - du / 3, x1 - d1 * du / 3, u1, x1)
        u0 = u1; x0 = x1; d0 = d1
    }
    return { bezier: bezier, duration: Math.round(T * 1000) }
}
