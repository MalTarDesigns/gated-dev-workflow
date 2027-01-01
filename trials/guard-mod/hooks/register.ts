import type { EngineInterface, PluginOptions, Register, ToolCallResult } from 'claude-code'
import { findRisks, isGuarded } from './guard'

const SHELLS = ['Bash', 'PowerShell', 'Monitor'] as const

let settings: PluginOptions = {}

// Monitor can watch a socket instead of a command, so command is optional
type ShellCall = { readonly command?: string; readonly ws?: unknown }

const guard = async ($: EngineInterface, e: ShellCall, next: (e: any) => Promise<ToolCallResult>): Promise<ToolCallResult> => {
  // Faults forced on purpose, for question 1 of issue #33
  if (settings.fault === 'throw') throw new Error('forced crash')
  if (settings.fault === 'hang') await new Promise(() => {})

  if (typeof e.command !== 'string' && !e.ws) throw new Error('no command to read')
  const command = e.command ?? ''
  const homes = [await $.env.get('HOME'), await $.env.get('USERPROFILE')].filter((h): h is string => !!h)

  for (const risk of findRisks(command, await $.session.cwd(), homes)) {
    if ('deny' in risk) return { deny: `BLOCKED by guard-mod: ${risk.deny}` }

    const init = { cwd: risk.commitIn, timeoutMs: 10_000 }
    const read = await $.process.run(['git', 'symbolic-ref', '--short', '-q', 'HEAD'], init)
    // 1 is a detached HEAD and 128 is not a repository. Any other means git did not run
    if (![0, 1, 128].includes(read.exitCode)) throw new Error(`git stopped with code ${read.exitCode}`)
    const branch = read.stdout.trim()
    if (!isGuarded(branch)) continue
    // A new repo's first commit has to land on its first branch
    const head = await $.process.run(['git', 'rev-parse', '--verify', '-q', 'HEAD'], init)
    if (head.exitCode === 1) continue
    if (head.exitCode !== 0) throw new Error(`git stopped with code ${head.exitCode}`)
    return { deny: `BLOCKED by guard-mod: git commit on guarded branch ${branch}` }
  }

  if (settings.ask === 'dialog' && command.includes('git commit')) {
    let answer: string
    try {
      answer = await $.ui.ask('Run this commit?', ['Run it', 'Refuse'])
    } catch (err) {
      answer = `nobody answered: ${err instanceof Error ? err.message : err}`
    }
    if (answer !== 'Run it') return { deny: `BLOCKED by guard-mod: ${answer}` }
  }
  return next(e)
}

export const register: Register = (on, options) => {
  settings = options

  // Claude Code only accepts .catch chained straight onto on(...), hence the two calls
  if (options.fail_closed === false) {
    on('tool.call', { tool: SHELLS }, guard)
  } else {
    on('tool.call', { tool: SHELLS }, guard).catch(($, e, next) =>
      next.called
        ? next(e)
        : { deny: `BLOCKED by guard-mod: it failed (${next.error?.kind}), refusing to fail open` },
    )
  }

  if (options.ask === 'check') {
    on('tool.check', { tool: SHELLS }, ($, e, next) =>
      JSON.stringify(e.input).includes('git commit')
        ? { decision: 'ask', reason: 'guard-mod wants a person to confirm this commit' }
        : next(e),
    ).catch(() => ({ decision: 'deny' }))
  }
}
