// The original's half of the comparison grid. Copy into an upstream v1.0.0
// checkout as playground/compare.tsx with compare.html, run `vite playground`
// and open /compare.html (optionally ?t=0.3). Mirrors example/lib/compare.dart.
import { createRoot } from 'react-dom/client'
import { BloubBot, POSES } from '../src'
import type { StateId } from '../src'
import { PlushBot } from '../src/plush'

const states: StateId[] = ['idle', 'thinking', 'wink', 'wide', 'notify']
const flatBg = '#f1f3fe'
const plushBg = '#f6effb'
const t = new URLSearchParams(location.search).get('t')
const at = (fallback: number) => (t === null ? fallback : Number(t))

function Cell({ bg, children }: { bg: string; children: React.ReactNode }) {
  return (
    <div style={{ width: 180, height: 180, background: bg, display: 'grid', placeItems: 'center' }}>{children}</div>
  )
}

function Grid() {
  return (
    <div>
      {states.map((s) => (
        <div key={s} style={{ display: 'flex' }}>
          <Cell bg={flatBg}>
            <BloubBot size={160} shape="ghost" color="#8b5cf6" expression="curious" paper={flatBg} state={s} frozenAt={at(POSES[s])} />
          </Cell>
          <Cell bg={flatBg}>
            <BloubBot size={160} paper={flatBg} state={s} frozenAt={at(POSES[s])} />
          </Cell>
          <Cell bg={plushBg}>
            <PlushBot size={160} shape="ghost" color="#8b5cf6" expression="curious" state={s as never} frozenAt={at(1)} />
          </Cell>
          <Cell bg={plushBg}>
            <PlushBot size={160} character="nexo" state={s as never} frozenAt={at(1)} />
          </Cell>
          <Cell bg={plushBg}>
            <PlushBot size={160} character="fred" state={s as never} frozenAt={at(1)} />
          </Cell>
        </div>
      ))}
    </div>
  )
}

createRoot(document.getElementById('root')!).render(<Grid />)
