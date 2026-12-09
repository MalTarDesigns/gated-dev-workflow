---
stack: Angular
package: "@angular/core"
files: ts,html
marker: project.json
contains: '@angular[-/]|@(nx|nrwl)/angular|"prefix"'
workspace: angular.json
---

# Angular

- **Find the app's Angular version before using these rules.** Read `version` in `node_modules/@angular/core/package.json`, then the lockfile, then the range in the nearest `package.json`. Skip any rule marked with a newer version, and don't use an API before the version that made it stable. Why: the defaults and the recommended APIs change between versions, and one repository can hold apps on different ones.
- **The project's existing patterns win.** Match the file you are editing. A bug fix in an app that uses `@Input`, NgModules or `*ngIf` stays a bug fix, and moving to newer APIs is its own task. Why: a fix mixed with a migration is hard to review and hard to undo.
- **Signals for state, observables for async work (17+).** Keep component state in `signal()`. Use RxJS for HTTP, events, debounce and cancelling, and bring the result into the template with `toSignal()` from 20, or the `async` pipe below 20, where `toSignal()` and `toObservable()` are still in preview. Why: a signal holds a current value, and an observable is a stream over time.
- **OnPush, with immutable updates.** Below 22, set `changeDetection: ChangeDetectionStrategy.OnPush` on new components. From 22 it is the default, so leave it out. Replace objects and arrays instead of changing them in place. Why: OnPush compares references, so a changed object with the same reference never reaches the screen.
- **Search as the user types: `debounceTime`, `distinctUntilChanged`, then `switchMap`, with `catchError` inside the inner stream.** Why: `switchMap` drops the old request, so a slow response can't replace a newer one. A `catchError` on the outer stream ends the search after one failed call.
- **Choose the flattening operator on purpose.** `switchMap` when only the latest matters, `concatMap` for saves that must stay in order, `mergeMap` for independent work, and for submit buttons `exhaustMap`, or a guard that ignores clicks while one is running. Why: the wrong one loses a save or charges a card twice.
- **Show loading, error and empty states, held as one status value** rather than separate flags. Why: separate flags can say "loading" and "error" at once.
- **Start with a service that holds signals. Add a store such as NgRx when many screens share state** that also has to be reloaded or changed from several places. Why: a store adds files and steps to every change.
