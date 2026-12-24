'use client'

import { useId, useImperativeHandle, useLayoutEffect, useRef, useState, useSyncExternalStore } from 'react'
import type { CSSProperties, ReactElement, ReactNode, Ref } from 'react'
import { NOTIF_BLUE } from '../core/decor.js'
import type { BotFrame } from '../core/engine.js'
import type { GazeScript } from '../core/gaze.js'
import type { BotExpression, ExpressionId } from '../core/expressions.js'
import { inkColor } from '../core/shapes.js'
import type { ShapeId } from '../core/shapes.js'
import type { Block } from '../core/cycles.js'
import { HALF_VIEWBOX, BODY_RADIUS } from '../core/geometry.js'
import { r2, r4 } from '../core/math.js'
import type { StateId } from '../core/states.js'
import { createPlayer } from './player.js'

/** Imperative controls available through the `BloubBot` ref. */
interface BloubBotRef {
  /** The mounted root SVG element. */
  readonly svg: SVGSVGElement

  /**
   * Select a cycle block for playback. Use `renderAt` to draw a frame while frozen.
   *
   * @param index - Zero-based block index.
   * @param offset - Elapsed seconds within the block. Defaults to zero.
   */
  seek(index: number, offset?: number): void

  /** Draw a frame at the given cycle time in seconds without advancing the playback clock. */
  renderAt(seconds: number): void
}

/** Frame data and timing controls for a custom SVG layer. */
interface BotLayerContext {
  /** Read the frame for the current render. */
  frame: () => BotFrame
  /** Read the sampled time in seconds, including a frozen or manually rendered time. */
  time: () => number
  /** Read the live playback clock in seconds. Manual renders do not advance it. */
  clock: () => number
  /** Delay pausing by this many seconds of playback time so a layer can finish its transition. */
  hold: (seconds: number) => void
  /** Read the resolved body color as a six-digit hex string. */
  ink: () => string
  /** Instance ID for namespacing SVG masks, gradients and filters. */
  uid: string
}

/** Appearance, playback controls and event handlers for `BloubBot`. */
interface BloubBotProps {
  /** Width and height of the SVG in CSS pixels. Defaults to 320. */
  size?: number
  /** Resting body shape for states that use the base body. Defaults to `circle`. */
  shape?: ShapeId
  /** Body color as a palette name or `#RRGGBB`. Defaults to `ink`. */
  color?: string
  /** Preset ID or custom face for `idle` and `swirl`. Defaults to `neutral`. */
  expression?: ExpressionId | BotExpression
  /** CSS color behind the eye cutouts and distant particles. Defaults to `#f9f9f9`. */
  paper?: string
  /** Accessible name for the SVG. Defaults to "Animated Bloub avatar". */
  ariaLabel?: string
  /**
   * Sample the current state at a fixed time in seconds and stop the animation loop.
   * To select a block by cycle time, use the ref's `renderAt` method.
   */
  frozenAt?: number
  /** Ordered playback blocks. Defaults to `defaultCycle().blocks`. An empty cycle uses `state` or `idle`. */
  cycle?: readonly Block[]
  /** Track a non-touch pointer in `idle` and `swirl`. Enabling this takes priority over `gaze`. */
  follow?: boolean
  /** Compute a look from seconds since the script started. Pass `null` to clear it. */
  gaze?: GazeScript | null
  /** Zero-based cycle index. Changing it selects the new block from its start. */
  block?: number
  /** Animation to display independently of a cycle. Defaults to `idle` when used on its own. */
  state?: StateId
  /** Advance through the cycle on repeat. Defaults to `false`, which still animates the current state. */
  playing?: boolean
  /** Seconds into the block on mount or when playback resumes. Changing this alone does not seek. */
  elapsed?: number
  /** Maximum frames per second. Omit or pass zero to use the browser's refresh rate. */
  fps?: number
  /** Suspend playback offscreen or in a hidden tab. Defaults to `true`. */
  autoPause?: boolean
  /** Pause the cycle and stop drawing once transitions settle. Pointer tracking stays active. */
  paused?: boolean
  /** Starting offset in seconds, read once on mount and ignored when `frozenAt` is set. */
  initialPhase?: number
  /** Replace the body, eyes, particles and badge. Orbit paths still surround this layer. */
  layer?: (context: BotLayerContext) => ReactNode
  /** Receives the new block index when `seek` or automatic playback moves to a different block. */
  onBlockChange?: (value: number) => void
  /** Receives the block's state when a block is applied or `renderAt` enters a different block. */
  onStateChange?: (value: StateId) => void
  /** Receives elapsed seconds within the block when it is applied and on each playback tick. */
  onElapsedChange?: (value: number) => void
  /** Access the SVG element, `seek` and `renderAt` through a `BloubBotRef`. */
  ref?: Ref<BloubBotRef>
  /** CSS class names applied to the root SVG. */
  className?: string
  /** Inline styles applied to the root SVG. */
  style?: CSSProperties
}

interface AvatarProps extends BloubBotProps {
  cut?: string
  hideEyes?: boolean
}

/**
 * Renders an animated SVG avatar with a flat body or a custom layer.
 * Use `state` for one animation or pass `cycle` and `playing` for a repeating sequence.
 *
 * @example
 * ```tsx
 * import { BloubBot } from '@meowsora/bloub'
 *
 * <BloubBot shape="ghost" expression="curious" color="purple" size={96} />
 * ```
 */
const BloubBot: (props: BloubBotProps) => ReactElement = Avatar

function Avatar(props: AvatarProps) {
  const [player] = useState(() => createPlayer(props))
  const svg = useRef<SVGSVGElement>(null)

  useLayoutEffect(() => player.update(props), [player, props])

  useLayoutEffect(() => player.mount(svg.current!), [player])

  const frozen = props.frozenAt !== undefined

  useLayoutEffect(() => {
    if (!frozen) {
      return player.observe(svg.current!)
    }
  }, [player, frozen])

  useImperativeHandle(
    props.ref,
    () => ({
      svg: svg.current!,
      seek: player.seek,
      renderAt: player.renderAt,
    }),
    [player],
  )

  const uid = useId()
  const maskId = `bot-mask-${uid}`
  const sample = useSyncExternalStore(player.subscribe, player.frame, player.frame)
  const frame = props.hideEyes ? { ...sample, eyes: [] } : sample
  const { size = 320, color, paper = '#f9f9f9' } = props
  const ink = inkColor(color)
  const { notch, notif, arcs } = frame

  const dots = (
    <g>
      {frame.dots.map((dot, i) => {
        const fill =
          dot.color ??
          (dot.depth === undefined ? ink : `color-mix(in srgb, ${paper}, ${ink} ${r4(dot.depth * 100)}%)`)
        const opacity = r4(dot.opacity)
        const x = r4(dot.x)
        const y = r4(dot.y)

        return dot.d ? (
          <path
            key={i}
            fill={fill}
            opacity={opacity}
            d={dot.d}
            transform={`translate(${x} ${y}) rotate(${dot.rot ?? 0}) scale(${BODY_RADIUS})`}
          />
        ) : (
          <circle key={i} fill={fill} opacity={opacity} cx={x} cy={y} r={r4(dot.r)} />
        )
      })}
    </g>
  )

  function currents(side: 'back' | 'front') {
    return (
      <g fill="none" strokeLinecap="round">
        {arcs.map((arc) => (
          <path
            key={arc.id}
            d={arc[side]}
            stroke={`url(#${uid}-${arc.id})`}
            strokeWidth={arc.width}
            opacity={arc.opacity}
          />
        ))}
      </g>
    )
  }

  return (
    <svg
      ref={svg}
      width={size}
      height={size}
      viewBox={`${-HALF_VIEWBOX} ${-HALF_VIEWBOX} ${HALF_VIEWBOX * 2} ${HALF_VIEWBOX * 2}`}
      role="img"
      aria-label={props.ariaLabel ?? 'Animated Bloub avatar'}
      className={props.className}
      style={props.style}
    >
      <defs>
        {!props.layer && (
          <mask
            id={maskId}
            maskUnits="userSpaceOnUse"
            x={-HALF_VIEWBOX}
            y={-HALF_VIEWBOX}
            width={HALF_VIEWBOX * 2}
            height={HALF_VIEWBOX * 2}
          >
            <path d={frame.bodyPath} fill="#fff" />
            {frame.eyes.map((eye) => (
              <path key={eye.side} d={eye.d} transform={eye.matrix} opacity={r4(eye.alpha)} fill="#000" />
            ))}
            {notch && <circle cx={r2(notch.x)} cy={r2(notch.y)} r={r4(notch.r)} fill="#000" />}
          </mask>
        )}
        {arcs.map((arc) => (
          <linearGradient
            key={arc.id}
            id={`${uid}-${arc.id}`}
            gradientUnits="userSpaceOnUse"
            x1={arc.grad.x1}
            y1={arc.grad.y1}
            x2={arc.grad.x2}
            y2={arc.grad.y2}
          >
            {arc.grad.stops.map((stop, i) => (
              <stop key={i} offset={i / (arc.grad.stops.length - 1)} stopColor={stop} />
            ))}
          </linearGradient>
        ))}
      </defs>
      {currents('back')}
      {props.layer ? (
        props.layer({
          uid,
          frame: () => frame,
          time: player.time,
          clock: player.clock,
          hold: player.hold,
          ink: () => ink,
        })
      ) : (
        <>
          {frame.dotsBehind && dots}
          <g opacity={frame.bodyAlpha}>
            <path d={frame.bodyPath} fill={paper} />
            <g mask={`url(#${maskId})`}>
              <rect
                x={-HALF_VIEWBOX}
                y={-HALF_VIEWBOX}
                width={HALF_VIEWBOX * 2}
                height={HALF_VIEWBOX * 2}
                fill={ink}
              />
            </g>
          </g>
          {!frame.dotsBehind && dots}
          {notif && <circle cx={r2(notif.x)} cy={r2(notif.y)} r={r4(notif.r)} fill={NOTIF_BLUE} />}
        </>
      )}
      {currents('front')}
    </svg>
  )
}

export { Avatar, BloubBot }
export type { AvatarProps, BloubBotRef, BotLayerContext, BloubBotProps }
