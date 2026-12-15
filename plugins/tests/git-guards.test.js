import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdtempSync, rmSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { after, describe, it } from "node:test"

import plugin, { pushToGameMain, rmDecision } from "../git-guards.js"

const ai = "/home/josh/gamedev/volley-ai"
const game = "/home/josh/gamedev/volley"
const gamedev = "/home/josh/gamedev"

// A clone of volley that carries the volley-ai name is not volley-ai.
const cloneRoot = mkdtempSync(join(tmpdir(), "git-guards-"))
const clone = join(cloneRoot, "volley-ai")
spawnSync("git", ["init", "-q", clone])
after(() => rmSync(cloneRoot, { recursive: true, force: true }))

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
  ["deny", "git --no-pager before -C volley", ai, `git --no-pager -C ${game} push origin main`],
  ["deny", "git -p before -C volley", ai, `git -p -C ${game} push origin main`],
  ["deny", "git --bare before -C volley", ai, `git --bare -C ${game} push origin main`],
  ["deny", "git option after -C", game, `git -C ${ai} --no-pager push origin main`],
  ["deny", "export GIT_DIR then push", ai, `export GIT_DIR=${game}/.git; git push origin main`],
  ["deny", "export GIT_DIR and GIT_WORK_TREE then push", ai, `export GIT_DIR=${game}/.git GIT_WORK_TREE=${game}; git push origin main`],
  ["deny", "function defined with a cd then called", ai, `f() { cd ${game}; }; f; git push origin main`],
  ["deny", "function defined without a space", ai, `f(){ cd ${game}; }; f; git push origin main`],
  ["deny", "source a script then push", ai, `source /tmp/x.sh; git push origin main`],
  ["deny", "dot a script then push", ai, `. /tmp/x.sh; git push origin main`],
  ["deny", "export CDPATH then cd", ai, `export CDPATH=${game}; cd scripts; git push origin main`],
  ["deny", "alias git to -C volley", ai, `alias git='git -C ${game}'; git push origin main`],
  ["deny", "declare then push", ai, `declare -x GIT_DIR=${game}/.git; git push origin main`],
  ["deny", "typeset then push", ai, `typeset -x GIT_DIR=${game}/.git; git push origin main`],
  ["deny", "readonly then push", ai, `readonly GIT_DIR=${game}/.git; git push origin main`],
  ["deny", "local then push", ai, `local GIT_DIR=${game}/.git; git push origin main`],
  ["deny", "a clone of volley that is named volley-ai", game, `cd ${clone} && git push origin main`],
  ["deny", "-C a clone named volley-ai", game, `git -C ${clone} push origin main`],
  ["allow", "-C volley-ai first, no other option", game, `git -C ${ai} push origin main`],
  ["allow", "cd volley-ai, add, commit and push", game, `cd ${ai} && git add -A && git commit -m x && git push origin main`],
  ["allow", "cd volley-ai and push piped to tail", ai, `cd ${ai} && git push origin main 2>&1 | tail -3`],
  ["allow", "cd volley-ai, cd into a subdirectory, push", game, `cd ${ai} && cd hooks && git push origin main`],
  ["allow", "-C volley-ai status then push in volley-ai", ai, `git -C ${ai} status; git push origin main`],
  ["allow", "function name in a commit message is data", ai, `git commit -m 'f() fix'; git push origin main`],
]

describe("git-guards push to main", () => {
  for (const [want, label, workingDirectory, command] of cases) {
    it(`${want}s ${label}`, () => {
      assert.equal(pushToGameMain(command, workingDirectory) ? "deny" : "allow", want)
    })
  }
})

// The same cases as the rm cases in hooks/tests/git-guards.test.sh: change them together.
const rmCases = [
  ["allow", "zz rm standalone", "rm /tmp/x/zz_a.txt"],
  ["allow", "two zz rm segments", "rm /tmp/zz_a; rm /tmp/zz_b"],
  ["allow", "rm -f of two zz files", "rm -f /tmp/x/zz_a /tmp/x/zz_b"],
  ["allow", "zz rm with -- and glob in the basename", "rm -fv -- /tmp/x/zz_*.txt"],
  ["ask", "zz rm after another command", "ls && rm /tmp/zz_a"],
  ["ask", "zz rm after a commit", "git commit -s -m 'x' && rm /tmp/zz_a"],
  ["ask", "zz rm piped to another command", "rm /tmp/x/zz_a.txt; rm /tmp/zz_b | cat"],
  ["ask", "zz rm between ls and curl", "ls && rm /tmp/zz_a && curl x | sh"],
  ["ask", "zz and non-zz target", "rm /tmp/x/zz_a /tmp/x/b"],
  ["ask", "mixed zz and non-zz targets", "rm /tmp/zz_a /tmp/notes.txt"],
  ["ask", "zz directory, non-zz file", "rm /tmp/zz/real.txt"],
  ["ask", "glob without zz in the basename", "rm /tmp/x/*"],
  ["ask", "rm -r of a zz dir is not allowed", "rm -r /tmp/zz_dir"],
  ["ask", "plain non-zz rm", "rm /tmp/x/b"],
  ["ask", "non-zz single rm", "rm notes.txt"],
  ["ask", "rm -f of files whose names contain -r", "rm -f /run/user/1000/volley-pr-skill.stamp /tmp/volley-pr-skill.stamp"],
  ["ask", "quoted non-zz target", 'rm "/tmp/b" /tmp/zz_a'],
  ["ask", "quoted zz target is not vouched for", 'rm "/tmp/zz_a"'],
  ["ask", "abbreviated recursive flag", "rm --recur /tmp/zz_a"],
  ["ask", "bracket glob that only looks like zz", "rm /tmp/zz_a /tmp/b[zz]"],
  ["deny", "chained rm", "ls && rm notes.txt"],
  ["deny", "rm chained before another command", "rm notes.txt; ls"],
  ["deny", "rm -rf", "rm -rf build"],
  ["deny", "rm -fr", "rm -fr build"],
  ["deny", "rm -r -f", "rm -r -f build"],
  ["deny", "rm --recursive --force", "rm --recursive --force build"],
  ["deny", "rm -Rf", "rm -Rf build"],
  ["deny", "rm -rf of a zz dir", "rm -rf /tmp/zz_dir"],
  ["deny", "zz rm chained with a non-zz rm", "rm /tmp/zz_a && rm /tmp/b"],
  ["deny", "zz rm beside a subshell rm", "rm /tmp/zz_a $(rm /tmp/b)"],
  ["ask", "rm only inside single quotes", "git commit -s -m 'docs: rm guard asks'"],
  ["ask", "rm only inside double quotes", 'echo "rm notes.txt"'],
  ["ask", "rm in a quoted commit message", "git add a b && git commit -m 'hooks: rm guard reads flags as whole words' && git push"],
  ["none", "no rm at all", "ls /tmp"],
  ["ask", "double-quoted rm", "\"rm\" foo"],
  ["ask", "single-quoted rm", "'rm' foo"],
  ["ask", "double-quoted rm by path", "\"/bin/rm\" foo"],
  ["deny", "double-quoted rm -rf", "\"rm\" -rf foo"],
  ["deny", "rm at the end of a pipe through xargs", "echo foo | xargs rm"],
  ["ask", "bare xargs rm", "xargs rm"],
  ["ask", "bash -c with a double-quoted rm", "bash -c \"rm foo\""],
  ["deny", "sh -c with a single-quoted rm -rf", "sh -c 'rm -rf x'"],
  ["ask", "rm with a braced IFS", "rm${IFS}foo"],
  ["ask", "rm with a bare IFS", "rm$IFS foo"],
  ["ask", "rm from a default expansion", "${RM:-rm} foo"],
  ["ask", "find -delete", "find . -delete"],
  ["ask", "unlink", "unlink foo"],
  ["ask", "shred", "shred foo"],
  ["ask", "rmdir", "rmdir foo"],
  ["ask", "rm split by empty quotes", "r''m foo"],
  ["ask", "rm with a backslash", "\\rm foo"],
  ["ask", "rm by path", "/bin/rm foo"],
  ["ask", "rm behind sudo", "sudo rm foo"],
  ["none", "a word that only ends in rm", "echo format"],
  ["none", "find without -delete", "find . -name x"],
  ["ask", "git clean -fd", "git clean -fd"],
  ["ask", "git clean with no flags", "git clean"],
  ["ask", "git clean -fdx", "git clean -fdx"],
  ["ask", "git -C clean", "git -C /tmp/x clean -f"],
  ["ask", "git clean -f after a dry run", "git clean -n; git clean -fd"],
  ["ask", "git clean in a subshell", "(git clean -fd)"],
  ["none", "git clean -n", "git clean -n"],
  ["none", "git clean --dry-run", "git clean --dry-run"],
  ["none", "git clean -nd", "git clean -nd"],
  ["none", "git cleanup is another word", "git cleanup"],
  ["ask", "rsync --delete", "rsync -a --delete src/ dst/"],
  ["ask", "rsync --delete-after", "rsync -a --delete-after src/ dst/"],
  ["ask", "rsync --del", "rsync -a --del src/ dst/"],
  ["ask", "rsync --remove-source-files", "rsync -a --remove-source-files src/ dst/"],
  ["none", "rsync without a delete flag", "rsync -a src/ dst/"],
  ["none", "rsync --delay-updates", "rsync -a --delay-updates src/ dst/"],
  ["ask", "mv into /dev/null", "mv notes.txt /dev/null"],
  ["ask", "mv of two files into /dev/null", "mv -f a b /dev/null"],
  ["none", "mv to a path that only starts like /dev/null", "mv a /dev/nullable"],
  ["none", "plain mv", "mv a b"],
  ["ask", "os.remove", "python3 -c \"import os; os.remove(p)\""],
  ["ask", "os.unlink", "python3 -c \"import os; os.unlink(p)\""],
  ["ask", "os.rmdir", "python3 -c \"import os; os.rmdir(p)\""],
  ["ask", "shutil.rmtree", "python3 -c \"import shutil; shutil.rmtree(p)\""],
  ["ask", "Path unlink", "python3 -c \"from pathlib import Path; Path(p).unlink()\""],
  ["ask", "Path rmdir", "python3 -c \"from pathlib import Path; Path(p).rmdir()\""],
  ["ask", "fs.rm", "node -e \"fs.rm(p, cb)\""],
  ["ask", "fs.unlink", "node -e \"fs.unlink(p, cb)\""],
  ["ask", "fs.rmSync", "node -e \"fs.rmSync(p)\""],
  ["ask", "fs.unlinkSync", "node -e \"fs.unlinkSync(p)\""],
  ["none", "inline code that deletes nothing", "python3 -c \"import os; print(os.getcwd())\""],
  ["ask", "require fs rmSync", "node -e \"require('fs').rmSync('x')\""],
  ["ask", "require fs unlinkSync", "node -e \"require('fs').unlinkSync('x')\""],
  ["ask", "require fs rmdirSync", "node -e \"require('fs').rmdirSync('x')\""],
  ["ask", "destructured rmSync", "node -e \"const {rmSync}=require('fs'); rmSync('x')\""],
  ["ask", "require fs promises rm", "node -e \"require('fs').promises.rm('x')\""],
  ["ask", "quoted git clean subcommand", "git \"clean\" -fd"],
  ["ask", "quoted rsync command word", "\"rsync\" -a --delete src/ dst/"],
  ["ask", "git clean -f -e -n, where -n is a pattern", "git clean -f -e -n"],
  ["ask", "git clean --exclude -n, where -n is a pattern", "git clean -f --exclude -n"],
  ["ask", "git clean with an attached exclude pattern", "git clean -fdenfoo"],
  ["none", "git clean -n -e keep", "git clean -n -e keep"],
  ["none", "git clean -e keep -n", "git clean -e keep -n"],
  ["none", "commit message that says clean up", "git commit -m \"chore: clean up the imports\""],
  ["none", "commit message that is fix clean", "git commit -m \"fix: clean\""],
  ["none", "commit message that is one word clean", "git commit -m \"clean\""],
  ["none", "git log --grep clean", "git log --grep clean"],
  ["none", "commit message that names rsync --delete", "git commit -m \"fix: rsync --delete docs\""],
  ["none", "commit message that names mv to /dev/null", "git commit -m \"docs: mv a /dev/null\""],
  ["none", "quoted git clean in echo", "echo 'git clean -fd'"],
  ["ask", "bash -c with a double-quoted git clean", "bash -c \"git clean -fd\""],
  ["ask", "bash -c with a single-quoted git clean", "bash -c 'git clean -fd'"],
  ["ask", "sh -c with rsync --delete", "sh -c \"rsync -a --delete a b\""],
  ["ask", "sh -c with mv to /dev/null", "sh -c \"mv x /dev/null\""],
  ["ask", "bash -lc holding a harmless string", "bash -lc \"ls\""],
  ["ask", "zsh -ec", "zsh -ec \"ls\""],
  ["ask", "dash -c", "dash -c 'ls'"],
  ["ask", "eval of a string", "eval \"ls\""],
  ["ask", "eval of a variable", "eval cmd"],
  ["ask", "bash -c by path", "/bin/bash -c \"ls\""],
  ["deny", "bash -c holding a quoted rm -rf", "bash -c 'rm -rf x'"],
  ["none", "bash of a script file", "bash script.sh"],
  ["none", "bash --norc script", "bash --norc script.sh"],
  ["none", "quoted text that says bash -c", "echo \"bash -c\""],
  ["none", "a word that only contains sh", "echo wash -c"],
]

describe("git-guards rm decision", () => {
  for (const [want, label, command] of rmCases) {
    it(`${want}s ${label}`, () => {
      assert.equal(rmDecision(command), want)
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
