-- A hint can only promote a complete native candidate. No history is saved.
local hints = require("cantonese_pairs")

local function filter(input, env)
  local ctx = env.engine.context
  local code = ctx.input
  local wanted
  if not ctx:get_option("no_cantonese_context") and #code >= 2
      and code:match("^[a-z]+$") and ctx.caret_pos == #code then
    local prev = ctx.commit_history:latest_text()
    if prev and prev ~= "" then
      wanted = hints[prev .. ":" .. code]
    end
  end
  local pending = {}
  for cand in input:iter() do
    if wanted then
      if cand.start ~= 0 or cand._end ~= #code
          or (cand.type == "user_phrase" and utf8.len(cand.text) ~= 1)
          or cand.type == "completion" or #pending >= 20 then
        wanted = nil
      elseif cand.text == wanted then
        yield(cand)
        cand = nil
        wanted = nil
      end
      if not wanted then
        for _, item in ipairs(pending) do yield(item) end
        pending = {}
      end
    end
    if wanted then
      pending[#pending + 1] = cand
    elseif cand then
      yield(cand)
    end
  end
  for _, item in ipairs(pending) do yield(item) end
end

return filter
