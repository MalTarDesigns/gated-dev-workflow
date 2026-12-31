import { expect, test } from 'claude-code/testing'

const ON = { options: { next_steps: true } }
const usage = { input_tokens: 1, output_tokens: 1, cache_read_input_tokens: 0, cache_creation_input_tokens: 0 }
const REPLY = '{"summary": "Edited, not pushed.", "options": ["push the branch", "open the PR"]}'
const finish = { turnId: 't1', answer: 'Edited. Push and PR on your go.', durationMs: 1000, isAborted: false, reason: 'answer', usage: null } as any

const band = (isWorking = false) =>
  ({
    plugin: 'maltar',
    component: 'AbovePrompt',
    viewport: { columns: 100, rows: 30 },
    props: { hasSurvey: false, isWorking, maxRows: 10, bodyColumns: 98, scroll: { offset: 0, bodyRows: 10 }, view: {} },
  }) as const

function stubs(on: any, reply: string, sent: string[], asked: unknown[] = []) {
  on('model.complete', ($: any, e: any) => {
    asked.push(e)
    return { value: { isAnswered: true, text: reply, usage } }
  })
  on('turn.complete', () => ({ text: '' }))
  on('prompt.submit', ($: any, e: any) => {
    sent.push(e.text)
    return { text: e.text }
  })
  on('ui.render', () => ({ type: 'Text', props: {}, children: ['drawn by Claude Code'] }))
}

test('1 sends the recommended option as a go-ahead, and the band clears', ON, async ($, on) => {
  const sent: string[] = []
  stubs(on, REPLY, sent)
  await $.turn.complete(finish)

  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...band(), surface } as any)
    expect(await ui.find({ key: 'go-1' })).toBeDefined()
    expect(await ui.find({ key: 'go-2' })).toBeDefined()
    expect(await ui.find({ key: 'go-3' })).toBeUndefined()
    await ui.unmount()
  }

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  await ui.press({ key: 'go-1' })
  expect(sent).toEqual(['Go ahead: Push the branch'])
  expect(await ui.find({ key: 'go-1' })).toBeUndefined()
})

test('2 sends the second option', ON, async ($, on) => {
  const sent: string[] = []
  stubs(on, REPLY, sent)
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  await ui.press({ key: 'go-2' })
  expect(sent).toEqual(['Go ahead: Open the PR'])
})

test('hidden while Claude is working', ON, async ($, on) => {
  stubs(on, REPLY, [])
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(true), surface: 'terminal' } as any)
  expect(await ui.find({ key: 'go-1' })).toBeUndefined()
})

test('shows the summary above the options, from one model call', ON, async ($, on) => {
  const asked: unknown[] = []
  stubs(on, REPLY, [], asked)
  await $.turn.complete(finish)
  expect(asked.length).toBe(1)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  expect(await ui.find({ key: 'summary' })).toBeDefined()
})

test('a summary with no options still shows, with no buttons', ON, async ($, on) => {
  stubs(on, '{"summary": "All done and pushed.", "options": []}', [])
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  expect(await ui.find({ key: 'summary' })).toBeDefined()
  expect(await ui.find({ key: 'go-1' })).toBeUndefined()
})

test('no band when there is nothing to say', ON, async ($, on) => {
  stubs(on, '{"summary": "", "options": []}', [])
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  expect(await ui.find({ key: 'summary' })).toBeUndefined()
})

test('labels each section and marks the recommended option', ON, async ($, on) => {
  stubs(on, REPLY, [])
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  expect(await ui.find({ type: 'Text', text: 'Status' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: 'Next' })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: '  recommended' })).toBeDefined()
})

for (const [name, options] of [
  ['by default', {}],
  ['when next_steps is false', { next_steps: false }],
] as const) {
  test(`no model call and no band ${name}`, { options }, async ($, on) => {
    const asked: unknown[] = []
    stubs(on, REPLY, [], asked)
    await $.turn.complete(finish)

    const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
    expect(asked).toEqual([])
    expect(await ui.find({ key: 'summary' })).toBeUndefined()
    expect(await ui.find({ key: 'go-1' })).toBeUndefined()
  })
}

test('no button approves a gate, even when the model offers one', ON, async ($, on) => {
  stubs(on, '{"summary": "The plan is waiting for your approval.", "options": ["Approve the plan and start building"]}', [])
  await $.turn.complete(finish)

  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  expect(await ui.find({ key: 'summary' })).toBeDefined()
  expect(await ui.find({ key: 'go-1' })).toBeUndefined()
})

const hasButton = async ($: any) => {
  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  const found = (await ui.find({ key: 'go-1' })) !== undefined
  await ui.unmount()
  return found
}
const typed = (text: string, more = {}) => ({ text, wait: false, origin: { kind: 'user' }, ...more }) as any

test('a slow reply that lands after the next prompt is ignored', ON, async ($, on) => {
  let release = (_: unknown) => {}
  on('model.complete', () => new Promise(r => (release = r)) as any)
  on('turn.complete', () => ({ text: '' }))
  on('prompt.submit', ($: any, e: any) => ({ text: e.text }))
  on('ui.render', () => ({ type: 'Text', props: {}, children: [''] }))

  const slow = $.turn.complete(finish)
  await new Promise(r => setTimeout(r, 50))
  await $.prompt.submit(typed('something else'))
  release({ value: { isAnswered: true, text: REPLY, usage } })
  await slow
  expect(await hasButton($)).toBe(false)
})

for (const [name, end, answered] of [
  ['a failed model call', {}, false],
  ['an interrupted turn', { isAborted: true, reason: 'aborted' }, true],
  ['a turn that ended in an error', { reason: 'error' }, true],
] as const) {
  test(`${name} clears the previous band`, ON, async ($, on) => {
    let calls = 0
    on('model.complete', () => ({ value: ++calls === 1 || answered ? { isAnswered: true, text: REPLY, usage } : { isAnswered: false, reason: 'aborted', usage } }) as any)
    on('turn.complete', () => ({ text: '' }))
    on('ui.render', () => ({ type: 'Text', props: {}, children: [''] }))
    await $.turn.complete(finish)
    expect(await hasButton($)).toBe(true)
    await $.turn.complete({ ...finish, turnId: 't2', ...end })
    expect(await hasButton($)).toBe(false)
    expect(calls).toBe(answered ? 1 : 2)
  })
}

test('a subagent finishing makes no call and leaves the band alone', ON, async ($, on) => {
  const asked: unknown[] = []
  stubs(on, REPLY, [], asked)
  await $.turn.complete(finish)
  await $.turn.complete({ ...finish, turnId: 't2', agentId: 'a1' })
  expect(asked.length).toBe(1)
  expect(await hasButton($)).toBe(true)
})

test('/clear removes the band', ON, async ($, on) => {
  stubs(on, REPLY, [])
  on('session.end', () => ({ sessionId: 's1' }))
  await $.turn.complete(finish)
  await $.session.end({ reason: 'clear', sessionId: 's1', resume: {} } as any)
  expect(await hasButton($)).toBe(false)
})

test('sends Haiku only the documented text: 2,000 characters of the request, 6,000 of the reply', ON, async ($, on) => {
  const asked: any[] = []
  stubs(on, REPLY, [], asked)
  await $.prompt.submit(typed('Q' + 'q'.repeat(2000)))
  await $.turn.complete({ ...finish, answer: 'A' + 'a'.repeat(6000) })
  expect(asked[0].model).toContain('haiku')
  expect(asked[0].prompt).toBe(`User's request:\n${'q'.repeat(2000)}\n\nAssistant's answer:\n${'a'.repeat(6000)}`)
})

test('a prompt typed mid-turn is paired with its own reply, not the running one', ON, async ($, on) => {
  const asked: any[] = []
  stubs(on, REPLY, [], asked)
  await $.prompt.submit(typed('first'))
  await $.prompt.submit(typed('second', { turnId: 't1' }))
  await $.turn.complete(finish)
  await $.turn.complete({ ...finish, turnId: 't2' })
  expect(asked[0].prompt).toContain("request:\nfirst\n")
  expect(asked[1].prompt).toContain("request:\nsecond\n")
})

test('after a button press, the next summary is about that action, not the older request', ON, async ($, on) => {
  const asked: any[] = []
  stubs(on, REPLY, [], asked)
  await $.prompt.submit(typed('look, do not edit'))
  await $.turn.complete(finish)
  const ui = await $.ui.mount({ ...band(), surface: 'terminal' } as any)
  await ui.press({ key: 'go-1' })
  await $.turn.complete({ ...finish, turnId: 't2' })
  expect(asked[1].prompt).toContain('request:\nGo ahead: Push the branch\n')
})

test('a prompt sent while another plugin holds the turn end does not take over the old reply', ON, async ($, on) => {
  const asked: any[] = []
  let release = () => {}
  on('model.complete', ($: any, e: any) => {
    asked.push(e)
    return { value: { isAnswered: true, text: REPLY, usage } } as any
  })
  on('turn.complete', () => new Promise(r => (release = () => r({ text: '' }))) as any)
  on('prompt.submit', ($: any, e: any) => ({ text: e.text }))
  on('ui.render', () => ({ type: 'Text', props: {}, children: [''] }))

  await $.prompt.submit(typed('first'))
  const held = $.turn.complete(finish)
  await new Promise(r => setTimeout(r, 50))
  await $.prompt.submit(typed('second'))
  release()
  await held
  expect(asked).toEqual([])
  expect(await hasButton($)).toBe(false)
})
