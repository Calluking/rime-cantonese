-- Only the current Rime session supplies context. Never inspect the document.
local hints = require("cantonese_pairs")
local completions = require("cantonese_completions")
local M = {}
local timeout = 30

local function clear(env)
  env.words = {}
  env.last = nil
end

local function expire(env)
  local now = os.time()
  if env.last and (now < env.last or now - env.last >= timeout) then
    clear(env)
  end
  return now
end

function M.init(env)
  clear(env)
  local ctx = env.engine.context
  env.on_commit = ctx.commit_notifier:connect(function(c)
    local text = c:get_commit_text()
    if c:get_option("no_cantonese_context") or not text or text == ""
        or #text > 48 or text:find("[%s%p%w]") then
      clear(env)
      return
    end
    for _, cp in utf8.codes(text) do
      if cp < 0x3400 or cp > 0x9fff then clear(env); return end
    end
    env.last = expire(env)
    local words = env.words
    words[#words + 1] = text
    if c:get_option("no_multi_context") then
      env.words = {text}
    elseif #words > 3 then
      table.remove(words, 1)
    end
  end)
  env.on_key = ctx.unhandled_key_notifier:connect(function(_, key)
    if not key:release() then clear(env) end
  end)
  env.on_option = ctx.option_update_notifier:connect(function(_, name)
    if name == "ascii_mode" or name == "no_cantonese_context" then
      clear(env)
    elseif name == "no_multi_context" and #env.words > 1 then
      env.words = {env.words[#env.words]}
    end
  end)
end

function M.fini(env)
  env.on_commit:disconnect()
  env.on_key:disconnect()
  env.on_option:disconnect()
  clear(env)
end

local food = { "魚", "牛肉", "豬肉", "雞肉", "羊肉", "蝦", "海鮮", "雞蛋",
  "花生", "西瓜", "水果", "生果", "榴槤", "早餐", "晚餐", "壽司", "辣嘢" }
-- Some useful continuations cross dictionary word boundaries.
local phrases = {}
for _, text in ipairs(food) do
  for _, pronoun in ipairs({"我", "佢", "你"}) do
    phrases[text .. pronoun .. "唔:sik"] = "食"
  end
end
for _, number in ipairs({"一", "兩", "三", "四", "五", "十"}) do
  for _, extra in ipairs({"", "多"}) do
    phrases["等" .. extra .. number .. ":fan"] = "分"
    phrases["買" .. extra .. number .. ":fan"] = "份"
  end
end

local function lookup(env, ctx, code)
  expire(env)
  local words = env.words
  local n = #words
  if n == 0 then return end
  if ctx.commit_history:latest_text() ~= words[n] then clear(env); return end
  if not ctx:get_option("no_multi_context") then
    -- Prefer the longest complete suffix, then fall back to one selection.
    for i = 1, n - 1 do
      local key = table.concat(words, "", i) .. ":" .. code
      local hit = phrases[key] or hints[key]
      if hit then return hit end
    end
  end
  return hints[words[n] .. ":" .. code]
end

-- The exact ranker has already expired or invalidated stale context.
local function predict(env, ctx, code)
  if ctx:get_option("no_cantonese_completion") then return end
  local words = env.words
  for i = 1, #words do
    local key = table.concat(words, "", i) .. ":" .. code:sub(1, 2)
    local bucket = completions[key]
    if bucket then
      for full, text in bucket:gmatch("([a-z]+)([^a-z ]+)") do
        if #code < #full and full:sub(1, #code) == code then
          return text, full:sub(#code + 1)
        end
      end
    end
  end
end

function M.func(input, env)
  local ctx = env.engine.context
  local code = ctx.input
  local wanted, suggestion, remainder
  if not ctx:get_option("no_cantonese_context") and #code >= 2
      and code:match("^[a-z]+$") and ctx.caret_pos == #code then
    wanted = lookup(env, ctx, code)
    suggestion, remainder = predict(env, ctx, code)
  end
  -- Keep the native first choice and require explicit selection. The
  -- downstream uniquifier removes any duplicate later in the stream.
  local emit = yield
  if suggestion then
    emit = function(first)
      emit = yield
      yield(first)
      if first.start == 0 and first.text ~= suggestion then
        yield(Candidate("completion", 0, #code, suggestion, " ↦ " .. remainder))
      end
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
        emit(cand)
        cand = nil
        wanted = nil
      end
      if not wanted then
        for _, item in ipairs(pending) do emit(item) end
        pending = {}
      end
    end
    if wanted then
      pending[#pending + 1] = cand
    elseif cand then
      emit(cand)
    end
  end
  for _, item in ipairs(pending) do emit(item) end
end

return M
