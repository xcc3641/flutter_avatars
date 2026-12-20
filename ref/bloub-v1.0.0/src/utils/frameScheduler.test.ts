import { expect, it, vi } from 'vitest'
import { subscribeFrames } from './frameScheduler'

it('shares request ID zero and starts a fresh cadence after the last subscriber leaves', () => {
  const request = vi.fn<(cb: FrameRequestCallback) => number>().mockReturnValue(0)
  const cancel = vi.fn()
  vi.stubGlobal('requestAnimationFrame', request)
  vi.stubGlobal('cancelAnimationFrame', cancel)

  try {
    const tick = vi.fn()
    const stop = subscribeFrames(undefined, tick)
    const stopOther = subscribeFrames(0, vi.fn())
    expect(request).toHaveBeenCalledTimes(1)
    stopOther()
    expect(cancel).not.toHaveBeenCalled()
    request.mock.calls[0]![0](100)
    expect(tick).toHaveBeenCalledExactlyOnceWith(100)
    stop()
    expect(cancel).toHaveBeenCalledExactlyOnceWith(0)

    const unsubscribe = subscribeFrames(0, tick)
    stop()
    request.mock.calls.at(-1)![0](101)
    expect(tick).toHaveBeenCalledTimes(2)
    unsubscribe()
  } finally {
    vi.unstubAllGlobals()
  }
})
