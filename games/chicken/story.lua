local audio = require('audio')
local story = {}

-- Each page names the speaker, two lines and the action on the stage.
local chapters = {
  {
    name = 'THE FAIRGROUNDS', width = 1830,
    pages = {
      {'RIFF', 'BEFORE MY LITTLE SISTER HATCHED, I USED TO TAP', 'TWICE ON HER SHELL. PIP ALWAYS TAPPED BACK THREE TIMES.', 'egg', 'knock'},
      {'RIFF', 'TONIGHT WAS HER FIRST DRUM SOLO AT THE FAIR.', 'I GOT EXCITED AND PLAYED MY GUITAR RIGHT OVER IT.', 'fair'},
      {'THE MAYOR', 'THAT IS THE LAST NOTE ANYONE PLAYS IN MY TOWN!', 'BRASS, LOCK UP THE BAND.', 'brass'},
      {'RIFF', 'I HID IN A CIDER BARREL. WHEN I CRAWLED OUT,', 'PIP WAS GONE. ALL I FOUND WAS ONE DRUMSTICK.', 'alone'},
      {'RIFF', 'NO MORE HIDING. MY BAND NEEDS ME.', 'DASH THROUGH THREE CAGES. THEN REACH THE GOLD COOP.', 'cage'},
    },
    targets = {{350,192,'dash'}, {865,138,'dash'}, {1530,192,'dash'}},
    ledges = {{505,135,110}, {785,138,160}, {1170,121,122}},
    towers = {{210,2,3}, {660,3,3,true}, {1070,3,4,true}, {1370,2,3}, {1630,3,4,true}},
    props = {{'milk',130}, {'milk',146}, {'tire',455}, {'crate',566,135}, {'farmer',1003}, {'barrel',1220,121}, {'hay',1320}},
    gears = {{1250,181,0}},
  },
  {
    name = 'SIREN HILL', width = 2080,
    pages = {
      {'BEAN', 'PIP KICKED OUR CAGES OFF THE TRUCK. SHE WENT BACK', 'FOR HER DRUMS. BRASS SCOOPED HER UP, DRUMS AND ALL.', 'bean'},
      {'RIFF', 'I TAPPED TWICE ON A PIPE. SOMETHING ANSWERED,', 'BUT THOSE CURFEW SIRENS DROWNED IT OUT.', 'alone', 'call'},
      {'BEAN', 'JUMP ABOVE EACH SIREN AND PRESS DOWN TO SLAM.', 'TAP JUMP IN THE AIR TO FLAP. AVOID THE GEARS.', 'siren'},
    },
    targets = {{420,138,'slam'}, {1030,98,'slam'}, {1750,136,'slam'}},
    ledges = {{340,138,160},{700,140,120},{915,98,190},{1300,135,140},{1660,136,180}},
    towers = {{195,3,4,true},{575,2,4},{865,2,3,true},{1195,3,5,true},{1500,4,4,true},{1900,2,4}},
    props = {{'tire',277},{'barrel',750,140},{'glass',1170},{'glass',1150},{'farmer',1340,135},{'tire',1605},{'milk',1820,136}},
    gears = {{545,180,0},{850,154,27},{1135,177,0},{1455,145,32},{1860,178,0}},
  },
  {
    name = 'THE NIGHT MILL', width = 2320,
    pages = {
      {'RIFF', 'THREE TAPS! I KNOW THAT BEAT.', 'IT CAME FROM INSIDE THE MILL.', 'alone', 'reply'},
      {'PIP', 'RIFF! I CAN REACH THE CONTROLS FROM IN HERE.', 'CUT THE POWER AND I CAN OPEN THE HATCH.', 'trapped'},
      {'RIFF', 'TWO MORE CAGES AND TWO SIRENS ON THE POWER LINE.', 'DASH THE CAGES. SLAM THE SIRENS. THEN FIND THE COOP.', 'cage'},
    },
    targets = {{390,192,'dash'}, {900,112,'slam'}, {1435,132,'dash'}, {2030,96,'slam'}},
    ledges = {{535,138,124},{813,112,162},{1080,138,124},{1360,132,160},{1680,144,120},{1950,96,160}},
    towers = {{190,3,4,true},{715,3,4,true},{1025,2,3},{1265,3,5,true},{1600,3,5,true},{1850,3,4,true},{2160,2,3,true}},
    props = {{'glass',296},{'glass',316},{'tire',480},{'barrel',600,138},{'farmer',1110,138},{'glass',1340},{'milk',1500,132},{'barrel',1710,144},{'barrel',1750,144},{'tire',1810}},
    gears = {{334,115,35},{574,180,0},{794,145,31},{1000,165,16},{1220,146,33},{1525,169,12},{1665,125,34},{1920,180,0},{2135,133,39}},
  },
  {
    name = 'THE LAST LOCK', width = 400,
    pages = {
      {'PIP', 'I FOUND A WAY TO OPEN THE LOCKS ON BRASS.', 'YOU HAVE TO WAIT FOR MY BEAT THIS TIME.', 'trapped'},
      {'RIFF', 'I OWE YOU A SOLO, KID. YOU LEAD.', 'I WILL FOLLOW.', 'alone'},
      {'PIP', 'JUMP THE LOW WAVES. STAY BELOW THE HIGH ONES.', 'AFTER THREE TAPS, DASH INTO THE OPEN HATCH!', 'brass', 'reply'},
    },
  },
  {
    name = 'ONE MORE SONG',
    pages = {
      {'THE MAYOR', 'I DEMAND SILENCE!', 'PUT THAT GUITAR DOWN THIS INSTANT!', 'mayor'},
      {'RIFF', 'FOR ONCE I DID. I HANDED PIP HER MISSING STICK.', 'SHE TURNED TWO EMPTY CIDER BARRELS UPSIDE DOWN.', 'fair'},
      {'PIP', 'THIS IS THE PART YOU MISSED.', 'READY?', 'solo', 'solo'},
      {'RIFF', 'SHE FINISHED WITH THREE LITTLE TAPS.', 'THE WHOLE VALLEY TAPPED BACK TWICE.', 'fair', 'home'},
      {'BEAN', 'BY SUNRISE, THE MAYOR HAD TORN DOWN THE MUSIC BAN.', 'PIP KEPT THE SIGN. IT MAKES A GREAT CYMBAL.', 'bean'},
    },
  },
}

function story.new(index)
  local level = chapters[index]
  local run = {index=index, level=level, page=1, time=0, health=3, immune=0,
    targets={}, gears={}, cleared=0, waves={}, taps=0, locks=3, phase='warn', timer=1.45, shot=1}
  for _, item in ipairs(level.targets or {}) do
    table.insert(run.targets, {x=item[1], y=item[2], action=item[3]})
  end
  for _, item in ipairs(level.gears or {}) do
    table.insert(run.gears, {x=item[1], y=item[2], base=item[2], travel=item[3]})
  end
  return run
end

function story.build(run, platform, tower, prop)
  local level = run.level
  for _, p in ipairs(level.ledges or {}) do platform(p[1],p[2],p[3],12,'ledge') end
  for _, p in ipairs(level.towers or {}) do tower(p[1],p[2],p[3],p[4]) end
  local sizes = {crate={17,17}, milk={10,14}, barrel={16,18}, hay={22,16},
    glass={10,30}, tire={22,22}, farmer={14,24}}
  for _, p in ipairs(level.props or {}) do
    local size = sizes[p[1]]
    prop(p[1],p[2],(p[3] or 192)-size[2]/2-1,size[1],size[2])
  end
end

local function damage(run, player)
  if run.immune > 0 then return end
  run.health = run.health-1
  run.immune = 1.6
  player.dash_t, player.slam = 0, false
  player.body:setLinearVelocity(-140,-175)
  audio.play('hurt',1)
end

-- Brass fires a longer pattern with each lock. Pip counts in the opening.
local patterns = {{180}, {180,120}, {180,120,180}}
local function brass(run, player, dt, dash, smash)
  local x,y = player.body:getPosition()
  if x > 295 then player.body:setX(295) end
  local pattern = patterns[4-run.locks]
  run.timer = run.timer-dt
  if run.phase == 'warn' then
    run.height = pattern[run.shot]
    if run.timer <= 0 then
      table.insert(run.waves, {x=319,y=run.height})
      audio.play('slam',.72)
      run.shot = run.shot+1
      if run.shot > #pattern then run.phase='count'; run.timer=1.45
      else run.timer=1.22; run.height=pattern[run.shot] end
    end
  elseif run.phase == 'count' and run.timer <= 0 then
    run.taps = run.taps+1
    audio.play('tap',1.2)
    if run.taps == 3 then run.phase='open'; run.timer=2.25 else run.timer=.32 end
  elseif run.phase == 'open' then
    if dash and x > 270 and y > 136 then
      run.locks=run.locks-1
      smash(317,155,'CRACK!')
      player.dash_t=0
      player.body:setLinearVelocity(-330,-210)
      run.phase='recover'; run.timer=1.05
    elseif run.timer <= 0 then run.phase='recover'; run.timer=.5 end
  elseif run.phase == 'recover' and run.timer <= 0 then
    if run.locks == 0 then return 'clear' end
    run.shot,run.taps,run.phase,run.timer=1,0,'warn',1.45
  end
  for i = #run.waves,1,-1 do
    local wave=run.waves[i]
    wave.x=wave.x-dt*242
    if math.abs(wave.x-x)<16 and math.abs(wave.y-y)<18 then damage(run,player) end
    if wave.x < -20 then table.remove(run.waves,i) end
  end
end

function story.update(run, player, dt, dash, slam, smash)
  run.time = run.time+dt
  run.immune = math.max(0,run.immune-dt)
  if run.index == 4 then return brass(run,player,dt,dash,smash) end
  local x,y = player.body:getPosition()
  for _, gear in ipairs(run.gears) do
    gear.y=gear.base+gear.travel*math.sin(run.time*2.4+gear.x)
    if (gear.x-x)^2+(gear.y-y)^2 < 18^2 then damage(run,player) end
  end
  if run.health == 0 then return end
  for _, obj in ipairs(run.targets) do
    if not obj.done and math.abs(x-obj.x)<30 and y<=obj.y and y>obj.y-44 then
      if (obj.action=='dash' and dash) or (obj.action=='slam' and slam) then
        obj.done = true
        obj.freed = run.time
        run.cleared = run.cleared+1
        smash(obj.x,obj.y-18, obj.action=='dash' and 'FREE!' or 'QUIET!')
        if slam then
          player.slam=false
          player.body:setLinearVelocity(0,-175)
        end
      end
    end
  end
  if run.cleared==#run.targets and x>=run.level.width-84 then return 'clear' end
end

return story
