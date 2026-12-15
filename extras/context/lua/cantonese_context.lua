-- Only the current Rime session supplies context. Never inspect the document.
local hints = require("cantonese_pairs")
local completions = require("cantonese_completions")
local shortcuts = require("cantonese_shortcuts")
local follow = require("cantonese_next")
local sentence = require("cantonese_sentence")
local personal = require("cantonese_personal")
local M = {}

local initials = require("cantonese_initials")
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
    personal.confirm(c, words[#words], text)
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
    if name == "cantonese_personal" or name == "ascii_mode" or name == "no_cantonese_context" then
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
    if #code == 1 and not ctx:get_option("no_cantonese_single") then
      local choice = shortcuts[key]
      if choice then
        local full, target = choice:match("^([a-z]+)(.+)$")
        return target, full:sub(2)
      end
    end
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

-- Prefer a location after a pronoun and a group boundary before 搵幫手.
-- Match both the completed spelling and the ambiguous native rendering.
local function collocation(code, first)
  if first.start ~= 0 or first._end ~= #code or first:get_genuine().type ~= "sentence" then
    return
  end
  local text = first.text
  if code:match("hainidou$") then
    for _, who in ipairs({"你", "我", "佢", "大家", "哋"}) do
      local fixed, n = text:gsub(who .. "係呢度$", who .. "喺呢度")
      if n > 0 then return fixed end
    end
  elseif code:match("zouwanbongsau$") then
    for _, group in ipairs({"交流", "工作", "學習", "小", "關注"}) do
      local fixed, n = text:gsub(group .. "遭瘟幫手$", group .. "組搵幫手")
      if n > 0 then return fixed end
    end
  end
end

function M.func(input, env)
  local ctx = env.engine.context
  local code = ctx.input
  local request = follow.next[ctx:get_property("cantonese_next_request")]
  if request and request[2] == code then
    yield(Candidate("cantonese_next", 0, #code, request[1], ""))
    return
  end

  local preferred, wanted, suggestion, remainder, short
  local ordinary = code:match("^[a-z]+$") and not code:find("[xvq]")
      and not code:match("^r") and ctx.caret_pos == #code
  if ordinary and not ctx:get_option("no_cantonese_context") then
    wanted = lookup(env, ctx, code)
    if not wanted and #env.words == 0 and code == "jiceoi" then wanted = "移除" end
    if code == "zou" and env.words[#env.words] == "交流" then wanted = "組" end
    preferred = personal.preferred(ctx, env.words[#env.words], code)
    if #code == 1 then wanted = nil end
    suggestion, remainder = predict(env, ctx, code)
    if #code >= 3 and not ctx:get_option("no_cantonese_completion")
        and not ctx:get_option("no_cantonese_initials") then
      -- A dictionary initialism alone is too weak to displace candidate two.
      short = initials[code]
    end
  end

  local contextual = ordinary and not preferred and not ctx:get_option("ascii_mode")
      and not ctx:get_option("no_cantonese_context") and #code >= 8
  local preview = ordinary and follow.enabled(ctx)
  local function show(cand)
    local pair = preview and follow.next[cand.text]
    if pair and cand.start == 0 and cand._end == #code then
      cand = ShadowCandidate(cand, cand.type, cand.text,
        (cand.comment or "") .. " F6→" .. pair[1], false)
    end
    yield(cand)
  end

  -- Keep the first result. Preserve Phase 2 when both shortcuts apply.
  local emit = yield
  if suggestion or short or preview or contextual or (ordinary and ctx:get_option("cantonese_sentence")) then
    emit = function(first)
      emit = yield
      local text = contextual and collocation(code, first)
          or ordinary and not preferred and sentence.suggest(ctx, code, first)
      if text then show(Candidate("cantonese_sentence", 0, #code, text, " 粵句")) end
      show(first)
      if first.start ~= 0 then return end
      if suggestion and suggestion ~= first.text then
        show(Candidate("completion", 0, #code, suggestion, " ↦ " .. remainder))
      end
      if short and short ~= first.text and short ~= suggestion then
        show(Candidate("completion", 0, #code, short, " 簡"))
      end
    end
  end
  local pending = {}
  -- Restore the original context ranking if the learned text is absent.
  local function flush()
    if wanted then
      for i, item in ipairs(pending) do
        if item.text == wanted then emit(table.remove(pending, i)); break end
      end
    end
    for _, item in ipairs(pending) do emit(item) end
    pending, wanted, preferred = {}, nil, nil
  end
  for cand in input:iter() do
    if not (wanted or preferred) then
      emit(cand)
    elseif cand.start ~= 0 or cand._end ~= #code
        or (cand.type == "user_phrase" and utf8.len(cand.text) ~= 1)
        or cand.type == "completion" or #pending >= 20 then
      flush()
      emit(cand)
    elseif (preferred and personal.matches(preferred, cand.text))
        or (not preferred and cand.text == wanted) then
      emit(cand)
      wanted = nil
      flush()
    else
      pending[#pending + 1] = cand
    end
  end
  flush()
end

return M
