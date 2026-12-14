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
  ["deny", "cd to a missing volley path after volley-ai", game, `cd ${ai} && git commit -m x; cd /nonexistent/volley && git push origin main`],
  ["deny", "bare push from cwd volley, no cd", game, `git push origin main`],
  ["deny", "cd to a missing relative volley-ai fails, push runs in volley", game, `cd volley-ai; git push origin main`],
  ["deny", "cd to a missing directory under volley-ai", game, `cd ${ai}/nope; git push origin main`],
  ["deny", "popd after pushd is not followed", game, `pushd ${ai} && popd && git push origin main`],
  ["deny", "dotdot out of volley-ai through HOME", game, `cd $HOME/gamedev/volley-ai/../volley && git push origin main`],
  ["deny", "dotdot out of volley-ai by absolute path", game, `cd ${ai}/../volley && git push origin main`],
  ["deny", "brace group cd into volley", ai, `{ cd ${game}; git push origin main; }`],
  ["deny", "if cd into volley", ai, `if cd ${game}; then git push origin main; fi`],
  ["deny", "sh -c cd into volley", ai, `sh -c "cd ${game} && git push origin main"`],
  ["deny", "GIT_DIR points at volley", ai, `GIT_DIR=${game}/.git git push origin main`],
  ["deny", "env -C into volley", ai, `env -C ${game} git push origin main`],
  ["deny", "git -c config before push", game, `git -c a=b push origin main`],
  ["deny", "git --git-dir at volley", ai, `git --git-dir=${game}/.git push origin main`],
  ["deny", "command cd into volley", ai, `command cd ${game} && git push origin main`],
  ["deny", "cd volley-ai || true may not have run", game, `cd ${ai} || true; git push origin main`],
  ["deny", "cd volley-ai || exit may not have run", game, `cd ${ai} || exit 1; git push origin main`],
  ["deny", "xargs supplies the git", ai, `echo main | xargs git -C ${game} push origin`],
  ["deny", "backtick cd target", ai, `cd \`echo ${game}\` && git push origin main`],
  ["deny", "command substitution cd target", ai, `cd $(echo ${game}) && git push origin main`],
  ["deny", "command substitution -C target", ai, `git -C "$(git rev-parse --show-toplevel)" push origin main`],
  ["deny", "variable in a cd target", game, `cd "$HOME/gamedev/volley-ai" && git push origin main`],
  ["deny", "cd into volley in a heredoc body is not data", ai, `cat <<EOF\ncd ${game}\nEOF\ngit push origin main`],
  ["deny", "cd volley-ai in a heredoc body does not move the push", game, `cat <<EOF\ncd ${ai}\nEOF\ngit push origin main`],
  ["deny", "cd target from a variable", ai, `d=${game}; cd $d && git push origin main`],
  ["deny", "redirect right after main", game, `git push origin main>&2`],
  ["deny", "cd volley-ai in the background", game, `cd ${ai} & git push origin main`],
  ["deny", "cd volley-ai on the left of a pipe", game, `cd ${ai} | cat; git push origin main`],
  ["deny", "cd after a pipe or ||", game, `true || cd ${ai} && git push origin main`],
  ["deny", "cd back with - then push", ai, `cd ${game}; cd -; git push origin main`],
  ["deny", "volley-ai only in a trailing comment", game, `git push origin main # cd ${ai}`],
  ["deny", "exec after cd into volley", ai, `cd ${game} && exec git push origin main`],
  ["deny", "-C volley with -c config", ai, `git -C ${game} -c x=y push origin main`],
  ["deny", "two -C options are not followed", ai, `git -C ${ai} -C ../volley push origin main`],
  ["deny", "unknown start directory with a relative cd", "", `cd volley-ai && git push origin main`],
  ["deny", "unknown start directory with a bare push", "", `git push origin main`],
  ["deny", "unbalanced quote hides the rest", game, `echo 'x; cd ${ai}; git push origin main`],
  ["allow", "absolute cd from an unknown start directory", "", `cd ${ai} && git push origin main`],
  ["allow", "-C volley-ai with -u", game, `git -C ${ai} push -u origin main`],
  ["allow", "bare push inside volley-ai", ai, `git push origin main`],
  ["allow", "cd volley-ai then fetch then push on later lines", game, `cd ${ai}\ngit fetch\ngit push origin main`],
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
