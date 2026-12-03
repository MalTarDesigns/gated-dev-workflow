---
name: report
description: Summarise maltar's own run records, how many /maltar:work runs there were by track and tier, their outcomes, how often a gate re-opened, and which runs missed a fixed stop. Use when the user runs "/maltar:report", asks "how has maltar been doing", "show the run records", "did any runs skip a gate", or wants numbers on the workflow for a team or a write-up.
allowed-tools: Bash(python3 ${CLAUDE_PLUGIN_ROOT}/skills/report/scripts/report.py *)
---

# maltar report

The run records are the one line close-out appends to `runs.log` after every `/maltar:work` run. This skill turns them into a short Markdown summary. The records never leave the machine, and neither does the report unless the user shares it.

Data folder: `${CLAUDE_PLUGIN_DATA}`
Run records: `${user_config.run_records}` (an unfilled placeholder means the default, `true`)

1. Run the script with the data folder above written as its concrete path. It is not an environment variable in the Bash tool, so a `$VAR` form expands to nothing. Add `--since YYYY-MM-DD` when the user names a period.

   ```bash
   python3 ${CLAUDE_PLUGIN_ROOT}/skills/report/scripts/report.py "<data-folder>" [--since YYYY-MM-DD]
   ```

2. Show the output as it is. Then add one line on what stands out, such as a track whose runs often miss a stop. If nothing stands out, say so. Do not restate the tables.

3. If the script says there are no records, check the Run records value above. When it is `false`, the log is off, and `/plugin configure maltar@maltar-designs` turns it on. When it is `true`, no run has reached close-out yet.

The report counts what the records say. A record is written by the run itself, so a run that skipped close-out leaves no line and does not appear at all.
