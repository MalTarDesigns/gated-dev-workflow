// Two rules of plugins/maltar/hooks/pretool-guard.sh in their plain forms. It does not
// follow variables, nested shells, line continuations or an earlier git switch, which
// the Bash guard does. The trial is about how a mod behaves, not about the parser.

export type Finding = { deny: string } | { commitIn: string }

const GUARDED = ['main', 'master']
export const isGuarded = (branch: string) => GUARDED.includes(branch)

const RM = ['rm', 'remove-item', 'ri', 'del', 'erase', 'rd', 'rmdir']
const CD = ['cd', 'pushd', 'set-location', 'push-location', 'sl', 'chdir']

const isAbsolute = (path: string) => /^(\/|[A-Za-z]:|~)/.test(path)

// One spelling per folder: C:\work\App, C:/work/App and /c/work/App all become /c/work/app
const normal = (path: string) =>
  path
    .replace(/\\/g, '/')
    .replace(/^([A-Za-z]):/, '/$1')
    .replace(/\/+/g, '/')
    .replace(/\/(\*|\.\*|\.)?$/, '')
    .toLowerCase()

export function findRisks(command: string, cwd: string, homes: string[]): Finding[] {
  const found: Finding[] = []
  const home = homes[0] ?? ''
  const expand = (word: string) =>
    word
      .replace(/^~(?=$|[\\/])/, () => home)
      .replace(/^(\$HOME|\$env:USERPROFILE|\$env:HOME)(?=$|[\\/])/i, () => home)
  let dir = cwd

  for (const segment of command.replace(/["']/g, '').replace(/\$\{HOME\}/g, () => '$HOME').split(/[;&|()`\n{}]/)) {
    const words = segment.trim().split(/\s+/)
    const names = words.map(w => w.replace(/\\/g, '/').replace(/^.*\//, '').replace(/\.exe$/i, '').toLowerCase())

    if (CD.includes(names[0]!) && words[1]) {
      const to = expand(words[words.length - 1]!)
      dir = isAbsolute(to) ? to : `${dir}/${to}`
    }

    const rm = names.findIndex(n => RM.includes(n))
    if (rm >= 0) {
      const rest = words.slice(rm + 1)
      const isForced = rest.some(w => /^--(recursive|force)$|^-[A-Za-z]*[rRf]/.test(w))
      const targets = rest.filter(w => !w.startsWith('-')).map(w => normal(expand(w)))
      if (isForced && targets.some(t => t === '' || homes.some(h => t === normal(h)))) {
        found.push({ deny: 'rm -rf targeting / or the home folder' })
      }
    }

    const git = names.indexOf('git')
    if (git >= 0) {
      let at = dir
      let i = git + 1
      while (words[i]?.startsWith('-')) {
        if (words[i] === '-C') {
          const to = expand(words[i + 1] ?? '')
          at = isAbsolute(to) ? to : `${at}/${to}`
        }
        i += words[i] === '-C' || words[i] === '-c' ? 2 : 1
      }
      if (words[i] === 'commit') found.push({ commitIn: at })
    }
  }
  return found
}
