-- The picture of a gate: 12 frames of turning light, a glow in the dark and sparks that rise.
local V={}
local sin,floor,min,max,random=math.sin,math.floor,math.min,math.max,math.random
function V.game(G)
  local R=require 'more.runes.core'
  local frames,q,ids
  local light={110,160,255,0}
  local pictures
  local function glow(scene,ox,oy)
    local q=R.gate
    if not q then return end
    local S=pictures
    for i=1,2 do local e=q[i] if e.seen then
      local x,y=(e.x-e.y)*16+ox,(e.x+e.y)*8-e.z+oy
      local k=e.k*(.85+.15*sin(G.time*5+i))
      S.sprite(ids.halo,x,y-26,90,140,255,floor(96*k),false,3.1)
      S.sprite(ids.halo,x,y-26,190,215,255,floor(34*k),false,1.5)
      S.sprite(ids.halo,x,y,90,140,255,floor(80*k),false,1.9)
    end end
  end
  G.on('scene',function(scene,draw)
    q=R.gate
    if not q then return end
    if not frames then
      pictures=require 'render'
      ids=pictures.sprites
      frames={} for i=0,11 do frames[i]=ids['rune_gate_'..i] end
    end
    local any=false
    for i=1,2 do
      local e=q[i]
      e.seen=draw.visible(e)
      if e.seen then
        any=true
        -- It grows out of the ground and falls together at the end.
        local k=min(1,q.t/.45,max(.05,q.left/.45))
        e.k=k
        local p=draw.temp()
        p.x,p.y,p.z,p.sprite,p.scale,p.tint=e.x,e.y,e.z,frames[floor(G.time*11+i*5)%12],k<1 and k or nil,nil
        draw.push(p)
        light[4]=floor(92*k+4*sin(G.time*6))
        draw.lamp(e.x,e.y,e.z+22,light)
        if random()<.35 then G.burst(e.x+random()*.8-.4,e.y+random()*.8-.4,e.z+4+random()*30,1,150,190,255,.5) end
      end
    end
    if any then scene.glows[#scene.glows+1]=glow end
  end)
end
return V
