-- Compose initials from short, reusable Cantonese expressions.
-- Only offer a complete word or phrase. Never replace the native first choice.
local options = {}
local function combine(starts, endings)
  for a, left in pairs(starts) do
    for b, right in pairs(endings) do
      local code = a .. b
      if #code >= 3 and not options[code] then options[code] = left .. right end
    end
  end
end

local activities = {
  fuk="返屋企", fg="返工", fs="放鬆", ddw="打電話", tds="睇電視",
  th="睇戲", sf="食飯", df="搭飛機", ddt="搭地鐵", dbs="搭巴士",
  js="飲水", jc="飲茶", kg="傾偈", tg="聽歌", hs="行山",
  dg="打機", db="打波", ms="買餸",
  hw="開會", hk="學琴", wg="搵工", sj="食嘢",
  ds="讀書", bj="幫人", cf="出發", zj="做嘢",
}

combine({ns="我想", nj="我要", nd="我哋", jc="一齊", hj="可以",
         nh="我去", jg="而家", ms="唔想", ndjc="我哋一齊",
         z="再", gs="幾時", gd="幾點", gm="今晚", tj="聽日",
         tjj="聽日要", bn="幫我", ds="打算"}, activities)

local dates = {gj="今日", tj="聽日", gm="今晚", tz="聽朝", jg="而家",
               hc="下次", cj="尋日", sz="上晝", hz="下晝"}
combine({nd="我哋",kd="佢哋",n="你",k="佢"}, dates)
combine(dates, {zg="再見",g="見",z="早",dmdh="得唔得閒",
                hj="可以",h="去",mj="冇嘢",hd="好凍",jmsg="有冇時間"})
combine({n="你",k="佢",nd="我哋"}, {sms="識唔識",hmh="好唔好",
      jm="有冇",hd="喺度",s="想",dmd="得唔得",gs="幾時",ms="唔識"})
combine({jm="有冇",njm="你有冇",m="冇",j="有"},
        {sg="時間",mt="問題",hc="興趣",bf="辦法",jh="影響",ss="消息"})
combine({n="我",k="佢",nd="我哋"}, {mzd="唔知道", ddt="搭地鐵",dbs="搭巴士",
      zg="做緊",zj="鍾意",j="要",m="唔",ms="唔想",mf="麻煩"})
combine({[""]=""},activities)

-- Short conversational forms and one alternate spelling for 我哋今日.
for key, text in pairs({
  nsf="我想返", nsj="我想要", nddj="我哋等陣",
  ngdj="我哋今日", ngdgj="我哋今日", ndjc="我哋一齊",
  ndjch="我哋一齊去", nsm="我想問", nsg="我想講", mhjs="唔好意思",
  mmt="冇問題", mgs="唔該晒", nszfm="你食咗飯未", dzs="多謝晒",
  dmdh="得唔得閒", hlmg="好耐冇見",
  mzw="唔知喎",
}) do options[key] = text end
return options
