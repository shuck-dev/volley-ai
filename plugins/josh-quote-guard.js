// Denies a brief that claims Josh approved or said something the session does not bear out.

import { createBriefGuard } from "./lib/brief-guard.js"

export default createBriefGuard("josh-quote-guard", "josh-quote-guard.py")
