-- Opt-in, bounded preferences. Never serialize the source words or spellings.
local M = {}
local path, entries
local week = 7 * 86400
local limit = 256

-- Fingerprints reduce incidentally visible text. They are not encryption.
local function fingerprint(text)
  local a, b = 5381, 17
  for i = 1, #text do
    local c = text:byte(i)
    a = (a * 33 + c) % 2147483647
    b = (b * 131 + c) % 2147483629
  end
  return string.format("%08x%08x", a, b)
end

local function strength(row, now)
  return row.count - math.floor(math.max(0, now - row.at) / week)
end

local function load()
  local file = io.open(path, "r") or io.open(path .. ".bak", "r")
  if not file then return end
  local now = os.time()
  for i = 1, limit do
    local line = file:read("*l")
    if not line then break end
    local key, value, count, at = line:match("^(%x+) (%x+) ([123]) (%d+)$")
    if key and #key == 16 and #value == 16 and tonumber(at) <= now then
      entries[key] = {value=value, count=tonumber(count), at=tonumber(at)}
    end
  end
  file:close()
end

local function save()
  local tmp, backup = path .. ".tmp", path .. ".bak"
  local file = io.open(tmp, "w")
  if not file then return end
  local ok = true
  for key, row in pairs(entries) do
    if not file:write(key," ",row.value," ",row.count," ",row.at,"\n") then
      ok = false
      break
    end
  end
  if not file:close() or not ok then os.remove(tmp); return end
  os.remove(backup)
  os.rename(path, backup)
  if os.rename(tmp, path) then os.remove(backup)
  else os.rename(backup, path) end
end

local function association(ctx, prior, code)
  if not prior or #prior > 12 or #code < 2 or #code > 24
      or not ctx:get_option("cantonese_personal") or ctx:get_option("ascii_mode")
      or ctx:get_option("no_cantonese_context") or ctx.caret_pos ~= #code
      or not code:match("^[a-z]+$") or code:find("[xvq]") or code:match("^r") then
    return
  end
  local dir = rime_api.get_user_data_dir()
  if not dir or dir == "" then return end
  local current = dir .. "/cantonese-preferences-v1.txt"
  if current ~= path then
    path, entries = current, {}
    pcall(load)
  end
  return fingerprint(prior .. ":" .. code)
end

function M.preferred(ctx, prior, code)
  local key = association(ctx, prior, code)
  local row = key and entries[key]
  if row and strength(row, os.time()) >= 2 then return row.value end
end

function M.matches(value, text)
  return fingerprint(text) == value
end

function M.confirm(ctx, prior, text)
  if not prior or #text > 12 or not ctx:get_option("cantonese_personal") then return end
  local code = ctx.input
  local key = association(ctx, prior, code)
  if not key then return end
  local cand = ctx:get_selected_candidate()
  if not cand or cand.start ~= 0 or cand._end ~= #code or cand.text ~= text then return end
  local kind = cand:get_genuine().type
  if kind == "completion" or kind == "cantonese_next" then return end
  local now, value = os.time(), fingerprint(text)
  local n, oldest = 0, nil
  for id, row in pairs(entries) do
    if strength(row, now) <= 0 then
      entries[id] = nil
    else
      n = n + 1
      if not oldest or row.at < entries[oldest].at then oldest = id end
    end
  end
  local old = entries[key]
  if not old and n >= limit then entries[oldest] = nil end
  local count = old and old.value == value and strength(old, now) or 0
  entries[key] = {value=value, count=math.min(3, count + 1), at=now}
  pcall(save)
end

return M
