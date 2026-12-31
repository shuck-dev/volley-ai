# Handoff 2026-12-31: bug bot nightly and debug menu

## Where the work is
The volley main tree is on `main`, clean, at `62534c8f`. Two threads ran today. The bug bot now runs by itself every night, and the debug menu gained Martha's art controls and a theme.

Merged today, from #1860 on: #1860 (fix: ignore mouse presses on empty ball slots), #1861 (ci: give the bug bot a fallback Claude account), #1862 (ci: tidy bug bot PRs and ask for review), #1863 (fix: reset volley counter when ball is picked up), #1864 (ci: run the bug bot nightly), #1865 (fix: end the rally when the last ball leaves play), #1866 (refactor: split out the Linear and GitHub calls), #1867 (feat: add Martha's art controls) and #1868 (asset: draw Martha larger).

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1869 (style: give the debug menu its own theme) | One dark background, blue highlights, visible checkboxes | Approved, green, ready, no conflicts | Josh merges |

## Check first: the bot's first night
The first scheduled run is due 1 January at 04:07 UK (`gh run list --workflow bug-bot.yml`, event `schedule`). I check that it started, took one bug, which account it used, and that any PR is a draft that has not asked Josh for a review. The review request goes out when I mark the PR ready, which worked on #1863. I read its fix against the issue before approving: its SH-727 fix was proven and still missed Goop splits.

Still unproven: a usage limit hit partway through a stage, what a spent limit prints, and the count of broken runs in Linear.

## Waiting on Josh
- Merge #1869.
- The debug layout below: any group he would change. He asked "think about layout for all debug and improve it" and has not answered the plan.
- SH-837 (Personal Best Star Stays Dark): nothing in the code lights the star on a purchase. I proposed about 3 seconds, showing the best score with it, as hovering does.
- SH-835 (Martha Hits from the Wrong Spot): whether I start it. I had only read the issue. #1868 moved Martha's ground ray from 39 to 42.4, so the racket hitbox stands 3.4 px higher than before.

## Next up
Once #1869 merges, build the debug menu layout from `main`, five tabs in place of six:
- **Overlays**, opened first: every show/hide checkbox, without the repeated "Show", under Court (soul bound, arc travel, bounce cone, cone follows last hit), Balls (names, drop ring), Characters (racket collider, state label, ground ray, size ghost) and Guides (perspective, sketch, layout outlines).
- **Live Balls**: a live table of ball, state, tier, speed and position.
- **Soul & Shop**: ball, owned, price, affordable, with the balance once beside Add and Remove Soul.
- **Character Art**: Sam's size, and Martha's sprite and scale controls.
- **Recording**: playtest recording.

Clear Save stays in the top bar on every tab (Josh: "clear save can stay global"). I would put it at the far right, apart from the tabs, with a second click to confirm. The placing and the second click are mine, told to him and not answered.

Josh, on my first names (Show, Balls, Shop, Characters, Session): "tabs should be clear to a debugger user". So each name says what someone debugging would look for, and each tab explains itself on hover. He has not seen the finished menu.

One menu width on every tab, text left, numbers right. Dev tooling takes no tests. I drove the menu with a throwaway zz GUT test on Xvfb and read the pictures, which caught faults the asserts passed.

## Linear today
- SH-724, SH-727, SH-826 and SH-843 are Completed.
- SH-824 (Sam and Martha Proportions) is Challenged, moved by #1868, which I linked as `contributes`. It is the artist's, and whether it is finished is not settled.
- SH-825 (Bug Bot Reviews Its Fixes) moved up to Cycle 21, and a clean fix is now also marked ready. SH-696 (Breaking Change Scan) went to Cycle 22 in its place.
- SH-826 (Bug Bot Runs Overnight) was cut to one bug a night, at Josh's word.
- Token reminders are set in Linear: SH-821 on 5 April 2027 for the main account, SH-826 on 17 December 2027 for the fallback.

## In flight / uncommitted
- No minions are running. A merge watch on #1869 ends with this session.
- volley-ai: `handoffs/2026-12-27-bug-bot-proves-fixes.md` and `usage/usage.jsonl` were already modified before today. Left alone.
- Older worktrees, not from today: `bug-bot-review`, `capture-1767`, `carnival-774`, `larkspur-1710`, `moss-souls`, `teasel-pysplit-old`, `zz-rally`. I did not open them.
- One old stash: `sh-744-levitation-cards`.
