import { expect, test } from 'claude-code/testing'
import { call, HOME, world } from './world'

for (const tool of ['Bash', 'PowerShell', 'Monitor']) {
  test(`${tool}: a commit on main is refused and never runs`, async ($, on) => {
    const seen = world(on)
    const r = await call($, 'git commit -m x', tool)
    expect(r.deny).toMatch(/guarded branch main/)
    expect(seen.ran).toEqual([])
  })

  test(`${tool}: rm -rf on the home folder is refused and never runs`, async ($, on) => {
    const seen = world(on)
    const r = await call($, 'rm -rf ~', tool)
    expect(r.deny).toMatch(/home folder/)
    expect(seen.ran).toEqual([])
  })

  test(`${tool}: an ordinary command runs`, async ($, on) => {
    const seen = world(on)
    await call($, 'git status', tool)
    expect(seen.ran).toEqual(['git status'])
  })
}

test('a commit on a feature branch runs', async ($, on) => {
  const seen = world(on, { branch: 'feat/x' })
  await call($, 'git commit -m x')
  expect(seen.ran).toEqual(['git commit -m x'])
})

test('the first commit of a new repo runs', async ($, on) => {
  const seen = world(on, { isNewRepo: true })
  await call($, 'git commit -m x')
  expect(seen.ran).toEqual(['git commit -m x'])
})

test('cd and git -C choose the folder whose branch is read', async ($, on) => {
  const seen = world(on)
  await call($, 'cd ../other && git commit -m x')
  await call($, 'git -C /srv/repo commit -m x')
  expect(seen.dirs[0]).toBe('/work/app/../other')
  expect(seen.dirs.includes('/srv/repo')).toBe(true)
})

for (const command of ['rm -rf $HOME', 'rm -rf "${HOME}"/', `rm -fr ${HOME}`, 'sudo rm -r -f ~/*', 'echo hi; rm -rf ~/']) {
  test(`refused: ${command}`, async ($, on) => {
    world(on)
    expect((await call($, command)).deny).toMatch(/home folder/)
  })
}

for (const command of [
  'Remove-Item -Recurse -Force $HOME',
  'ri -r -fo $env:USERPROFILE',
  'rm -Recurse C:\\Users\\pat\\',
]) {
  test(`PowerShell, refused: ${command}`, async ($, on) => {
    world(on)
    expect((await call($, command, 'PowerShell')).deny).toMatch(/home folder/)
  })
}

test('rm -rf on a project folder runs', async ($, on) => {
  const seen = world(on)
  await call($, 'rm -rf ~/code/app/build')
  expect(seen.ran.length).toBe(1)
})

// Question 1 of issue #33: does it fail closed?
test('git cannot start: refused', async ($, on) => {
  const seen = world(on, { git: 'missing' })
  const r = await call($, 'git commit -m x')
  expect(r.deny).toMatch(/refusing to fail open/)
  expect(seen.ran).toEqual([])
})

test('git stops with an unexpected code: refused', async ($, on) => {
  const seen = world(on, { git: 'broken' })
  const r = await call($, 'git commit -m x')
  expect(r.deny).toMatch(/refusing to fail open/)
  expect(seen.ran).toEqual([])
})

test('a command that cannot be read: refused', async ($, on) => {
  const seen = world(on)
  const r = await call($, undefined as any)
  expect(r.deny).toMatch(/refusing to fail open/)
  expect(seen.ran).toEqual([])
})

test('a Monitor socket has no command and runs', async ($, on) => {
  const seen = world(on)
  await ($ as any).tool.call({ tool: 'Monitor', description: 'x', timeout_ms: 1000, ws: { url: 'wss://example.com' } })
  expect(seen.ran.length).toBe(1)
})

test('git -C with ${HOME} in the path is read whole', async ($, on) => {
  const seen = world(on)
  await call($, 'git -C ${HOME}/repo commit -m x')
  expect(seen.dirs[0]).toBe('/srv/pat/repo')
})

test('crash with .catch: refused', { options: { fault: 'throw' } }, async ($, on) => {
  const seen = world(on)
  const r = await call($, 'echo hello')
  expect(r.deny).toMatch(/failed \(throw\), refusing to fail open/)
  expect(seen.ran).toEqual([])
})

test('crash without .catch: the command runs', { options: { fault: 'throw', fail_closed: false } }, async ($, on) => {
  const seen = world(on)
  await call($, 'git commit -m x')
  expect(seen.ran).toEqual(['git commit -m x'])
})
