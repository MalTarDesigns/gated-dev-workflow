# Visual proof: before/after screenshots

The screenshot half of `maltar:pr-proof`, for a change a reviewer would otherwise have to build the branch to see. The measured values it produces go into the PR's `## Proof` section. The images themselves never go into git.

## Why images stay out of the repository

**Screenshots get committed into the repository.** That is the easy path, since GitHub renders them. But the repo then carries multi-megabyte PNGs forever, for a review that mattered for two days, and on a client repo every future clone pays that cost.

The pictures still reach the PR, uploaded rather than committed. `post-proof.sh` passes each image referenced in the Proof section to `gh pr edit --attach` (gh 2.99.0 or newer, and push access to the repo). gh uploads each image to GitHub's own hosting and rewrites the local path in the body to the uploaded URL. With an older gh, the script posts the text only and lists the image paths for the user to drag in by hand.

**`github.com/OWNER/REPO/blob/...?raw=1` URLs only work for committed files.** Nothing here is committed, so do not write one. There are two more traps if one is ever hand-written. A branch name with a slash breaks the URL form. And on a private repo the link 404s for anyone not signed in, so a `curl` check always looks broken.

**If a repo already contains committed screenshots from earlier work, leave them alone.** Do not add to the pile, and do not remove the existing ones as drive-by cleanup.

## 1. Capture "before" first

This is the step that cannot be recovered. Capture before you edit a single line. If the change is already applied, stash it, capture, then restore:

```bash
git stash push -m "pr-proof: capturing before state"
# capture
git stash pop
```

With no local runtime, render the base branch through the deployment target's own runtime, in a scratch copy that never touches the served path. Render the *before* from the base branch rather than describing it from memory.

## 2. Apply the change, then capture "after"

Use the same screen, the same scroll position, the same data and the same device, so the only difference is the thing you changed. The default viewports are 375, 768 and 1440, unless the surface says otherwise.

For anything web, capture with Playwright MCP or headless Chrome if available, or the built-in `run` skill. For a mobile app, capture from the emulator or device (`adb exec-out screencap -p > tmp/<name>.png` on Android). For React Native with Metro already running, a JS-only change needs no rebuild:

```bash
curl -s -m 3 http://localhost:8081/status     # "packager-status:running" means Metro is up
adb shell input keyevent 82                    # dev menu, then tap Reload
```

A reload usually drops the signed-in session, so budget for logging back in.

## 3. Crop to the region that changed

A full 1080x2400 phone screenshot scaled to 380px wide hides subtle differences. Crop both images to the **same** box:

```python
from PIL import Image
box = (0, 1280, 1080, 2400)   # left, top, right, bottom, identical for both
for src, out in [('before-raw.png', 'before-thing.png'), ('after-raw.png', 'after-thing.png')]:
    Image.open(src).convert('RGB').crop(box).save(out, 'PNG', optimize=True)
```

Do not bake "BEFORE"/"AFTER" labels into the pixels or composite the pair into one image. The Proof section labels them.

## 4. Confirm the files exist

**A capture tool reporting success is not the same as a file on disk.** Playwright MCP, among others, can resolve a relative path into its own storage and report success while nothing reaches the filesystem.

```bash
ls -la <project-root>/tmp/*.png
```

Each file must be present and non-trivial in size. If nothing is there:

1. Re-capture using an **absolute path**, then `ls` again.
2. `find / -name "<filename>" -newermt "-5 minutes" 2>/dev/null`, and move it into place.
3. If it still cannot write, **stop and say so**. Measure the property instead: `naturalWidth > 0` proves the browser decoded real pixels, and `scrollWidth` against `clientWidth` proves overflow. Put those measurements in the Proof section, and say plainly that they are measurements rather than a screenshot.

## 5. Where the files go

Write them to `<project-root>/tmp/` as `<surface>-before-<width>.png` and `<surface>-after-<width>.png`. Check that `tmp/` is in the project's `.gitignore` (add it if not), so the images cannot be committed by accident. A project whose `CLAUDE.md` names a different screenshot folder wins.

## 6. The visual block inside `## Proof`

```markdown
### <What the reviewer is looking at>

Screenshots: `tmp/<surface>-before-<width>.png` and `-after-<width>.png`, captured on <where> at <sha>.

What they show: <one sentence naming the difference>. <One sentence naming what deliberately did not change.>

| Check | Before | After |
|---|---|---|
| <the thing that was wrong> | <old value> | <new value> |
| <what had to stay the same> | <value> | Unchanged |

| Before | After |
|---|---|
| ![before <width>](tmp/<surface>-before-<width>.png) | ![after <width>](tmp/<surface>-after-<width>.png) |
```

**Give measured values, not adjectives.** "The image is smaller" cannot be checked. "760x507 to 630x420, page height 7054px to 6940px" can be re-run by anyone. Never let an image stand alone, even when one is attached: the sentence is what a future reader finds in the history.

Reference each image in the Proof section by its path from the project root, for example `![before 375](tmp/checkout-before-375.png)`. The script uploads them. Put a before/after pair side by side in a two-column table so the reviewer compares them at a glance.
