import assert from "node:assert/strict"
import { describe, it } from "node:test"

const CREATE = /(^|[;&|(]|\n)\s*([A-Za-z_][A-Za-z0-9_]*=\S*\s+)*gh\s+pr\s+create(\s|$)/
const PR_URL = /github\.com\/[^/\s"]+\/[^/\s"]+\/pull\/(\d+)/g

describe("battle-reminder CREATE", () => {
  const fires = (label, cmd) => it(label, () => assert.ok(CREATE.test(cmd)))
  const quiet = (label, cmd) => it(label, () => assert.ok(!CREATE.test(cmd)))

  fires("plain create", 'gh pr create --draft --title "feat: x"')
  fires("test: title", 'gh pr create --draft --title "test: x"')
  fires("piped to tail", 'gh pr create --draft --title "feat: x" | tail -1')
  fires("after a push", "git push -u origin HEAD && gh pr create --draft")
  fires("after an env assignment", "GH_TOKEN=x gh pr create --draft")

  quiet("echoing the words", 'echo "gh pr create"')
  quiet("grep for the words", 'grep -rn "gh pr create" docs')
  quiet("another gh command", "gh pr view 5")
})

describe("battle-reminder PR_URL", () => {
  it("reads the number from a pull URL", () => {
    const urls = [..."https://github.com/shuck-dev/volley/pull/1348\n".matchAll(PR_URL)]
    assert.equal(urls[0][1], "1348")
  })

  it("finds nothing in a piped output", () => {
    assert.equal([..."draft\n".matchAll(PR_URL)].length, 0)
  })
})
