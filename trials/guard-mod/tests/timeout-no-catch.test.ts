import { expect, test } from 'claude-code/testing'
import { call, world } from './world'

// Takes 40 seconds, the real limit on a hook. In a file of its own so it can run beside the others.
test(
  'timeout without .catch: the command runs',
  { options: { fault: 'hang', fail_closed: false }, timeoutMs: 60000 } as any,
  async ($, on) => {
    const seen = world(on)
    await call($, 'git commit -m x')
    expect(seen.ran).toEqual(['git commit -m x'])
  },
)
