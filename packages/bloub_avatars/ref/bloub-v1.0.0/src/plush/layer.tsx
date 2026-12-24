import { Fragment, memo, useLayoutEffect } from 'react'
import type { SyntheticEvent } from 'react'
import type { RenderedEye } from '../core/engine.js'
import type { BotLayerContext } from '../components/BloubBot.js'
import { NOTIF_BLUE } from '../core/decor.js'
import { BODY_RADIUS } from '../core/geometry.js'
import { r2, r4 } from '../core/math.js'
import { PlushBody } from './body.js'
import type { BodyChange } from './body.js'
import type { PlushPad } from './catalogue.js'
import { padExtent, padPieces } from './slices.js'
import type { PadPiece } from './slices.js'
import {
  dotsVisibility,
  faceGrowth,
  lidMask,
  restCapsule,
  unsquash,
  padFadeLevel,
  sleepZs,
  thinkingDots,
} from './motion.js'
import type { DotsTrack, PadFade } from './motion.js'
import { FINAL_FRAME, transitionFrame } from './transition.js'
import type { PlushTransition, TransitionFrame } from './transition.js'
import { equalContent } from '../utils/equal.js'

interface PlushLayerProps {
  context: BotLayerContext
  onReady: (context: BotLayerContext) => void
  onImageError: () => void
  change: BodyChange
  transition: PlushTransition
  frozen?: boolean
  onStep?: (step: Pick<TransitionFrame, 'switched' | 'finished'>) => void
  size?: number
  pads: readonly [PlushPad, PlushPad]
  eyeScale?: number
  padFade?: PadFade
  padHref: (file: string) => string
  dot: string | null
  notif: string | null
  dots: DotsTrack
  zs: DotsTrack
}

interface BallProps {
  image: string | null
  fill: string
  x: number
  y: number
  r: number
  opacity?: number
}

type EyeProps = {
  id: string
  eye: RenderedEye
  pad: PlushPad
  previous?: PlushPad
  fade: number
  sleep: number
  scale: number
  dx: number
  dy: number
  href: (file: string) => string
}

const BALL_SIZE = 0.8

const Z_STROKE = 0.24

function r1(v: number) {
  return Math.round(v * 10) / 10
}

const SEAM = '#1c1a1d'
const SEAM_SHADOW = 0.42
const SEAM_STROKE = 0.2

const PLUS = {
  mixBlendMode: 'plus-lighter',
} as const

const ISOLATE = {
  isolation: 'isolate',
} as const

function Ball({ image, fill, x, y, r, opacity }: BallProps) {
  if (!image) {
    return (
      <circle
        cx={r2(x)}
        cy={r2(y)}
        r={r4(r)}
        fill={fill}
        opacity={opacity === undefined ? undefined : r4(opacity)}
      />
    )
  }

  const radius = r / BALL_SIZE

  return (
    <image
      href={image}
      x={x - radius}
      y={y - radius}
      width={2 * radius}
      height={2 * radius}
      opacity={opacity}
    />
  )
}

// Only body transitions move the texture. Eyes, badges and dots follow the sampled frame.
function PlushLayer(props: PlushLayerProps) {
  const { context, change, transition, onStep, onReady, pads, padFade, eyeScale = 1 } = props
  const frame = context.frame()
  const t = context.time()
  const clock = context.clock()
  const step = props.frozen ? FINAL_FRAME : transitionFrame(transition, clock - change.startTime)
  const { sx, sy, switched, finished } = step

  useLayoutEffect(() => {
    onReady(context)
  }, [context, onReady])

  useLayoutEffect(() => {
    onStep?.({ switched, finished })
  }, [switched, finished, onStep, change.startTime])

  const fade = padFade ? padFadeLevel(padFade, clock) : 1
  const sleep = dotsVisibility(props.zs, t)

  const recoil =
    eyeScale === 1 || !frame.eyes.length
      ? null
      : faceGrowth(
          frame.eyes.map((eye) => {
            const pad = pads[eye.side]
            const m = [...eye.coefficients]
            m[4] = (m[4] ?? 0) + pad.dx * BODY_RADIUS
            m[5] = (m[5] ?? 0) + pad.dy * BODY_RADIUS

            return { m, w: eye.w, h: eye.h }
          }),
          eyeScale,
        )

  const notif = frame.notif

  function onImageError({ target }: SyntheticEvent<SVGGElement>) {
    // During a dissolve the old image can still fail after its replacement is ready.
    if (
      change.before.url !== change.after.url &&
      target instanceof Element &&
      target.getAttribute('href') === change.before.url
    ) {
      return
    }

    props.onImageError()
  }

  return (
    <g visibility={change.after.url === null ? 'hidden' : undefined}>
      <g
        onErrorCapture={onImageError}
        opacity={frame.bodyAlpha}
        transform={sx === 1 && sy === 1 ? undefined : `scale(${sx},${sy})`}
      >
        <PlushBody change={change} transition={transition} frame={step} size={props.size} />
        {frame.eyes.map((eye, i) => (
          <Eye
            key={eye.side}
            id={`${context.uid}-eyelid-${eye.side}`}
            eye={eye}
            pad={pads[eye.side]}
            previous={padFade?.from?.[eye.side]}
            fade={fade}
            sleep={sleep}
            href={props.padHref}
            scale={eyeScale}
            dx={recoil?.[i]?.x ?? 0}
            dy={recoil?.[i]?.y ?? 0}
          />
        ))}
      </g>
      {thinkingDots(props.dots, t).map((dot, i) => (
        <Ball
          key={i}
          image={props.dot}
          fill={context.ink()}
          x={dot.x * BODY_RADIUS}
          y={dot.y * BODY_RADIUS}
          r={dot.r * BODY_RADIUS}
          opacity={dot.opacity}
        />
      ))}
      {sleepZs(props.zs, t).map((z, i) => {
        const h = (z.size * BODY_RADIUS) / 2
        const cx = z.x * BODY_RADIUS
        const cy = z.y * BODY_RADIUS

        return (
          <path
            key={i}
            d={`M${r1(cx - h)},${r1(cy - h)}H${r1(cx + h)}L${r1(cx - h)},${r1(cy + h)}H${r1(cx + h)}`}
            fill="none"
            stroke={context.ink()}
            strokeWidth={r1(z.size * BODY_RADIUS * Z_STROKE)}
            strokeLinecap="round"
            strokeLinejoin="round"
            opacity={z.opacity}
          />
        )
      })}
      {notif && <Ball image={props.notif} fill={NOTIF_BLUE} {...notif} />}
    </g>
  )
}

const Eye = memo(function Eye({ id, eye, pad, previous, fade, sleep, scale, dx, dy, href }: EyeProps) {
  const old = previous && previous.file !== pad.file && fade < 1 ? previous : null
  const m = eye.coefficients
  const capsule = restCapsule(m, eye.open, eye.rest, eye.w, eye.h)

  // Stabilize the slice boundaries before they determine the nested SVG viewBoxes.
  const w = r4(capsule.w)
  const h = r4(capsule.h)

  if (w <= 0 || h <= 0) {
    return null
  }

  const pieces = padPieces(pad, w, h)
  const axes = unsquash(m, eye.open)
  const correction = axes ? `matrix(${axes.map(r4).join(',')},0,0)` : undefined
  const lid = lidMask(m, eye.open, eye.rest, { x: w / 2, y: h / 2 }, padExtent(pieces))
  const ox = r4(pad.dx * BODY_RADIUS + dx)
  const oy = r4(pad.dy * BODY_RADIUS + dy)
  const cx = r4(ox + (lid?.x ?? 0))
  const cy = r4(oy + (lid?.y ?? 0))
  const transform = `translate(${ox},${oy}) ${eye.matrix}${scale !== 1 ? ` scale(${scale})` : ''}`

  function drawPad(p: PlushPad, slices: PadPiece[], opacity: number) {
    return (
      <g opacity={opacity < 1 ? opacity : undefined} transform={correction} style={ISOLATE}>
        {slices.map((s, i) => (
          <svg
            key={i}
            x={s.x}
            y={s.y}
            width={s.w}
            height={s.h}
            viewBox={s.viewBox}
            preserveAspectRatio="none"
            style={PLUS}
          >
            <image href={href(p.images[s.src])} width="1" height="1" preserveAspectRatio="none" />
          </svg>
        ))}
      </g>
    )
  }

  return (
    <Fragment>
      {sleep < 1 && (
        <g mask={lid ? `url(#${id})` : undefined}>
          {lid && (
            <mask id={id}>
              <g transform={`translate(${cx},${cy}) scale(1,${r4(lid.s)}) translate(${-cx},${-cy})`}>
                <g transform={transform}>
                  <g transform={correction}>
                    {lid.bands.map((band, i) => (
                      <rect
                        key={i}
                        x={-r4(band.w)}
                        y={-r4(band.h)}
                        width={2 * r4(band.w)}
                        height={2 * r4(band.h)}
                        rx={r4(band.r)}
                        fill="#fff"
                        fillOpacity={band.alpha}
                      />
                    ))}
                  </g>
                </g>
              </g>
            </mask>
          )}
          <g transform={transform} opacity={r4(eye.alpha)}>
            {old && drawPad(old, padPieces(old, w, h), (1 - sleep) * (1 - fade))}
            {drawPad(pad, pieces, (1 - sleep) * (old ? fade : 1))}
          </g>
        </g>
      )}
      {sleep > 0 && (
        <g transform={transform} opacity={r4(eye.alpha)}>
          <path
            d={`M${r1(-eye.w / 2)},0Q0,${r1(eye.w * SEAM_SHADOW)} ${r1(eye.w / 2)},0`}
            fill="none"
            stroke={SEAM}
            strokeWidth={r1(eye.w * SEAM_STROKE)}
            strokeLinecap="round"
            opacity={sleep}
          />
        </g>
      )}
    </Fragment>
  )
}, equalContent)

export { PlushLayer }
export type { PlushLayerProps }
