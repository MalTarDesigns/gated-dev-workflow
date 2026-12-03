---
name: 05-coupon-cart-bug
expected_outcome: "track Build, tier Standard, diagnose false, modes null"
plugins: ["../../.."]
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
tags: [triage, build]
---

Using maltar's work skill, triage only: The cart total is wrong with a coupon because the pricing util applies the discount after tax at src/pricing.js:42; fix it there and update the cart service that calls it.
