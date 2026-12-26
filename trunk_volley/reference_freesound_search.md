---
name: reference_freesound_search
description: "The corrections behind how I search Freesound for Volley! sounds. I search every duration, read every results page and match the HTML's &amp;page=N link by page=(\\d+). The API with Token auth is the first route. I hand Josh the Freesound links to listen to, with no preview downloads, and open each as a tab in his running Firefox. The freesound skill carries the procedure. FIRES WHEN I look for a sound effect or report what Freesound has."
metadata:
  parent: project_art_and_audio_assets
  node_type: memory
  type: reference
---

**The `freesound` skill carries the procedure.** It covers search, the link list, cutting takes, credit and the report. This node holds the corrections that shaped it.

**I search every duration.** A long recording can hold the sound I want: "Tennis Bounce Ball on Grass" runs 37.7 s, a run of bounces that single hits are cut from. Josh, 2026-12-19: "dont filter duration". Corrects: a 0 to 10 s duration filter that hid that recording.

**I read every results page.** Josh, 2026-12-19, asked "how do you search?". I had read only page 1 of "tennis ball bounce", which holds 33 CC0 sounds over two pages. He asked "does that cover all pages?", then "remember that". Corrects: a search reported as complete from its first page only.

**I match the page link by `page=(\d+)` alone.** The same day, straight after the every-page rule landed, a page-link pattern for `&page=` missed the HTML's `&amp;page=N` and stopped at page 1 again.

**The API is the first route.** Later that day Josh set up an API key, and the search page became the fallback. Josh, 2026-12-19, asked "freesound could be a skill?", and the procedure moved into the `freesound` skill.

**I hand Josh the links, and he listens on Freesound himself.** Each candidate comes as its Freesound link with the author, the title, the length and why it might fit. I download no previews and cut no picks folder to audition unless he asks. Cutting takes starts from the original he downloads and picks. Why: Josh, 2026-12-19, rejected a folder of 29 takes I had cut from previews. While I was downloading more previews to cut, he said "just the links dont download previews". Corrects: audition takes cut from downloaded previews.

**I open each candidate as a tab in Josh's running Firefox.** Besides the list in chat, I run `firefox --new-tab <url>` locally for each candidate's Freesound page, one call per URL. Firefox reuses the open window. Why: Josh, 2026-12-19, after I listed Freesound links in chat: "next time could you just open these as a tab in the open firefox?" Corrects: candidates handed over only as links in chat.
