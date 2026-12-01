---@mod rocq-tools.fmt.keywords sentence kinds
---
---@brief [[
---The first word of a sentence says what it is.
---
---The splitter and the layout both read these tables, so they agree on where proofs start and end.
---@brief ]]

local M = {}

M.PROOF_START = { Proof = true }

M.PROOF_END = { Qed = true, Defined = true, Admitted = true, Abort = true, Save = true }

-- Sentences that open a proof, with or without `Proof.`
M.STATEMENT = {
  Theorem = true,
  Lemma = true,
  Fact = true,
  Remark = true,
  Corollary = true,
  Proposition = true,
  Property = true,
  Example = true,
  Goal = true,
  Conjecture = true,
}

return M
