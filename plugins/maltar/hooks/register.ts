import type { Register } from 'claude-code'
import { SYSTEM, buildPrompt, goPrompt, isEmpty, parseSteps, type Steps } from './steps'

export const register: Register = (on, options) => {
  // Off by default: no hooks, so no model call, no band, and no text is read
  if (options.next_steps !== true) return

  let request = ''
  // Typed while a turn was running, so it belongs to the turn after it
  let queued: string | undefined
  // The newest reply's steps: what the band above the prompt offers until the next prompt
  let latest: Steps | undefined
  // Goes up whenever the band is cleared, so a slow model reply for an older turn is ignored
  let generation = 0

  const clear = () => {
    generation++
    latest = undefined
  }

  on('prompt.submit', ($, e, next) => {
    // isMeta marks text the person never typed
    if (!e.isMeta) {
      if (e.turnId) queued = e.text
      else request = e.text
    }
    clear()
    $.ui.invalidate('ui.render')
    return next(e)
  }).catch(($, e, next) => next(e))

  // /clear and /resume keep this module loaded, so the old conversation's band has to go
  on('session.end', ($, e, next) => {
    request = ''
    queued = undefined
    clear()
    $.ui.invalidate('ui.render')
    return next(e)
  }).catch(($, e, next) => next(e))

  on('turn.complete', async ($, e, next) => {
    if (e.agentId) return next(e)

    // Taken before the wait below: another plugin can hold it while the person moves on
    clear()
    $.ui.invalidate('ui.render')
    const mine = generation
    const asked = request
    request = queued ?? request
    queued = undefined

    const done = await next(e)
    if (e.reason !== 'answer' || e.answer.trim() === '' || mine !== generation) return done

    const r = await $.model.complete({
      model: 'haiku',
      system: SYSTEM,
      prompt: buildPrompt(asked, e.answer),
      maxTokens: 500,
      effort: 'low',
      timeoutMs: 15000,
    })
    if (!r.isAnswered || mine !== generation) return done

    const steps = parseSteps(r.text)
    latest = isEmpty(steps) ? undefined : steps
    $.ui.invalidate('ui.render')
    return done
  })

  // The band above the prompt: what is going on, then press 1, 2 or 3 into an empty prompt to run an option
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (!latest || e.props.isWorking) return next(e)
    const { Box, Text, Button } = $.ui.resolve(e)
    const { summary, options } = latest
    const send = (text: string) => async () => {
      clear()
      $.ui.invalidate('ui.render')
      // This module's own prompt.submit hook does not hear this one
      request = goPrompt(text)
      await $.prompt.submit({ text: request, asUser: true })
    }
    // One labelled row: a coloured label column, then its content
    const row = (key: string, label: string, color: string, children: any[]) =>
      Box({
        key,
        flexDirection: 'row',
        children: [
          Box({ width: 9, flexShrink: 0, children: [Text({ bold: true, color, children: [label] })] }),
          Box({ flexDirection: 'column', flexShrink: 1, children }),
        ],
      })
    return Box({
      flexDirection: 'column',
      paddingX: 1,
      children: [
        ...(summary ? [row('summary', 'Status', 'claude', [Text({ children: [summary] })])] : []),
        ...(options.length
          ? [
              row(
                'options',
                'Next',
                'suggestion',
                options.map((o, i) =>
                  Button({
                    key: `go-${i + 1}`,
                    label: o,
                    hotkey: String(i + 1),
                    plain: true,
                    onPress: send(o),
                    children:
                      i === 0
                        ? [Text({ bold: true, color: 'success', children: [o] }), Text({ color: 'success', dimColor: true, children: ['  recommended'] })]
                        : [Text({ children: [o] })],
                  }),
                ),
              ),
            ]
          : []),
      ],
    })
  })
}
