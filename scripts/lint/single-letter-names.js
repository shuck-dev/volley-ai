#!/usr/bin/env node
// Fails on a single-letter variable name in the given JS files.
// It reads const, let and var declarations, for-loop bindings, arrow and function parameters, and catch bindings.
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const DECLARATION = /\b(?:const|let|var)\s+([A-Za-z$])(?![\w$])/g
const PARENTHESISED_PARAMETERS = /(?:\bfunction\b\s*[\w$]*\s*|\bcatch\s*|)\(([^()]*)\)\s*(=>|\{)/g
const BARE_ARROW_PARAMETER = /(?<![\w$.)\]])([A-Za-z$])\s*=>/g

function blankStrings(line) {
  return line.replace(/(["'`])(?:\\.|(?!\1).)*\1/g, (match) => '""'.padEnd(match.length, " "))
}

export function findSingleLetterNames(source) {
  const findings = []
  source.split("\n").forEach((rawLine, lineIndex) => {
    if (/^\s*(\/\/|\*|\/\*)/.test(rawLine)) return
    const line = blankStrings(rawLine)
    const report = (name) => findings.push({ line: lineIndex + 1, name })
    for (const match of line.matchAll(DECLARATION)) report(match[1])
    for (const match of line.matchAll(BARE_ARROW_PARAMETER)) report(match[1])
    for (const match of line.matchAll(PARENTHESISED_PARAMETERS)) {
      const isFunctionLike = match[0].startsWith("function") || match[0].startsWith("catch") || match[2] === "=>"
      if (!isFunctionLike) continue
      for (const parameter of match[1].split(",")) {
        const name = parameter.trim().replace(/^\.\.\./, "").split("=")[0].trim()
        if (/^[A-Za-z$]$/.test(name)) report(name)
      }
    }
  })
  return findings
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  let failed = false
  for (const file of process.argv.slice(2)) {
    for (const finding of findSingleLetterNames(readFileSync(file, "utf8"))) {
      console.error(`${file}:${finding.line}: single-letter name "${finding.name}"; use a full word`)
      failed = true
    }
  }
  process.exit(failed ? 1 : 0)
}
