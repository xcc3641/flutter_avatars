// @vitest-environment happy-dom
import { StrictMode, useState } from 'react'
import type { ReactNode, RefObject } from 'react'
import { flushSync } from 'react-dom'
import { createRoot } from 'react-dom/client'
import { describe, expect, it, onTestFinished, vi } from 'vitest'
import { BloubBot } from './BloubBot'
import type { BloubBotRef, BloubBotProps } from './BloubBot'
import { defaultCycle, makeBlock } from '../core/cycles'
import type { BotFrame } from '../core/engine'
import { spinLook } from '../core/gaze'
import { BotEngine } from '../core/engine'
import type { StateId } from '../core/states'
import { EXPRESSION_BY_ID } from '../core/expressions'
import { SHAPE_BY_ID } from '../core/shapes'

function manualClock() {
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] })
  let pending: FrameRequestCallback | null = null
  const request = vi.fn((callback: FrameRequestCallback) => {
    pending = callback
    return 1
  })

  vi.stubGlobal('requestAnimationFrame', request)
  vi.stubGlobal('cancelAnimationFrame', () => {
    pending = null
  })
  onTestFinished(() => {
    vi.useRealTimers()
    vi.unstubAllGlobals()
  })

  return {
    request,
    get running() {
      return pending !== null
    },

    advance(ms: number) {
      const callback = pending
      pending = null
      flushSync(() => callback?.(ms))
    },
  }
}

function mount() {
  const host = document.createElement('div')
  const root = createRoot(host)
  onTestFinished(() => root.unmount())

  function render(node: ReactNode) {
    flushSync(() => root.render(node))
  }

  return { host, render }
}

function botRef(): RefObject<BloubBotRef | null> {
  return { current: null }
}

describe('BloubBot React', () => {
  it('exposes the mounted SVG and cleans up the callback ref', () => {
    const { host, render } = mount()
    const cleanup = vi.fn()
    const ref = vi.fn((_bot: BloubBotRef | null) => cleanup)

    render(<BloubBot frozenAt={0} ref={ref} />)
    expect(ref.mock.calls[0]![0]?.svg).toBe(host.querySelector('svg'))
    expect(host.querySelector('mask path')?.getAttribute('d')).toBeTruthy()
    expect(cleanup).not.toHaveBeenCalled()
    render(null)
    expect(cleanup).toHaveBeenCalledOnce()
  })

  it('updates the default SVG mask as playback advances', () => {
    const clock = manualClock()
    const { host, render } = mount()
    const engine = new BotEngine(100, 'thinking')

    render(<BloubBot state="thinking" />)
    clock.advance(0)
    expect(host.querySelector('mask path')?.getAttribute('d')).toBe(engine.sample(0).bodyPath)

    clock.advance(50)
    expect(host.querySelector('mask path')?.getAttribute('d')).toBe(engine.sample(0.05).bodyPath)
  })

  it('reports seeks and only announces a preview when it enters a new block', () => {
    const onBlockChange = vi.fn()
    const onStateChange = vi.fn()
    const p = player({ frozenAt: 0, onBlockChange, onStateChange })

    p.seek(1)
    expect(onBlockChange).toHaveBeenCalledExactlyOnceWith(1)
    expect(onStateChange).toHaveBeenCalledExactlyOnceWith('thinking')
    onStateChange.mockClear()

    p.renderAt(0.5)
    expect(onStateChange).toHaveBeenCalledExactlyOnceWith('idle')
    p.renderAt(1)
    expect(onStateChange).toHaveBeenCalledTimes(1)
    p.renderAt(3)
    expect(onStateChange.mock.calls).toEqual([['idle'], ['thinking']])
    expect(onBlockChange).toHaveBeenCalledTimes(1)
  })

  it.each([60, 30, 24, 15])('draws %i fps with rounded 60 Hz timestamps', (fps) => {
    const onElapsedChange = vi.fn()
    const { timer } = player({ playing: true, fps, onElapsedChange })
    timer.advance(0)
    onElapsedChange.mockClear()

    for (let i = 1; i <= 60; i++) {
      vi.advanceTimersByTime(1000 / 60)
      timer.advance(Math.round((i * 10000) / 60) / 10)
    }

    expect(onElapsedChange).toHaveBeenCalledTimes(fps)
  })

  it('sleeps between low-rate frames until the cap is removed', () => {
    const { timer, update } = player({ playing: true, fps: 30 })
    timer.advance(16)
    expect(timer.running).toBe(false)
    vi.advanceTimersByTime(30)
    expect(timer.running).toBe(true)

    update({ playing: true })
    timer.advance(48)
    expect(timer.running).toBe(true)
  })

  it('shares a single frame request between bots with the same rate', () => {
    const timer = manualClock()
    const first = mount()
    const second = mount()
    const a: number[] = []
    const b: number[] = []
    let time = 16

    first.render(<BloubBot playing fps={30} onElapsedChange={() => a.push(time)} />)
    timer.advance(time)
    second.render(<BloubBot playing fps={30} onElapsedChange={() => b.push(time)} />)
    expect(timer.request).toHaveBeenCalledOnce()
    a.length = 0
    b.length = 0
    timer.request.mockClear()

    for (time = 50; time <= 186; time += 34) {
      vi.advanceTimersByTime(34)
      timer.advance(time)
    }

    expect(a).toEqual([50, 84, 118, 152, 186])
    expect(b).toEqual(a)
    expect(timer.request).toHaveBeenCalledTimes(a.length)
    first.render(null)
    second.render(null)
    expect(timer.running).toBe(false)
  })

  it('keeps animation time accurate across slow frames', () => {
    const onElapsedChange = vi.fn()
    const { timer } = player({ playing: true, fps: 5, onElapsedChange })

    for (let ms = 0; ms <= 2000; ms += 200) {
      vi.advanceTimersByTime(200)
      timer.advance(ms)
    }

    expect(onElapsedChange.mock.lastCall?.[0]).toBeCloseTo(2)
  })

  it('suspends offscreen avatars and resumes them on entry', () => {
    const timer = manualClock()
    let observed: ((entries: { isIntersecting: boolean }[]) => void) | undefined

    vi.stubGlobal(
      'IntersectionObserver',
      class {
        constructor(callback: (entries: { isIntersecting: boolean }[]) => void) {
          observed = callback
        }

        observe() {}

        disconnect() {}
      },
    )

    mount().render(<BloubBot playing />)
    expect(timer.running).toBe(true)

    observed?.([{ isIntersecting: false }])
    expect(timer.running).toBe(false)

    observed?.([{ isIntersecting: true }])
    expect(timer.running).toBe(true)
  })

  it('starts inside the same transition as a cycle preview without reporting a block change', () => {
    const cycle = defaultCycle().blocks
    const phase = cycle[0]!.duration + 0.05
    const onBlockChange = vi.fn()
    const p = player({ cycle, playing: true, initialPhase: phase, onBlockChange })
    expect(p.frame().eyes).toHaveLength(2)
    expect(p.frame()).toEqual(p.renderAt(phase))
    expect(onBlockChange).not.toHaveBeenCalled()
  })

  it('finishes transitions before pausing and ignores wall time spent paused', () => {
    const p = player({})
    p.advance(30)
    expect(p.timer.running).toBe(true)

    p.update({ paused: true })
    p.advance(250)
    expect(p.timer.running).toBe(false)
    const settled = p.frame()

    p.update({})
    expect(p.timer.running).toBe(true)
    p.advance(1, 5000)
    expect(p.frame()).toEqual(settled)
    p.advance(10)
    expect(p.frame()).not.toEqual(settled)

    p.update({ paused: true })
    p.advance(250)
    expect(p.timer.running).toBe(false)
    p.update({ paused: true, expression: 'surprised' })
    p.advance(Math.ceil(BotEngine.SHAPE_MORPH / 0.02))
    expect(p.timer.running).toBe(true)
    p.advance(250)
    expect(p.timer.running).toBe(false)
  })

  it('keeps a controlled seek offset when React echoes the block back', () => {
    const bot = botRef()
    const elapsed = vi.fn()
    const cycle = defaultCycle().blocks

    function Player() {
      const [block, setBlock] = useState(0)
      const [state, setState] = useState(cycle[0]!.state)

      return (
        <BloubBot
          ref={bot}
          cycle={cycle}
          block={block}
          state={state}
          onBlockChange={setBlock}
          onStateChange={setState}
          onElapsedChange={elapsed}
        />
      )
    }

    mount().render(<Player />)
    elapsed.mockClear()
    flushSync(() => bot.current!.seek(2, 0.37))
    expect(elapsed.mock.calls).toEqual([[0.37]])
  })

  it('only observes live avatars and cleans up a Strict Mode remount', () => {
    const clock = manualClock()
    const watched = new Set<Element>()

    vi.stubGlobal(
      'IntersectionObserver',
      class {
        element?: Element

        observe(element: Element) {
          this.element = element
          watched.add(element)
        }

        disconnect() {
          if (this.element) {
            watched.delete(this.element)
          }
        }
      },
    )

    const bot = botRef()
    const { render } = mount()

    function update(frozenAt?: number) {
      render(
        <StrictMode>
          <BloubBot ref={bot} frozenAt={frozenAt} />
        </StrictMode>,
      )
    }

    update(1)
    const svg = bot.current!.svg
    expect(watched.size).toBe(0)
    expect(clock.running).toBe(false)
    update()
    expect(watched).toEqual(new Set([svg]))
    expect(clock.running).toBe(true)
    update(2)
    expect(bot.current!.svg).toBe(svg)
    expect(watched.size).toBe(0)
    expect(clock.running).toBe(false)
    update()
    render(null)
    expect(watched.size).toBe(0)
    expect(clock.running).toBe(false)
    expect(bot.current).toBeNull()
  })
})

function player(initial: BloubBotProps) {
  const timer = manualClock()
  const ref = botRef()
  const { render } = mount()
  let snapshot: BotFrame
  let now = 1000

  function update(props: BloubBotProps) {
    render(
      <BloubBot
        {...props}
        ref={ref}
        layer={({ frame }) => {
          snapshot = frame()
          return null
        }}
      />,
    )
  }

  update(initial)

  if (initial.follow) {
    vi.spyOn(ref.current!.svg, 'getBoundingClientRect').mockReturnValue(new DOMRect(0, 0, 100, 100))
  }

  return {
    update,
    timer,
    advance(count: number, step = 20) {
      for (let i = 0; i < count && timer.running; i++) {
        timer.advance((now += step))
      }
    },

    frame() {
      return snapshot
    },

    renderAt(seconds: number) {
      flushSync(() => ref.current!.renderAt(seconds))
      return snapshot
    },

    seek(index: number, offset?: number) {
      flushSync(() => ref.current!.seek(index, offset))
    },
  }
}

describe('playback and fixed frames', () => {
  it('samples a cycle independently of seek history and the live clock', () => {
    const p = player({ playing: true })
    const direct = p.renderAt(5.02)
    expect(direct.dots).toHaveLength(2)
    p.renderAt(3)
    expect(p.renderAt(5.02)).toEqual(direct)
    p.renderAt(7)
    expect(p.renderAt(5.02)).toEqual(direct)
    p.advance(150)
    expect(p.frame().eyes).toHaveLength(0)
    p.renderAt(1)
    p.advance(1)
    expect(p.frame().dots).toHaveLength(2)
  })

  it('uses current props at zero and samples scripts on the first frozen frame', () => {
    const p = player({ frozenAt: 0.75, gaze: spinLook })
    expect(p.frame().eyes).toHaveLength(0)
    p.update({ frozenAt: 0.75 })
    expect(p.frame().eyes).toHaveLength(2)
    p.update({ frozenAt: 0, state: 'thinking' })
    expect(p.frame()).toEqual(new BotEngine(100, 'thinking').sample(0))
    p.update({ frozenAt: 0, shape: 'triangle', expression: 'happy' })
    expect(p.frame()).toEqual(
      new BotEngine(100, 'idle', SHAPE_BY_ID.get('triangle')!.radii, EXPRESSION_BY_ID.get('happy')!).sample(
        0,
      ),
    )
    p.update({})
    p.advance(150)
    p.update({ frozenAt: 1.1, state: 'thinking' })
    expect(p.frame()).toEqual(new BotEngine(100, 'thinking').sample(1.1))
  })

  it('starts the cycle when unfreezing and ignores invalid seeks', () => {
    const moved = vi.fn()
    const props = { playing: true, onBlockChange: moved }
    const p = player({ ...props, frozenAt: 0 })
    p.update(props)
    p.seek(-1)
    p.seek(100)
    p.advance(151)
    expect(moved.mock.calls).toEqual([[1]])
    expect(p.frame().dots).toHaveLength(2)
  })

  it('uses the initial and requested elapsed seconds for pose geometry', () => {
    const p = player({ cycle: [makeBlock('burst')], playing: true, elapsed: 1.9 })
    p.advance(26)
    expect(p.frame().bodyPath).toMatch(/^M(?:99|100)\./)
    p.seek(0, 0.3)
    p.advance(10)
    expect(p.frame().dots).toHaveLength(3)
    expect(p.frame().bodyPath).toMatch(/^M1[67]\./)
  })

  it('restarts a repeated state and carries fractional time through block boundaries', () => {
    const moved = vi.fn()
    const p = player({ cycle: [makeBlock('swirl')], playing: true })
    p.advance(25)
    expect(p.frame().arcs).toHaveLength(3)
    p.advance(65)
    expect(p.frame().arcs).toHaveLength(3)
    p.update({
      cycle: [
        { state: 'idle', duration: 1 },
        { state: 'wink', duration: 1 },
      ],
      playing: true,
      onBlockChange: moved,
    })
    p.advance(1200, 50)
    expect(moved).toHaveBeenCalledTimes(60)
  })

  it('counts elapsed time from a first animation frame timestamp of zero', () => {
    const onElapsedChange = vi.fn()
    const p = player({ playing: true, onElapsedChange })
    p.timer.advance(0)
    p.timer.advance(20)
    expect(onElapsedChange).toHaveBeenLastCalledWith(0.02)
  })

  it('starts a standalone animation at its own phase', () => {
    const p = player({ state: 'orbit', initialPhase: 2.5 })
    expect(p.frame()).toEqual(new BotEngine(100, 'orbit').sample(2.5))
  })

  it('starts the gaze script at the cycle phase and continues from there', () => {
    const p = player({ playing: true, initialPhase: 0.5, gaze: spinLook })
    expect(p.frame()).toEqual(p.renderAt(0.5))
    p.advance(2)
    expect(p.frame()).toEqual(p.renderAt(0.52))
  })

  it('switches from a custom cycle to the requested standalone state', () => {
    const p = player({ cycle: [makeBlock('thinking')], playing: true })
    p.update({ state: 'notify' })
    p.advance(17, 62.5)
    expect(p.frame()).toEqual(new BotEngine(100, 'notify').sample(1))
  })

  it('reports zero progress when mounted with an empty cycle', () => {
    const onElapsedChange = vi.fn()
    player({ cycle: [], elapsed: 2, playing: true, onElapsedChange })
    expect(onElapsedChange).toHaveBeenCalledExactlyOnceWith(0)
  })

  it.each([undefined, 1])('restarts a refilled cycle at the selected block (%s)', (block) => {
    const onElapsedChange = vi.fn()
    const onStateChange = vi.fn()
    const props = { playing: true, block, onElapsedChange, onStateChange }
    const cycle = [makeBlock('idle'), makeBlock('thinking')]
    const p = player({ ...props, cycle: block === undefined ? [makeBlock('thinking')] : cycle })
    p.advance(10)
    p.update({ ...props, cycle: [] })
    p.advance(150)
    expect(p.frame().eyes).toHaveLength(2)
    expect(onElapsedChange).toHaveBeenLastCalledWith(0)

    p.update({ ...props, cycle })
    p.advance(1)
    expect(onElapsedChange.mock.lastCall?.[0]).toBeCloseTo(0.02)
    expect(onStateChange).toHaveBeenLastCalledWith(cycle[block ?? 0]!.state)
  })

  it('aligns the pose with the block offset when playback starts after a delay', () => {
    const props = { cycle: [makeBlock('burst')], elapsed: 0, onElapsedChange: vi.fn() }
    const p = player(props)
    p.advance(151)
    p.update({ ...props, playing: true })
    p.advance(25)
    expect(props.onElapsedChange.mock.lastCall?.[0]).toBeCloseTo(0.5)
    expect(p.frame().dots).toHaveLength(3)
  })

  it('holds cycle progress during settling and resumes from the same offset', () => {
    const moved = vi.fn()
    const cycle = (['wide', 'notify'] as const).map((state) => ({ state, duration: 0.15 }))
    const props = { playing: true, cycle, onBlockChange: moved }
    const p = player(props)
    p.advance(6)
    p.update({ ...props, paused: true })
    p.advance(100)
    expect(p.timer.running).toBe(false)
    expect(moved).not.toHaveBeenCalled()
    p.update(props)
    p.advance(3)
    expect(moved).not.toHaveBeenCalled()
    p.advance(1)
    expect(moved).toHaveBeenCalledExactlyOnceWith(1)
  })

  it.each([{ playing: false }, { paused: true }])(
    'preserves an in-progress transition across %o',
    (pause) => {
      const cycle = (['idle', 'thinking'] as const).map((state) => ({ state, duration: 2 }))
      const onStateChange = vi.fn()
      const props = { playing: true, cycle, onStateChange }
      const p = player(props)
      p.advance(103)
      onStateChange.mockClear()
      p.update({ ...props, ...pause })
      p.advance(2)
      const before = p.frame().eyes[0]!.alpha
      p.update(props)
      p.advance(1, 1)
      expect(p.frame().eyes[0]!.alpha).toBeCloseTo(before, 1)
      expect(onStateChange).not.toHaveBeenCalled()
    },
  )

  it.each([undefined, 0.3])('resumes the pose and progress together with elapsed=%s', (elapsed) => {
    const onElapsedChange = vi.fn()
    const props = { cycle: [makeBlock('burst')], playing: true, onElapsedChange }
    const p = player(props)
    p.advance(3)
    p.update({ ...props, paused: true })
    p.advance(70)
    p.update({ ...props, elapsed })
    p.advance(4)
    const time = (elapsed ?? 0.04) + 0.06
    expect(onElapsedChange.mock.lastCall?.[0]).toBeCloseTo(time)
    expect(p.frame().dots).toHaveLength(p.renderAt(time).dots.length)
  })

  it('restores the settled paused frame after leaving a frozen preview', () => {
    const props = { paused: true, state: 'thinking' as const }
    const p = player(props)
    p.advance(80)
    const settled = p.frame()
    p.update({ ...props, frozenAt: 5 })
    expect(p.frame()).not.toEqual(settled)
    p.update(props)
    p.advance(1)
    expect(p.frame()).toEqual(settled)
  })

  it.each([true, false])('accepts later state changes after a manual preview (frozen = %s)', (frozen) => {
    const props = { onStateChange: vi.fn(), frozenAt: frozen ? 0 : undefined }
    const p = player({ ...props, state: 'idle' })
    p.renderAt(3)
    p.advance(30)
    p.update({ ...props, state: 'thinking', frozenAt: frozen ? 1 : undefined })
    p.advance(60)
    expect(p.frame().dots).toHaveLength(2)
  })

  it('turns forward into pointer tracking without first spinning backwards', () => {
    const p = player({ follow: true })

    const start = p.frame().eyes[0]!.coefficients[4]
    p.advance(3, 1000 / 60)
    expect(p.frame().eyes[0]?.coefficients[4]).toBeGreaterThan(start)

    p.advance(64, 1000 / 60)
    expect(p.frame().eyes).toHaveLength(2)
    expect(p.frame().eyes[0]!.coefficients[4]).toBeLessThan(0)
  })

  it('resumes tracking during release without snapping back to the resting pose', () => {
    const p = player({ follow: true })

    p.advance(70)
    p.update({ follow: false })
    p.advance(1)
    const x = p.frame().eyes[0]!.coefficients[4]
    p.update({ follow: true })
    p.advance(1)
    expect(Math.abs(p.frame().eyes[0]!.coefficients[4] - x)).toBeLessThan(12)
  })

  it('blends from the pointer back to a scripted gaze', () => {
    const gaze = () => ({ yaw: 40, pitch: 0, mix: 1, spin: 0, wander: 0 })
    const p = player({ follow: true, gaze })
    window.dispatchEvent(
      new PointerEvent('pointermove', { clientX: -500, clientY: 50, pointerType: 'mouse' }),
    )
    p.advance(100)
    const before = p.frame().eyes[0]!.coefficients[4]
    expect(before).toBeLessThan(0)
    p.update({ gaze })
    p.advance(1)
    expect(Math.abs(p.frame().eyes[0]!.coefficients[4] - before)).toBeLessThan(12)
    p.advance(60)
    expect(p.frame().eyes[0]!.coefficients[4]).toBeGreaterThan(0)
  })

  it('keeps intermediate transitions on a tick spanning two boundaries', () => {
    const cycle = (['idle', 'thinking', 'wink'] as const).map((state) => ({
      state,
      duration: state === 'wink' ? 1 : 0.02,
    }))
    const p = player({ cycle, playing: true })
    p.advance(2, 60)
    const live = p.frame()
    expect(live).toEqual(p.renderAt(0.06))
  })

  it('keeps transitions across multiple laps but only reports the visible block', () => {
    const moved = vi.fn()
    const cycle = (['idle', 'thinking'] as const).map((state) => ({ state, duration: 0.04 }))
    const p = player({ cycle, playing: true, fps: 5, onBlockChange: moved })
    p.timer.advance(0)
    vi.advanceTimersByTime(200)
    p.timer.advance(200)

    const reference = new BotEngine()

    for (let i = 1; i <= 5; i++) {
      reference.setState(cycle[i % 2]!.state, i * 0.04)
    }

    expect(p.frame().dots).toEqual(reference.sample(0.2).dots)
    expect(moved).toHaveBeenCalledExactlyOnceWith(1)
  })
})

it('keeps a manually sampled frame when a controlled parent echoes its state', () => {
  const ref = botRef()
  let time = 0
  let frame: BotFrame | undefined

  function Preview({ at }: { at: number }) {
    const [state, setState] = useState<StateId>('idle')

    return (
      <BloubBot
        ref={ref}
        frozenAt={at}
        state={state}
        onStateChange={setState}
        layer={(ctx) => {
          time = ctx.time()
          frame = ctx.frame()
          return null
        }}
      />
    )
  }

  const { render } = mount()
  render(<Preview at={0} />)
  flushSync(() => ref.current!.renderAt(3))
  expect(time).toBe(3)
  render(<Preview at={1} />)
  expect(frame).toEqual(new BotEngine(100, 'thinking').sample(1))
})
