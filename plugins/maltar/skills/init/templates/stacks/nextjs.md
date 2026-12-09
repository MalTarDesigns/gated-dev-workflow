---
stack: Next.js
package: next
files: ts,tsx,js,jsx,mjs
marker: next.config.*
source: app,pages,src/app,src/pages
---

# Next.js

These rules are for the App Router (`app/`).

- **Find the app's Next.js version before using these rules.** Read `version` in `node_modules/next/package.json`, then the lockfile, then the range in the nearest `package.json`. Use the APIs and defaults of that version. Why: one repository can hold apps on different versions, and these changed:
  - 15: `fetch` and `GET` route handlers are no longer cached by default.
  - 16: `revalidateTag` takes a second argument, `middleware` is renamed `proxy` (keep `middleware` when it needs the edge runtime), and `'use cache'` works only with `cacheComponents: true` in `next.config`.
- **The project's existing patterns win.** Code under `pages/` stays on the Pages Router, and a bug fix never moves a route to `app/`. Why: a fix mixed with a migration is hard to review and hard to undo.
- **Every server action checks the user, checks their permission on that record, and validates its input**, inside the action. Why: an action is a public POST endpoint. A hidden button, a page check or `proxy.ts` does not protect it.
- **Give data routes `loading.tsx` (or `<Suspense>`), `error.tsx` and, for a missing record, `notFound()`.** `error.tsx` is a Client Component. Call `redirect()` and `notFound()` outside `try`. Why: both work by throwing, so a `catch` swallows them.
- **`params`, `searchParams`, `cookies()` and `headers()` are async from 15.** Await them. In 14 they are plain values. Why: 16 removed the sync form.
- **Export `metadata` or `generateMetadata` from every public page**, in a Server Component. Why: search results and shared links use it.
- **`next/image` with `width` and `height`, or `fill`, and `next/font` for fonts.** For the main image above the fold, use `preload` in 16 and `priority` before it. Why: images with no size make the page jump while it loads.
- **Test what the user sees, and cover async Server Components with end-to-end tests.** Why: the Next.js docs recommend end-to-end over unit tests for them.
