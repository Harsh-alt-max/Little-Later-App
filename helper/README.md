# Little Later helper

A small free server for the iPhone web app. It wakes iPhones when a reminder is due and reads link titles and pictures.

Cloudflare project: `little-later-app`. It builds this folder (root directory `helper`) with `npx wrangler deploy` every time the connected branch is pushed.

It has no settings or passwords: it makes its own notification key the first time it runs. Phones only send the times to wake them; what a reminder says stays on the phone.
