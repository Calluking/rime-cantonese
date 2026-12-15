-- A preview is passive. Only a deliberate F6 immediately after a commit
-- can accept one. Never keep a placeholder in the application's preedit.
local M = {}
M.next = {
  ["返"] = {"屋企","ukkei"}, ["打"] = {"電話","dinwaa"},
  ["睇"] = {"電視","dinsi"}, ["影"] = {"相","soeng"},
  ["男"] = {"朋友","pangjau"}, ["女"] = {"朋友","pangjau"},
  ["食"] = {"飯","faan"}, ["飲"] = {"水","seoi"},
  ["搭"] = {"車","ce"}, ["收"] = {"工","gung"},
  ["開"] = {"會","wui"}, ["放"] = {"假","gaa"},
  ["早啲"] = {"休息","jausik"}, ["唔該"] = {"晒","saai"},
  ["多謝"] = {"晒","saai"}, ["聽日"] = {"見","gin"},
  ["新年"] = {"快樂","faailok"}, ["一路"] = {"順風","seonfung"},
  ["得閒"] = {"飲茶","jamcaa"}, ["好耐"] = {"冇見","mougin"},
  ["生日"] = {"快樂","faailok"}, ["恭喜"] = {"發財","faatcoi"},
  ["小心"] = {"啲","di"}, ["再"] = {"見","gin"},
  ["早"] = {"晨","san"}, ["落"] = {"雨","jyu"},
  ["今日"] = {"天氣","tinhei"}, ["我哋"] = {"一齊","jatcai"},
  ["一齊"] = {"去","heoi"}, ["輸入"] = {"法","faat"},
  ["香港"] = {"人","jan"}, ["有冇"] = {"時間","sigaan"},
}

function M.enabled(ctx)
  return not (ctx:get_option("ascii_mode") or ctx:get_option("no_cantonese_context")
    or ctx:get_option("no_cantonese_completion") or ctx:get_option("no_cantonese_next"))
end

function M.init(env)
  local ctx = env.engine.context
  env.commit = ctx.commit_notifier:connect(function(c)
    env.armed = nil
    if not env.accepting and M.enabled(c) then
      local word = c:get_commit_text()
      local selected = c:get_selected_candidate()
      if M.next[word] and selected and (selected.comment or ""):find("F6→", 1, true) then
        env.armed = word
        env.at = os.time()
      end
    end
  end)
  env.option = ctx.option_update_notifier:connect(function()
    env.armed = nil
  end)
end

function M.fini(env)
  env.commit:disconnect()
  env.option:disconnect()
end

function M.func(key, env)
  if key:release() or not env.armed then return 2 end
  local word = env.armed
  env.armed = nil
  local ctx = env.engine.context
  local age = os.time() - env.at
  if key:repr() ~= "F6" or ctx:is_composing() or age < 0 or age >= 5
      or not M.enabled(ctx) or ctx.commit_history:latest_text() ~= word then return 2 end

  -- Route the explicit choice through Rime's normal conversion and history.
  env.accepting = true
  local pair = M.next[word]
  ctx:set_property("cantonese_next_request", word)
  ctx:push_input(pair[2])
  local cand = ctx:get_selected_candidate()
  ctx:set_property("cantonese_next_request", "")
  if cand and cand:get_genuine().type == "cantonese_next" then
    ctx:commit()
  else
    ctx:clear()
  end
  env.accepting = false
  return 1
end

return M
