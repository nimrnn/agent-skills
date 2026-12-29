---
name: browser-handoff
description: Hand the current playwright-cli browser to the human operator through a temporary link. Use whenever browser work is blocked by something that needs a person, such as a CAPTCHA, OTP or 2FA, OAuth consent or login without credentials, card entry or payment approval, even if the operator did not mention a handoff.
---

# Browser handoff

The operator controls the same browser you are using, then you continue in it.
`<skill-dir>` is the folder holding this file. Run all `playwright-cli` commands from the directory where the session was opened.

## Before you start
- Use the session that is already open. Do not open, close or restart a browser for a handoff, because unsaved page state would be lost.
- When you open a new browser for other work, add `--persistent --idle-timeout=0`.
- In the commands below, `<name>` is the session name from `playwright-cli list` (omit `-s` for the default session).

## Steps
1. Run `playwright-cli list` and `playwright-cli -s=<name> tab-list`. Note the session, current tab and URL.
2. Run `bash <skill-dir>/scripts/browser-handoff.sh start`. If it fails, retry once, then report the error and stop.
3. Send the operator: the link, session name, tab, exact action needed, and "expires in 30 minutes".
4. Run no browser commands. Wait for the reply.
5. On "done", run `bash <skill-dir>/scripts/browser-handoff.sh stop`.
6. Check tabs (see below), then take a new snapshot. Old element refs may be stale.
7. If the blocker is gone, continue the task. If not, explain what you see and hand off once more. After 2 failed handoffs, stop and report.

## New tabs and popups
OAuth and payment flows often open or close tabs, so the tab you left may not be the one with the result.
1. Run `playwright-cli -s=<name> tab-list` and compare it with the list from step 1.
2. For each new or changed tab, run `tab-select <index>`, then `snapshot`.
3. Continue on the tab that shows the result of the operator's action. A popup that closed itself is normal: check the original tab.
4. Do not close tabs until you have confirmed the result. If you cannot tell which tab is right, ask the operator.

## Edge cases
- "cancel": run `stop` and end the task.
- No reply in 30 minutes: run `stop`, keep the browser open, report that the task is paused.
- Link expired or broken: run `start` again and send the new link.
- Session closed: reopen it, return to the page, and report that unsaved page data was lost.
- Payment: never submit or retry a payment yourself. First check whether it already went through.

## Privacy
While the operator is typing, take no screenshots, snapshots or recordings. Do not copy passwords, card numbers or one-time codes into notes, logs or reports. Send the link only to the operator.
