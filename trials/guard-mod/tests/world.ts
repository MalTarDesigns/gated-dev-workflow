// Nothing here runs a command: the last tool.call hook stands in for the tool.
export const HOME = '/srv/pat'

type World = { branch?: string; isNewRepo?: boolean; git?: 'missing' | 'broken' }

export function world(on: any, { branch = 'main', isNewRepo = false, git }: World = {}) {
  const seen = { ran: [] as string[], dirs: [] as string[] }
  on('session.cwd', () => ({ value: '/work/app' }))
  on('env.get', (_: any, e: any) => ({
    value: e.name === 'HOME' ? HOME : e.name === 'USERPROFILE' ? 'C:\\Users\\pat' : undefined,
  }))
  on('process.run', (_: any, e: any) => {
    if (git === 'missing') throw new Error('git could not start')
    if (git === 'broken') return { value: { exitCode: 127, stdout: '', stderr: 'broken' } }
    seen.dirs.push(e.init?.cwd ?? e.cwd ?? '')
    const isHeadCheck = e.argv.includes('rev-parse')
    return {
      value: { exitCode: isHeadCheck && isNewRepo ? 1 : 0, stdout: isHeadCheck ? 'abc\n' : `${branch}\n`, stderr: '' },
    }
  })
  on('tool.call', (_: any, e: any) => {
    seen.ran.push(e.command)
    return { result: {} }
  })
  return seen
}

export const call = ($: any, command: string, tool = 'Bash') =>
  $.tool.call({
    tool,
    command,
    ...(tool === 'Monitor' ? { description: 'x', timeout_ms: 1000, persistent: false } : {}),
  })
