---@mod rocq-tools.proofs proof outline
---
---@brief [[
---Lists the proofs in the file so you can jump to one or to a step.
---@brief ]]

local util = require('rocq-tools.util')

local M = {}

local function jump(buf, client, pos)
  local row, col = util.to_byte(buf, pos, client.offset_encoding)
  local win = util.wins_of(buf)[1]

  if win then
    vim.api.nvim_set_current_win(win)
    vim.api.nvim_win_set_cursor(win, { row + 1, col })
    vim.cmd('normal! zz')
  end
end

---Picks a proof and jumps to it.
---
---`steps` lists every step too.
---@param steps? boolean
function M.pick(steps)
  require('rocq-tools.lsp').document_proofs(function(err, result, buf, client)
    vim.schedule(function()
      if err then
        util.notify('Proofs: ' .. err.message, vim.log.levels.ERROR)
        return
      end
      if not result then
        return
      end

      local items = {}
      for _, proof in ipairs(result.proofs or {}) do
        local statement = proof.statement.statement:gsub('%s+', ' ')
        table.insert(items, { label = statement, pos = proof.statement.range.start })
        if steps then
          for _, s in ipairs(proof.steps or {}) do
            table.insert(items, { label = '    ' .. s.tactic:gsub('%s+', ' '), pos = s.range.start })
          end
        end
      end
      if #items == 0 then
        util.notify('No proofs in this file')
        return
      end
      vim.ui.select(items, {
        prompt = 'Proofs',
        format_item = function(item)
          return item.label
        end,
      }, function(item)
        if item then
          jump(buf, client, item.pos)
        end
      end)
    end)
  end)
end

return M
