import { useId, useLayoutEffect, useRef, useState } from 'react'
import { HALF_VIEWBOX } from '../core/geometry.js'
import type { PlushTransition, TransitionFrame } from './transition.js'
import { VIEWBOX_SIZE, createWarp } from './warp.js'
import type { WarpTextures } from './warp.js'

interface PlushBodyView {
  url: string | null
  crossOrigin?: 'anonymous'
  radii: readonly number[]
}

interface BodyChange {
  before: PlushBodyView
  after: PlushBodyView
  startTime: number
  textures?: WarpTextures
}

interface PlushBodyProps {
  change: BodyChange
  transition: PlushTransition
  frame: TransitionFrame
  size?: number
}

function image({ url, crossOrigin }: PlushBodyView, mask?: string) {
  return (
    url && (
      <image
        crossOrigin={crossOrigin}
        href={url}
        x={-HALF_VIEWBOX}
        y={-HALF_VIEWBOX}
        width={VIEWBOX_SIZE}
        height={VIEWBOX_SIZE}
        mask={mask ? `url(#${mask})` : undefined}
      />
    )
  )
}

function PlushBody(props: PlushBodyProps) {
  const { change, transition, frame } = props

  if (frame.body === 'both') {
    if (transition === 'warp') {
      return <WarpCanvas key={change.startTime} {...props} />
    }

    if (transition === 'dissolve') {
      return <Dissolve change={change} blend={frame.blend} />
    }
  }

  return image(frame.body === 'before' ? change.before : change.after)
}

function WarpCanvas({ change, size, frame }: PlushBodyProps) {
  const canvas = useRef<HTMLCanvasElement>(null)
  const connected = useRef(false)
  const renderer = useRef<ReturnType<typeof createWarp>>(null)
  const [failed, setFailed] = useState(false)
  const side = Math.round((size ?? VIEWBOX_SIZE) * (globalThis.devicePixelRatio || 1))
  const { before, after, textures } = change

  useLayoutEffect(() => {
    if (!textures) {
      return
    }

    const gl = (renderer.current ??= createWarp(canvas.current!, textures, before.radii, after.radii))

    if (!gl) {
      setFailed(true)
      return
    }

    connected.current = true

    return () => {
      connected.current = false

      // Strict Mode immediately reconnects effects on the same canvas. Losing its
      // context is irreversible, so dispose only after the last cleanup.
      queueMicrotask(() => {
        if (!connected.current) {
          gl.dispose()
          renderer.current = null
        }
      })
    }
  }, [before, after, textures])

  useLayoutEffect(() => {
    renderer.current?.draw(frame.blend)
  })

  if (failed || !textures) {
    return image(after)
  }

  return (
    <foreignObject x={-HALF_VIEWBOX} y={-HALF_VIEWBOX} width={VIEWBOX_SIZE} height={VIEWBOX_SIZE}>
      <canvas
        ref={canvas}
        width={side}
        height={side}
        style={{
          width: '100%',
          height: '100%',
          display: 'block',
        }}
      />
    </foreignObject>
  )
}

const BAND = 0.12

// Use a fixed noise field and animate its threshold to reveal the new body.
function Dissolve(props: { change: BodyChange; blend: number }) {
  const uid = useId()

  const slope = -1 / (0.4 * BAND)
  const origin = (props.blend * (1 + BAND) + 0.75) / BAND

  function filter(id: string, inverse: boolean) {
    const transfer = {
      slope: inverse ? -slope : slope,
      intercept: inverse ? 1 - origin : origin,
    }

    return (
      <filter
        id={id}
        filterUnits="userSpaceOnUse"
        primitiveUnits="userSpaceOnUse"
        x={-HALF_VIEWBOX}
        y={-HALF_VIEWBOX}
        width={VIEWBOX_SIZE}
        height={VIEWBOX_SIZE}
        colorInterpolationFilters="sRGB"
      >
        <feTurbulence type="fractalNoise" baseFrequency="0.05" numOctaves={4} seed={7} />
        <feColorMatrix type="matrix" values="1 0 0 0 0  1 0 0 0 0  1 0 0 0 0  0 0 0 0 1" />
        <feComponentTransfer>
          <feFuncR type="linear" {...transfer} />
          <feFuncG type="linear" {...transfer} />
          <feFuncB type="linear" {...transfer} />
        </feComponentTransfer>
      </filter>
    )
  }

  function mask(id: string, filterId: string) {
    return (
      <mask
        id={id}
        maskUnits="userSpaceOnUse"
        x={-HALF_VIEWBOX}
        y={-HALF_VIEWBOX}
        width={VIEWBOX_SIZE}
        height={VIEWBOX_SIZE}
      >
        <rect
          x={-HALF_VIEWBOX}
          y={-HALF_VIEWBOX}
          width={VIEWBOX_SIZE}
          height={VIEWBOX_SIZE}
          filter={`url(#${filterId})`}
        />
      </mask>
    )
  }

  return (
    <>
      <defs>
        {filter(`${uid}-fa`, true)}
        {filter(`${uid}-fb`, false)}
        {mask(`${uid}-ma`, `${uid}-fa`)}
        {mask(`${uid}-mb`, `${uid}-fb`)}
      </defs>
      {image(props.change.before, `${uid}-ma`)}
      {image(props.change.after, `${uid}-mb`)}
    </>
  )
}

export { PlushBody }
export type { PlushBodyView, BodyChange, PlushBodyProps }
