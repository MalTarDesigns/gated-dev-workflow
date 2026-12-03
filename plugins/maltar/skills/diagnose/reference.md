# diagnose reference

Contents: [Building a rerunnable check](#building-a-rerunnable-check) · [Read-only production query](#read-only-production-query-mongodb-via-the-apps-own-driver) · [What production is running](#what-production-is-running) · [Discriminating harness](#discriminating-harness-compiled-code-against-an-in-memory-mongodb) · [Device reproduction](#device-reproduction) · [Mechanism patterns seen before](#mechanism-patterns-seen-before)

Recipes that worked. Paths assume disposable output goes in `<repo>/tmp/`. The examples use Node and MongoDB; the shape carries to any stack.

## Building a rerunnable check

Pick the cheapest option that reaches the failing path. Roughly in order:

| Option | Fits when |
|---|---|
| A test in the project's own runner, at the nearest public entry | The code path can be reached from a test |
| An HTTP call against a local server, asserting on status and body | The bug shows in an API response |
| A CLI run on a saved input, diffed against known-good output | The tool reads files or stdin |
| A Playwright script asserting on the DOM, console or network | The bug only shows in the browser |
| A saved real request, payload or event log, replayed through the handler | Production data triggers it and test data does not |
| A small harness: one service, the real code, fakes only at the edges | The full system is too slow or too hard to start (see the in-memory database harness below) |
| Many generated inputs (property or fuzz testing) | The output is wrong only for some inputs |
| `git bisect run <script>` | A known-good commit or version exists |
| The same input through the old and the new version, outputs diffed | A deploy or upgrade is suspected |
| A bash script that tells a person each step and reads back what they saw | Only a person can trigger it, such as a device gesture or a third-party dashboard. Last resort |

A check is ready when it is:

- **Specific.** It fails on this bug's symptom, so it will pass once this bug is fixed, and not just when some other change happens.
- **Fast.** Seconds, not minutes. Cut setup, scope it to one file or route, and reuse a running server.
- **Stable.** Same answer every run. Pin the clock, seed random numbers, use a temp folder, and replace the network at the edge.

**A bug that fails only sometimes.** Aim for a higher failure rate, not a perfect reproduction. Loop the trigger 100 times, run copies in parallel, add load, or widen a suspected race with a sleep. A check that fails half the time can be bisected and can test a theory. One that fails 1% of the time can't yet, so keep raising the rate.

**Secrets.** Read credentials from environment variables in the check, never inline. When showing output or a captured artifact, replace any token, cookie or connection string with `<REDACTED>`, and quote only the lines that matter.

## Read-only production query (MongoDB via the app's own driver)

Runs on the server with the app's `.env`, so no credential leaves the machine. Why: a runtime warning can print the
connection string into the transcript. The two filters stop that.

```bash
ssh <prod-alias> 'cd <app-dir> && NODE_NO_WARNINGS=1 node -e "
require(\"dotenv\").config(); const m=require(\"mongoose\");
(async()=>{ await m.connect(process.env.MONGODB_URL,{useNewUrlParser:true,useUnifiedTopology:true});
  const db=m.connection.db;
  console.log(await db.collection(\"users\").countDocuments({weight:{\$type:\"null\"}}));
  await m.disconnect(); })();
"" 2>&1 | grep -v "://"'
```

Useful shapes: records touched in the last N hours sorted by time, and duplicate groups
(`$group` on the identifying fields, `$match: {n: {$gt: 1}}`). Print `String(_id).slice(-6)`, not
emails or names.

## What production is running

```bash
ssh <prod-alias> 'cd <app-dir> && git log --oneline -1 && ls -l --time-style=+%F\ %T dist/index.js'
```

A source tree newer than `dist/` means the deploy skipped the build.

## Discriminating harness: compiled code against an in-memory MongoDB

Proves a server-side cause without touching production. Install once in the session scratchpad,
never in the repo:

```bash
cd <scratchpad>/mms && npm init -y && npm i mongodb-memory-server@9
```

Then a script in `<repo>/tmp/` that loads `../dist/...`, starts
`MongoMemoryServer.create({binary:{version:'6.0.14'}})`, seeds the minimum records, calls the real
controller method with a stubbed `req`/`res` (stub only side effects such as notifications, and count
them), and prints one line per case. Run it on the fix branch and on `main` into one file, so the
before and after sit side by side:

```bash
( echo "=== after"; node tmp/x-proof.js; git stash -q; git checkout -q main; npm run build >/dev/null
  echo "=== before"; node tmp/x-proof.js; git checkout -q -; git stash pop -q; npm run build >/dev/null ) > tmp/x-proof.txt
```

Relative `require` paths resolve from the script's folder, so use `../dist/...` from `tmp/`.

To see what an update would actually write without a database, cast it:
`const q = Model.updateOne({}, update); q._castUpdate(q._update, false)`. Inspect with
`util.inspect`, because `JSON.stringify` hides `undefined` keys, and those are exactly the bug when
the driver stores them as null.

## Device reproduction

Use an emulator or a physical device. Build a release APK of the branch under test and log in with a
test account the project documents. `adb shell input text` can drop characters from long strings, so
type emails in two chunks and read the field back. A physical phone plus the emulator gives two devices for
two-sided flows (calls, blocking, notifications). A flow that sends, notifies, charges or writes through a live
backend is a side effect even on test accounts, so it needs approval first, per the safety rules in SKILL.md.

## Mechanism patterns seen before

| Symptom | Mechanism |
|---|---|
| Crash reading a field after an unrelated change | A writer now sends fewer fields and the data layer stores the absent ones as null |
| Duplicate notification or action within a second | A button dispatches, then its animation callback dispatches again |
| Item missing from a list after being added | A later action on the same record cleared the flag |
| Works on one platform, fails cross-platform | One side on an old store build |
| Fix merged, bug persists | Merged, not deployed, or deployed without rebuilding |
