// A one-or-two line read on where things stand, then up to 3 next actions, the recommended one first
export type Steps = { summary: string; options: string[] }

export const SYSTEM = `You read the end of a coding-assistant turn and tell a busy person where things stand and what to do next.

Return JSON only: {"summary": "...", "options": ["...", "..."]}

"summary": one or two short sentences on the current state. What got done, what is still open, and anything blocking. Example: "The login fix is committed locally. It is not pushed yet, and one test still fails."
"options": up to 3 next actions the ASSISTANT can carry out if the person picks one, most recommended first. Each is a command to the assistant. Example: "Push the branch and open a PR".

Rules:
- Plain English a person reads at a glance. Each option is 4 to 12 words, starting with a capital letter.
- No labels or prefixes, no markdown, no backticks, no arrows, no dashes as separators.
- Keep exact commands, file paths and names as written.
- Options must follow from the answer: work it offered, the obvious next step, or the choices in a question it asked. Never invent unrelated work.
- If the assistant asked the person to choose, turn each choice into an option, unless it is an approval gate.
- Approval gates: if the answer waits for the person to approve, confirm or pick a triage, spec, plan, backlog, story start, diff, action or close-out, return the summary with "options": [], even when the answer lists numbered choices. The summary says what is waiting for approval. The person has to review it and answer in their own words, so never turn those choices into options, and never offer to approve it, start the work it covers, or skip it.
- An everyday question about what to do next, such as whether to push, open a PR or run more tests, is not an approval gate. Turn those choices into options.
- Never list "say go", "proceed" or "do nothing".
- Work in flight: if the turn ends waiting on something outside the person's control (a background agent or job, CI, a deploy, DNS or a cert, a reply from someone else), return the summary with "options": []. The summary says what it is waiting on.
- That does not apply when the assistant asked the person a question. Their answer is what is needed, so keep turning the choices into options, except at an approval gate.
- Nothing left to do, or waiting on work in flight: {"summary": "...", "options": []}. Nothing worth summarizing: {"summary": "", "options": []}.`

export function buildPrompt(request: string, answer: string): string {
  return `User's request:\n${request.slice(-2000)}\n\nAssistant's answer:\n${answer.slice(-6000)}`
}

// Backup for the gate rule in SYSTEM: one key press must never approve a gate
const APPROVAL =
  /\bapprov(e|ed|al|ing)\b|\b(accept|confirm|keep|okay|ok|sign off on|go with)\s+((the|this|that|your)\s+)?(\w+\s+)?(triage|spec|plan|backlog|diff|action|close-?out)\b/i

const NONE: Steps = { summary: '', options: [] }

export function parseSteps(text: string): Steps {
  const json = text.match(/\{[\s\S]*\}/)?.[0]
  if (!json) return NONE
  try {
    const raw = JSON.parse(json)
    const summary = typeof raw.summary === 'string' ? clean(raw.summary) : ''
    const options = Array.isArray(raw.options)
      ? raw.options.filter((s: unknown): s is string => typeof s === 'string').map(clean).filter((s: string) => s !== '' && !APPROVAL.test(s)).slice(0, 3)
      : []
    return { summary, options }
  } catch {
    return NONE
  }
}

// Plain text for the terminal: the Text element draws markdown marks literally
export function clean(step: string): string {
  const s = step
    .replace(/`|\*\*/g, '')
    .replace(/^\s*(answer|summary|option|go|step)\s*:\s*/i, '')
    .replace(/\s+/g, ' ')
    .trim()
  return s.charAt(0).toUpperCase() + s.slice(1)
}

export function isEmpty({ summary, options }: Steps): boolean {
  return summary === '' && options.length === 0
}

// The prompt a numbered button sends, so Claude reads it as the person's go-ahead
export function goPrompt(option: string): string {
  return `Go ahead: ${option}`
}
