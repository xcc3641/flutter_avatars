// Emits test/fixtures/goldens.json so the Dart port can be checked
// output-for-output: flat and engine scenarios from Bloub v2.0.1, plush logic
// from Bloub v1.0.0 (the last MIT plush release).
//
//   bun tool/goldens.ts
import { writeFileSync } from 'node:fs'
import { BotEngine } from '../ref/bloub-v2.0.1/src/core/engine.ts'
import type { BotFrame, Look } from '../ref/bloub-v2.0.1/src/core/engine.ts'
import { SHAPES, SHAPE_BY_ID, inkColor } from '../ref/bloub-v2.0.1/src/core/shapes.ts'
import { EXPRESSIONS, EXPRESSION_BY_ID } from '../ref/bloub-v2.0.1/src/core/expressions.ts'
import { STATES, SEQUENCE } from '../ref/bloub-v2.0.1/src/core/states.ts'
import type { StateId } from '../ref/bloub-v2.0.1/src/core/states.ts'
import { RINGS, SWOOSH, COMET_RIBBONS, particles, popCurve } from '../ref/bloub-v2.0.1/src/core/decor.ts'
import { eyePoses, liveliness } from '../ref/bloub-v2.0.1/src/core/face.ts'
import { lookTarget, spinLook } from '../ref/bloub-v2.0.1/src/core/gaze.ts'
import { blockAt, defaultCycle, offsetOf } from '../ref/bloub-v2.0.1/src/core/cycles.ts'
import { createRng } from '../ref/bloub-v2.0.1/src/core/math.ts'
import { PLUSH_CHARACTERS, GENERIC_PAD } from '../ref/bloub-v1.0.0/src/plush/catalogue.ts'
import {
  faceGrowth, unsquash, restCapsule, lidMask, thinkingDots, sleepZs, dotsToggle, NO_DOTS,
  padFadeLevel, padFadeToggle, NO_PAD_FADE, failedFace, failedPads, shake, enter, lookOf,
} from '../ref/bloub-v1.0.0/src/plush/motion.ts'
import { padPieces, padExtent } from '../ref/bloub-v1.0.0/src/plush/slices.ts'
import { transitionFrame, PLUSH_TRANSITIONS } from '../ref/bloub-v1.0.0/src/plush/transition.ts'
import { tintRamp } from '../ref/bloub-v1.0.0/src/plush/tint.ts'

function frameJson(f: BotFrame) {
  return {
    bodyPath: f.bodyPath,
    bodyAlpha: f.bodyAlpha,
    eyes: f.eyes.map((e) => ({
      side: e.side, m: [...e.coefficients], matrix: e.matrix, w: e.w, h: e.h,
      open: e.open, rest: e.rest, alpha: e.alpha,
    })),
    dots: f.dots.map((d) => ({ x: d.x, y: d.y, r: d.r, opacity: d.opacity, depth: d.depth ?? null, d: d.d ?? null, rot: d.rot ?? null })),
    dotsBehind: f.dotsBehind,
    arcs: f.arcs.map((a) => ({ id: a.id, front: a.front, back: a.back, width: a.width, opacity: a.opacity, grad: a.grad })),
    notif: f.notif,
    notch: f.notch,
  }
}

type Op =
  | { op: 'setState'; id: StateId; now: number; phase?: number }
  | { op: 'reset'; id: StateId; now: number }
  | { op: 'setLook'; look: Look | null; now: number; morph?: number }
  | { op: 'setShape'; shape: string | null; now: number }
  | { op: 'setExpression'; expression: string | null; now: number }
  | { op: 'setPoseTime'; elapsed: number; now: number }

interface Scenario {
  name: string
  initial?: StateId
  shape?: string | null
  expression?: string | null
  ops: Op[]
  samples: number[]
}

const scenarios: Scenario[] = []
const stateIds = STATES.map((s) => s.id)

// Every state from rest, sampled through its entry and body.
for (const id of stateIds) {
  for (const [shape, expression] of [[null, null], ['ghost', 'curious'], ['triangle', 'happy'], ['octopus', 'sleepy']] as const) {
    scenarios.push({
      name: `state-${id}-${shape}-${expression}`,
      shape, expression,
      ops: [{ op: 'setState', id, now: 0.5 }],
      samples: [0, 0.3, 0.55, 0.7, 0.9, 1.2, 1.6, 2.1, 2.6, 3.2],
    })
  }
}

// Every shape and expression at rest and blinking.
for (const s of SHAPES) {
  scenarios.push({ name: `shape-${s.id}`, shape: s.id, ops: [], samples: [0, 1, 1.45, 2.3, 4.1] })
}
for (const e of EXPRESSIONS) {
  scenarios.push({ name: `expr-${e.id}`, shape: 'squircle', expression: e.id, ops: [], samples: [0, 1.47, 3, 7.7] })
}

// The default sequence, block after block.
{
  const blocks = defaultCycle().blocks
  const ops: Op[] = []
  let at = 0
  for (let i = 1; i < blocks.length; i++) {
    at += blocks[i - 1]!.duration
    ops.push({ op: 'setState', id: blocks[i]!.state, now: at })
  }
  const samples = Array.from({ length: 160 }, (_, i) => i * 0.21)
  scenarios.push({ name: 'sequence', shape: 'pebble', expression: 'neutral', ops, samples })
}

// Interrupted transitions.
scenarios.push({
  name: 'interrupt',
  shape: 'hexagon',
  ops: [
    { op: 'setState', id: 'orbit', now: 0.2 },
    { op: 'setState', id: 'wink', now: 0.45 },
    { op: 'setState', id: 'thinking', now: 0.6 },
    { op: 'setState', id: 'alert', now: 0.75 },
    { op: 'setState', id: 'idle', now: 1.0 },
  ],
  samples: [0.1, 0.3, 0.5, 0.65, 0.8, 0.9, 1.05, 1.2, 1.5, 2],
})

// Shape and expression morphs, interrupted.
scenarios.push({
  name: 'morphs',
  shape: 'circle', expression: 'neutral',
  ops: [
    { op: 'setShape', shape: 'ghost', now: 0.3 },
    { op: 'setExpression', expression: 'angry', now: 0.4 },
    { op: 'setShape', shape: 'triangle', now: 0.5 },
    { op: 'setExpression', expression: 'scared', now: 0.6 },
    { op: 'setShape', shape: null, now: 1.4 },
    { op: 'setExpression', expression: null, now: 1.5 },
  ],
  samples: [0.2, 0.35, 0.45, 0.55, 0.65, 0.8, 1, 1.45, 1.6, 2.2],
})

// Pointer tracking, spin and release.
{
  const ops: Op[] = []
  for (let i = 0; i <= 30; i++) {
    const t = 0.5 + i * 0.05
    const p = Math.min(1, (t - 0.5) / 1.1)
    const turn = 1 - (1 - p) ** 5
    ops.push({ op: 'setLook', look: lookTarget({ nx: Math.sin(i) * 0.8, ny: Math.cos(i * 0.7) * 0.6, turnProgress: turn, pointer: true }), now: t, morph: i === 0 ? 0 : 0.24 })
  }
  ops.push({ op: 'setLook', look: null, now: 2.2, morph: 1.1 })
  scenarios.push({ name: 'follow', shape: 'cloud', expression: 'curious', ops, samples: [0.4, 0.6, 0.8, 1.0, 1.3, 1.7, 2.0, 2.3, 2.8, 3.5] })
  scenarios.push({ name: 'follow-wide', shape: 'diamond', ops: [{ op: 'setState', id: 'wide', now: 0.1 }, ...ops], samples: [0.4, 0.6, 0.8, 1.0, 1.3, 1.7, 2.0, 2.3, 2.8, 3.5] })
}
{
  const ops: Op[] = Array.from({ length: 20 }, (_, i) => ({ op: 'setLook' as const, look: spinLook(i * 0.1), now: i * 0.1, morph: 0 }))
  scenarios.push({ name: 'spin', shape: 'droplet', expression: 'excited', ops, samples: [0.05, 0.35, 0.65, 0.95, 1.25, 1.55, 1.95] })
}
// Plush-style looks with blink control and reset / setPoseTime.
scenarios.push({
  name: 'plush-looks',
  shape: 'squircle', expression: 'happy',
  ops: [
    { op: 'setLook', look: lookOf('thinking'), now: 0.2, morph: 0.4 },
    { op: 'setLook', look: lookOf('asleep'), now: 1.0, morph: 0.5 },
    { op: 'setLook', look: { ...lookOf('idle'), spin: shake(0.3) }, now: 2.0, morph: 0 },
    { op: 'reset', id: 'notify', now: 2.5 },
    { op: 'setPoseTime', elapsed: 0.2, now: 2.7 },
  ],
  samples: [0.3, 0.5, 0.9, 1.2, 1.6, 2.05, 2.4, 2.6, 2.8, 3.1],
})

function shapeOf(id: string | null | undefined) {
  return id ? SHAPE_BY_ID.get(id)!.radii : null
}

function exprOf(id: string | null | undefined) {
  return id ? EXPRESSION_BY_ID.get(id)! : null
}

const engineCases = scenarios.map((s) => {
  // Apply operations and samples in time order on one engine.
  const engine = new BotEngine(100, s.initial ?? 'idle', shapeOf(s.shape), exprOf(s.expression))
  const events = [
    ...s.ops.map((o, i) => ({ t: o.now, k: 0, i })),
    ...s.samples.map((t, i) => ({ t, k: 1, i })),
  ].sort((a, b) => a.t - b.t || a.k - b.k || a.i - b.i)
  const frames: unknown[] = new Array(s.samples.length)
  for (const e of events) {
    if (e.k === 1) {
      frames[e.i] = frameJson(engine.sample(e.t))
      continue
    }
    const o = s.ops[e.i]!
    switch (o.op) {
      case 'setState': engine.setState(o.id, o.now, o.phase ?? 0); break
      case 'reset': engine.reset(o.id, o.now); break
      case 'setLook': engine.setLook(o.look, o.now, o.morph); break
      case 'setShape': engine.setShape(shapeOf(o.shape), o.now); break
      case 'setExpression': engine.setExpression(exprOf(o.expression), o.now); break
      case 'setPoseTime': engine.setPoseTime(o.elapsed, o.now); break
    }
  }
  return { ...s, frames, quietAt3: engine.quiet(3) }
})

const rng = createRng(12345)
const rngSeq = Array.from({ length: 20 }, () => rng())

const seed = (a: typeof RINGS[number]) => ({ ...a })

const cycles = (() => {
  const blocks = defaultCycle().blocks
  const custom = [{ state: 'idle', duration: 1.2 }, { state: 'wink', duration: 0 }, { state: 'thinking', duration: 0.7 }] as const
  const times = [-50, -3.3, -0.0000000001, 0, 0.1, 2.4, 2.39999999999, 5, 17.3, 31.1, 1000]
  return {
    blocks: blocks.map((b) => [b.state, b.duration]),
    at: times.map((t) => blockAt(blocks, t)),
    customAt: times.map((t) => blockAt(custom as never, t)),
    offsets: blocks.map((_, i) => offsetOf(blocks, i)),
  }
})()

const plush = (() => {
  const characters = PLUSH_CHARACTERS.map((c) => ({ id: c.id, shape: c.shape, ink: c.ink, body: c.body, pads: c.pads, face: c.face }))
  const pads = [...PLUSH_CHARACTERS.flatMap((c) => c.pads), GENERIC_PAD]
  const dims = [[30, 70], [70, 30], [40, 40], [20, 90], [95, 12], [33.3, 33.31], [1, 50]]
  const pieces = pads.flatMap((p) => dims.map(([w, h]) => {
    const ps = padPieces(p, w!, h!)
    return { file: p.file, w, h, pieces: ps, extent: padExtent(ps) }
  }))
  const matrices = [
    [0.9, 0.1, -0.2, 0.95, 10, -5], [0.7, -0.3, 0.25, 0.06, -30, 12], [1, 0, 0, 0.5, 0, 0], [0.4, 0.2, -0.1, 0.03, 3, 4],
  ]
  const lids = matrices.flatMap((m) => [[0.06, 1], [0.3, 1], [0.7, 0.9], [1, 1], [0.2, 0.45]].map(([open, rest]) => ({
    m, open, rest,
    unsquash: unsquash(m, open!) ?? null,
    rest_: restCapsule(m, open!, rest!, 40, 60),
    lid: lidMask(m, open!, rest!, { x: 20, y: 30 }, { x: 26, y: 41 }),
  })))
  const growth = [0.5, 1.4, 2].map((s) => ({
    scale: s,
    out: faceGrowth([{ m: [0.9, 0.1, -0.2, 0.95, -20, -5], w: 30, h: 50 }, { m: [0.8, 0.1, -0.2, 0.95, 25, -8], w: 28, h: 44 }], s),
  }))
  // Dots and Zs tracks through toggles.
  let dots = { ...NO_DOTS }
  const dotSamples: unknown[] = []
  const toggles: [number, boolean][] = [[0.5, true], [1.9, false], [2.05, true], [4, false]]
  for (let i = 0; i <= 50; i++) {
    const t = i * 0.1
    for (const [at, on] of toggles) {
      if (Math.abs(at - t) < 1e-9 || (at > t - 0.1 && at <= t && Math.abs(at - t) >= 1e-9)) {
        dots = dotsToggle(dots, on, at, on ? 'thinking' : 'idle')
      }
    }
    dotSamples.push({ t, track: { ...dots, at: Number.isFinite(dots.at) ? dots.at : null }, dots: thinkingDots(dots, t), zs: sleepZs(dots, t) })
  }
  const fade = padFadeToggle(NO_PAD_FADE, PLUSH_CHARACTERS[0]!.pads, 1)
  const fades = [0.9, 1, 1.1, 1.3, 1.5].map((t) => padFadeLevel(fade, t))
  const refade = padFadeToggle(fade, PLUSH_CHARACTERS[1]!.pads, 1.2)
  const failed = PLUSH_CHARACTERS.map((c) => ({ id: c.id, face: failedFace(c.face), pads: failedPads(c.pads, c.face) }))
  const shakes = Array.from({ length: 12 }, (_, i) => shake(i * 0.08 - 0.04))
  const entered = (['idle', 'thinking', 'asleep', 'failed', 'wink'] as const).map((s) => {
    const g = enter(lookOf('idle'), s)
    return { state: s, looks: [0, 0.1, 0.3, 0.5, 0.7, 1].map((t) => g(t)) }
  })
  const transitions = PLUSH_TRANSITIONS.map((tr) => ({
    id: tr,
    frames: [-0.1, 0, 0.05, 0.1, 0.2, 0.225, 0.3, 0.45, 0.5, 0.6, 0.7, 0.9, 1].map((s) => ({ s, f: transitionFrame(tr, s) })),
  }))
  const ramps = ['#e45206', '#0a0a0c', '#f1efe9', '#8b5cf6', '#2496e8'].map((hex) => ({ hex, ramp: [...tintRamp(hex)] }))
  return { characters, pieces, lids, growth, dotSamples, fades, refade: { start: refade.start, at: refade.at }, failed, shakes, entered, transitions, ramps }
})()

const out = {
  sources: { engine: 'bloub v2.0.1 (acac622)', plush: 'bloub v1.0.0 (d832de5)' },
  rng: rngSeq,
  shapes: SHAPES.map((s) => ({ id: s.id, radii: s.radii })),
  inkColor: ['blue', '#ABCDEF', 'nope', '#12345', undefined].map((v) => inkColor(v as never)),
  rings: RINGS.map(seed),
  swoosh: SWOOSH.map(seed),
  comet: COMET_RIBBONS.map(seed),
  particles: [0, 0.1, 0.33, 0.5, 0.7, 0.95, 1.2].map((t) => particles(t)),
  pop: [0, 0.1, 0.2, 0.3, 0.45, 0.6].map(popCurve),
  liveliness: [-3.1, 0, 1.45, 1.5, 2.2, 7.77, 123.4, 1e4 + 0.3].map((t) => liveliness(t)),
  eyePoses: [[28.49, 28.62, -13], [-26, 10, 0], [80, -20, 5], [0, 0, 0]].map(([yaw, pitch, roll]) => eyePoses({ yaw: yaw!, pitch: pitch!, roll: roll! }, 100, 16)),
  sequence: SEQUENCE,
  cycles,
  engine: engineCases,
  plush,
}

writeFileSync('test/fixtures/goldens.json', JSON.stringify(out))
console.log(`${engineCases.length} engine scenarios, ${engineCases.reduce((n, c) => n + c.frames.length, 0)} frames`)
