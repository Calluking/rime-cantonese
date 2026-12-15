-- Keep the stroke dictionary's canonical n. Never remap ordinary Jyutping d.
return function(key, env)
  local ctx = env.engine.context
  if key:repr() == "d" and ctx.input:match("^x[hspnz]*$")
      and ctx.caret_pos == #ctx.input then
    ctx:push_input("n")
    return 1  -- kAccepted
  end
  return 2  -- kNoop
end
