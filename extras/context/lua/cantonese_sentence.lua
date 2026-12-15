-- Whole-composition decoding is independent of committed history.
local M = {}
local loaded, data
local function model()
  if not loaded then
    loaded = true
    local ok, result = pcall(require, "cantonese_model")
    if ok and type(result) == "table" and type(result.lex) == "table"
        and type(result.pairs) == "table" then data = result end
  end
  return data
end

-- Keep the best path ending with each word at each byte boundary.
local function decode(code, graph)
  local paths = {[0] = {["^"] = {score=0, text="", count=0, evidence=0}}}
  for start = 0, #code - 1 do
    local prev = paths[start]
    if prev then
      for stop = start + 1, math.min(#code, start + 16) do
        local options = graph.lex[code:sub(start + 1, stop)]
        if options then
          local dest = paths[stop] or {}
          paths[stop] = dest
          for i = 1, #options, 2 do
            local word, weight = options[i], options[i+1]
            for last, state in pairs(prev) do
              local link = graph.pairs[last .. ":" .. word] or 0
              local score = state.score + weight + link - 14
              local old = dest[word]
              if not old or score > old.score or
                  (score == old.score and state.text .. word < old.text) then
                dest[word] = {text=state.text .. word, score=score,
                  count=state.count+1, evidence=state.evidence+link}
              end
            end
          end
        end
      end
    end
  end
  local best, high, second = nil, -math.huge, -math.huge
  for word, state in pairs(paths[#code] or {}) do
    local score = state.score + (graph.pairs[word .. ":$"] or 0)
    if score > high then
      best, second, high = state, high, score
    elseif score > second then second = score end
  end
  if best and best.count >= 2 and (best.evidence >= 2 or best.text:find("%a")) and high > second
      and utf8.len(best.text) >= 4 then return best.text end
end

function M.suggest(ctx, code, first)
  if #code < 9 or #code > 64 or first.start ~= 0 or first._end ~= #code
      or not ctx:get_option("cantonese_sentence") or ctx:get_option("ascii_mode")
      or first:get_genuine().type ~= "sentence" then return end
  local graph = model()
  if not graph then return end
  local text = decode(code, graph)
  if not text or text == first.text then return end
  -- Require agreement with part of the native result.
  local overlap = 0
  for _, c in utf8.codes(first.text) do
    if text:find(utf8.char(c), 1, true) then overlap = overlap + 1 end
  end
  if overlap >= 2 and (2 * overlap >= utf8.len(first.text) or text:find("%a")) then return text end
end

return M
