import { expect, test } from 'claude-code/testing'
import { call, world } from './world'

// Takes 40 seconds, the real limit on a hook. In a file of its own so it can run beside the others.
test('timeout with .catch: refused', { options: { fault: 'hang' }, timeoutMs: 60000 } as any, async ($, on) => {
  const seen = world(on)
  const r = await call($, 'echo hello')
  expect(r.deny).toMatch(/failed \(timeout\), refusing to fail open/)
  expect(seen.ran).toEqual([])
})
