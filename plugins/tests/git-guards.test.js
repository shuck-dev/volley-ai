import assert from "node:assert/strict"
import { describe, it } from "node:test"

import plugin, { pushToGameMain } from "../git-guards.js"

const ai = "/home/josh/gamedev/volley-ai"
const game = "/home/josh/gamedev/volley"
const gamedev = "/home/josh/gamedev"

// The same cases as the push cases in hooks/tests/git-guards.test.sh: change them together.
const cases = [
  ["allow", "push main from cwd volley-ai", ai, "git push origin main"],
  ["deny", "push main from cwd volley", game, "git push origin main"],
  ["allow", "git -C volley-ai push main from cwd volley", game, `git -C ${ai} push origin main`],
  ["allow", "cd volley-ai && push main from cwd volley", game, `cd ${ai} && git push origin main`],
  ["deny", "git -C volley push main from cwd volley-ai", ai, `git -C ${game} push origin main`],
  ["allow", "cd volley-ai; push main from cwd volley", game, `cd ${ai}; git push origin main`],
  ["allow", "cd volley-ai on one line, push on the next", game, `cd ${ai}\ngit push origin main`],
  ["allow", "fetch, then cd volley-ai, then push", game, `git fetch origin && cd ${ai} && git push origin main`],
  ["allow", "pushd volley-ai then push", game, `pushd ${ai} && git push origin main`],
  ["allow", "quoted cd path", game, `cd "${ai}" && git push origin main`],
  ["allow", "single-quoted cd path", game, `cd '${ai}' && git push origin main`],
  ["allow", "tilde cd path", game, `cd ~/gamedev/volley-ai && git push origin main`],
  ["allow", "relative cd from the parent directory", gamedev, `cd volley-ai && git push origin main`],
  ["allow", "relative cd from cwd volley", game, `cd ../volley-ai && git push origin main`],
  ["allow", "tilde -C path", game, `git -C ~/gamedev/volley-ai push origin main`],
  ["allow", "relative -C path", game, `git -C ../volley-ai push origin main`],
  ["allow", "cd volley-ai with -P", game, `cd -P ${ai} && git push origin main`],
  ["allow", "cd volley-ai in a subshell", game, `(cd ${ai} && git push origin main)`],
  ["allow", "cd volley-ai, || exit, then push", game, `cd ${ai} || exit 1; git push origin main`],
  ["allow", "cd volley then cd volley-ai then push", game, `cd ${game} && cd ${ai} && git push origin main`],
  ["allow", "cd volley-ai, fetch, merge, push", game, `cd ${ai} && git fetch && git merge origin/main && git push origin main`],
  ["allow", "-C volley-ai wins over a cd into volley", game, `cd ${game} && git -C ${ai} push origin main`],
  ["allow", "push after fetch from cwd volley-ai", ai, `git fetch && git push origin main`],
  ["deny", "git -C volley-ai fetch then a bare push in volley", game, `git -C ${ai} fetch && git push origin main`],
  ["deny", "-C volley-ai pull then -C volley push", game, `git -C ${ai} pull && git -C ${game} push origin main`],
  ["deny", "cd volley-ai, then cd back to volley, then push", game, `cd ${ai} && git fetch; cd ${game} && git push origin main`],
  ["deny", "subshell cd volley-ai does not carry out", game, `(cd ${ai} && git fetch); git push origin main`],
  ["deny", "cd volley-ai then cd volley on separate lines", game, `cd ${ai}\ncd ${game}\ngit push origin main`],
  ["deny", "cd volley from cwd volley-ai", ai, `cd ${game} && git push origin main`],
  ["deny", "relative cd to volley from cwd volley-ai", ai, `cd ../volley && git push origin main`],
  ["deny", "cd volley-ai in an echo is not a cd", game, `echo cd ${ai}; git push origin main`],
  ["deny", "cd volley-ai inside a commit message", game, `git commit -m 'cd ${ai}; x' && git push origin main`],
  ["deny", "cd volley-ai but -C volley", game, `cd ${ai} && git -C ${game} push origin main`],
  ["deny", "cd - is untracked, so judged outside", game, `cd ${ai} && cd - && git push origin main`],
  ["deny", "cd to a missing volley path after volley-ai", game, `cd ${ai} && git commit -m x; cd /nonexistent/volley && git push origin main`],
  ["deny", "bare push from cwd volley, no cd", game, `git push origin main`],
]

describe("git-guards push to main", () => {
  for (const [want, label, workingDirectory, command] of cases) {
    it(`${want}s ${label}`, () => {
      assert.equal(pushToGameMain(command, workingDirectory) ? "deny" : "allow", want)
    })
  }
})

describe("git-guards plugin hook", async () => {
  const handlers = {}
  await plugin.setup({ directory: game, tool: { hook: async (name, fn) => { handlers[name] = fn } } })

  it("throws for a push to main in the game repo", () => {
    assert.throws(() => handlers["execute.before"]({ tool: "bash", cwd: game, input: { command: "git push origin main" } }), /Direct push to main/)
  })

  it("lets a cd volley-ai push through from the game repo", () => {
    handlers["execute.before"]({ tool: "bash", cwd: game, input: { command: `cd ${ai}; git push origin main` } })
  })
})
