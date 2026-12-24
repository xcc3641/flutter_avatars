// @vitest-environment happy-dom
import { expect, it, vi } from 'vitest'
import { tinted } from './tint'

it('bounds the tint cache while sharing requests and allowing retries', async () => {
  const requests: { onerror(): void }[] = []
  vi.stubGlobal(
    'Image',
    class {
      onerror!: () => void

      set src(_url: string) {
        requests.push(this)
      }
    },
  )

  try {
    const url = 'body.webp'
    const first = tinted(url, '#ABCDEF')
    expect(tinted(url, '#abcdef')).toBe(first)
    expect(requests).toHaveLength(1)

    for (let i = 0; i < 64; i++) {
      tinted(url, '#' + i.toString(16).padStart(6, '0'))
    }

    const second = tinted(url, '#abcdef')
    expect(second).not.toBe(first)

    // An evicted promise can fail after a new request has started for the same tint.
    requests[0]!.onerror()
    await expect(first).rejects.toThrow('body.webp')
    expect(tinted(url, '#abcdef')).toBe(second)
    requests.at(-1)!.onerror()
    await expect(second).rejects.toThrow('body.webp')
    expect(tinted(url, '#abcdef')).not.toBe(second)
  } finally {
    vi.unstubAllGlobals()
  }
})
