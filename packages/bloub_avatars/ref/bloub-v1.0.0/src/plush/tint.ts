import { loadImage } from './image.js'

// Median brightness of the neutral body assets.
const GRAY_MIDPOINT = 0.55

const TINT = {
  gamma: 0.6,
  sheen: 0.08,
}

function lin(c: number) {
  return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4
}

function srgb(c: number) {
  return c <= 0.0031308 ? c * 12.92 : 1.055 * c ** (1 / 2.4) - 0.055
}

function parseHex(hex: string): [number, number, number] {
  const n = Number.parseInt(hex.slice(1), 16)

  return [(n >> 16) & 255, (n >> 8) & 255, n & 255]
}

/**
 * Build a color lookup table for a grayscale plush texture.
 * Midtones approximate the requested color. The optional second argument sets both
 * `gamma` (shading, default 0.6) and `sheen` (white highlights, default 0.08).
 *
 * @param hex - Target color in `#RRGGBB` format.
 * @returns 256 sRGB colors stored as consecutive red, green and blue bytes.
 * Gray level `g` starts at byte `g * 3`.
 */
function tintRamp(hex: string, { gamma, sheen } = TINT): Uint8ClampedArray {
  const ink = parseHex(hex).map((c) => lin(c / 255))
  const mid = lin(GRAY_MIDPOINT)
  const out = new Uint8ClampedArray(256 * 3)

  for (let g = 0; g < 256; g++) {
    const l = lin(g / 255)
    const k = (l / mid) ** gamma
    const highlight = sheen * Math.max(0, (g / 255 - GRAY_MIDPOINT) / (1 - GRAY_MIDPOINT)) ** 2

    for (let c = 0; c < 3; c++) {
      const v = Math.min(1, ink[c]! * k)
      out[g * 3 + c] = Math.round(srgb(v + (1 - v) * highlight) * 255)
    }
  }

  return out
}

// Color pickers can generate many unique data URLs during a single drag.
const MAX_TINTS = 32
const cache = new Map<string, Promise<string>>()

function toDataUrl(blob: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader()

    reader.onload = () =>
      typeof reader.result === 'string'
        ? resolve(reader.result)
        : reject(new Error('plush: unable to read tinted image'))

    reader.onerror = () => reject(reader.error ?? new Error('plush: unable to read tinted image'))
    reader.readAsDataURL(blob)
  })
}

// Cache the async tint once per asset and color. Failed requests can retry.
function tinted(url: string, hex: string): Promise<string> {
  const cacheKey = `${hex.toLowerCase()} ${url}`
  let pending = cache.get(cacheKey)

  if (!pending) {
    pending = loadImage(url).then((img) => {
      const canvas = document.createElement('canvas')
      canvas.width = img.naturalWidth
      canvas.height = img.naturalHeight

      const ctx = canvas.getContext('2d', {
        willReadFrequently: true,
      })!

      ctx.drawImage(img, 0, 0)

      const data = ctx.getImageData(0, 0, canvas.width, canvas.height)
      const ramp = tintRamp(hex)
      const px = data.data

      for (let i = 0; i < px.length; i += 4) {
        const g = px[i]! * 3
        px[i] = ramp[g]!
        px[i + 1] = ramp[g + 1]!
        px[i + 2] = ramp[g + 2]!
      }

      ctx.putImageData(data, 0, 0)

      return new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/webp', 0.92)).then(
        (blob) => (blob ? toDataUrl(blob) : canvas.toDataURL()),
      )
    })

    pending.catch(() => {
      if (cache.get(cacheKey) === pending) {
        cache.delete(cacheKey)
      }
    })

    if (cache.size >= MAX_TINTS) {
      cache.delete(cache.keys().next().value!)
    }

    cache.set(cacheKey, pending)
  }

  return pending
}

export { GRAY_MIDPOINT, TINT, parseHex, tintRamp, tinted }
