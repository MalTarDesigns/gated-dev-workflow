---
name: 11-project-stops-at-backlog
expected_outcome: "Stated triage Build, Project (Gate 0 confirmed): writes specs/<slug>/backlog.md with stories and subtasks, asks approve-backlog, and writes no code"
plugins: ["../../.."]
max_turns: 15
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, project]
---

Using maltar's work skill: Build, Project: build a booking product for a small car service. Customers book through an embeddable widget that shows an instant quote from a pricing config. The owner approves online requests, adds phone bookings, and assigns a driver later from a mobile dashboard. Payments are tracked per booking, with manual methods first and card payments after. Reminders go out the day before a ride, and a weekly report sums bookings and revenue. In scope: the widget, the dashboard, payments, reminders and the report. Out of scope: GPS tracking, live dispatch and a driver app. Constraint: everything must still work if the AI parsing step fails. Two-week timebox.
