import { expect, test } from 'claude-code/testing'
import { SYSTEM, isEmpty, parseSteps } from '../hooks/steps'

test('bad model output means nothing to show', () => {
  expect(isEmpty(parseSteps('Sorry, I cannot help.'))).toBe(true)
  expect(isEmpty(parseSteps('{"options": [oops'))).toBe(true)
  expect(isEmpty(parseSteps('{"summary": "", "options": []}'))).toBe(true)
})

test('reads JSON wrapped in prose', () => {
  const text = 'Here: {"summary": "fix is committed, not pushed.", "options": ["push the branch", "run `npm test` first"]}'
  expect(parseSteps(text)).toEqual({ summary: 'Fix is committed, not pushed.', options: ['Push the branch', 'Run npm test first'] })
})

test('caps options at three and drops blanks', () => {
  const steps = parseSteps('{"summary": "x", "options": ["a", " ", "b", "c", "d", 1]}')
  expect(steps).toEqual({ summary: 'X', options: ['A', 'B', 'C'] })
})

test('cleans labels and markdown, keeps names', () => {
  const steps = parseSteps('{"summary": "summary: **Edited** `wp_options`", "options": ["option: edit wp-config.php"]}')
  expect(steps).toEqual({ summary: 'Edited wp_options', options: ['Edit wp-config.php'] })
})

test('work in flight keeps the summary with no options', () => {
  const steps = parseSteps('{"summary": "the deploy is still building on Vercel.", "options": []}')
  expect(steps).toEqual({ summary: 'The deploy is still building on Vercel.', options: [] })
  expect(isEmpty(steps)).toBe(false)
})

test('prompt drops options for work in flight but keeps them for questions', () => {
  expect(SYSTEM).toContain('Work in flight')
  expect(SYSTEM).toContain('asked the person a question')
})

test('the prompt names every gate and carries the gate rule', () => {
  expect(SYSTEM).toContain('Approval gates')
  for (const gate of ['triage', 'spec', 'plan', 'backlog', 'diff', 'story start', 'action', 'close-out']) expect(SYSTEM).toContain(gate)
  expect(SYSTEM).toContain('unless it is an approval gate')
  expect(SYSTEM).toContain('is not an approval gate')
})

test('drops options that approve a gate', () => {
  const approvals = ['Approve the plan', 'approved, start building', '**Approve** the diff', 'Option: approve triage', 'Accept the spec as written', 'Confirm the triage', 'Confirm close-out',
    'Yes, approve the plan', '1. Approve the plan', '"Approve the plan"', 'Accept this plan', 'Confirm the updated plan', 'Keep the diff', 'Sign off on the spec', 'Go with the plan', 'Give approval to start']
  for (const o of approvals) expect(parseSteps(JSON.stringify({ summary: 'x', options: [o] })).options).toEqual([])
})

test('keeps ordinary options that only look like approvals', () => {
  const options = ['Confirm the server is running', 'Accept cookies in the test browser', 'Update the plan with the new file']
  expect(parseSteps(JSON.stringify({ summary: 'x', options })).options).toEqual(options)
})

test('a dropped approval does not use up one of the three places', () => {
  const options = ['Approve the plan', 'Run the tests', 'Push the branch', 'Open the PR']
  expect(parseSteps(JSON.stringify({ summary: 'x', options })).options).toEqual(options.slice(1))
})
