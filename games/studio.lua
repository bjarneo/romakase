-- Shared LÖVE renderer, controls, synthesizer and per-game progress.
local M={}
local g=love.graphics
local floor=math.floor
local canvas,font,scene,sceneId
local colors={}
function M.palette(values)
 for i,n in ipairs(values) do
  if not colors[i-1] or colors[i-1][4]~=n then
   colors[i-1]={floor(n/65536)/255,floor(n/256)%256/255,n%256/255,n}
  end
 end
end
M.palette({0x111028,0x813b88,0xf44b68,0xff925c,0xffdf80,0x9cde66,0x369777,0x186075,
 0x243c91,0x5368cf,0x43a2ed,0x65efed,0xfff5db,0xabc2de,0x64658e,0x322d53})
local function ink(c)
 local rgb=colors[c]
 g.setColor(rgb[1],rgb[2],rgb[3])
end
function M.background(id)
 if sceneId~=id then
  scene=g.newImage('scene-'..id..'.png')
  sceneId=id
 end
 g.setColor(1,1,1)
 g.draw(scene,0,0,0,.5,.5)
end
function M.rect(x,y,w,h,c)
 ink(c);g.rectangle('fill',floor(x),floor(y),floor(w),floor(h))
end
function M.pixel(x,y,c) M.rect(x,y,1,1,c) end
function M.border(x,y,w,h,c)
 ink(c);g.rectangle('line',floor(x)+.5,floor(y)+.5,w-1,h-1)
end
function M.line(x,y,u,v,c)
 ink(c);g.line(floor(x)+.5,floor(y)+.5,floor(u)+.5,floor(v)+.5)
end
function M.triangle(x,y,u,v,a,b,c)
 ink(c);g.polygon('fill',x,y,u,v,a,b)
end
function M.disc(x,y,r,c) ink(c);g.circle('fill',x,y,r+.5) end
function M.ring(x,y,r,c) ink(c);g.circle('line',x,y,r) end
function M.clip(x,y,w,h)
 if x then g.setScissor(2*x,2*y,2*w,2*h) else g.setScissor() end
end
function M.text(s,x,y,c,fixed,size,small)
 s=tostring(s):upper()
 local scale=(size or 1)*(small and .75 or 1)
 local width=font:getWidth(s)*scale
 if width>226 then scale=scale*226/width;width=226 end
 if y<0 then return width end
 ink(c)
 g.print(s,floor(x*2)/2,y-1,0,scale)
 return width
end

local progress,dirty={},false
for key,value in (love.filesystem.read('progress.txt') or ''):gmatch('(%d+)=(%d+)') do
 progress[tonumber(key)]=tonumber(value)
end
function M.save(key,value)
 if value~=nil then progress[key]=value;dirty=true end
 return progress[key] or 0
end
local function flush()
 if not dirty then return end
 local rows={}
 for k,v in pairs(progress) do rows[#rows+1]=k..'='..floor(v) end
 if love.filesystem.write('progress.txt',table.concat(rows,'\n')) then dirty=false end
end

local keys={'up','down','left','right','z','x','s','p','i','k','j','l','n','m','h','u'}
local buttons={'dpup','dpdown','dpleft','dpright','a','b','x','y'}
local held={}
function M.down(id) return (held[id] or 0)>0 end
function M.pressed(id,delay,rate)
 local n=held[id] or 0
 return n==1 or (delay and n>delay and (n-delay-1)%rate==0) or false
end
local function controls()
 local pads={}
 for _,pad in ipairs(love.joystick.getJoysticks()) do
  if pad:isGamepad() then pads[#pads+1]=pad end
 end
 local key=love.keyboard.isDown
 local first=pads[1]
 if key('escape') or key('rshift') and key('return') or
    first and first:isGamepadDown('back') and first:isGamepadDown('start') then
  love.event.quit();return
 end
 for id=0,15 do
  local b=id%8
  local pad=pads[1+floor(id/8)]
  local on=key(keys[id+1]) or id==4 and key('space','return') or id==7 and key('a')
  if pad then
   on=on or pad:isGamepadDown(buttons[b+1]) or b==7 and pad:isGamepadDown('start')
   if b<4 then
    local axis=pad:getGamepadAxis(b<2 and 'lefty' or 'leftx')
    on=on or axis*(b%2==0 and -1 or 1)>.45
   end
  end
  held[id]=on and ((held[id] or 0)+1) or 0
 end
end

local samples,voices={},{}
local pitch={C=0,D=2,E=4,F=5,G=7,A=9,B=11}
local function synth(id)
 local data=love.sound.newSoundData(11025,22050,16,1)
 local phase=0
 for i=0,11024 do
  local t=i/22050
  local slide=id==2 and -7 or id==3 and 3 or id==4 and -3 or 0
  phase=phase+2*math.pi*261.626*2^(slide*t)/22050
  local v=math.sin(phase)+.26*math.sin(phase*(2+id%3))
  if id==2 or id==8 or id==9 then v=v*.5+love.math.random()-.5 end
  local env=math.min(1,t*400)*math.exp(-t*(id>=10 and 8 or 15))*(1-t*2)
  data:setSample(i,v*.48*env)
 end
 return love.audio.newSource(data,'static')
end
function M.stop(channel)
 if voices[channel] then voices[channel].source:stop();voices[channel]=nil end
end
function M.sound(id,note,duration,channel,volume)
 if type(note)=='string' then note=pitch[note:sub(1,1)]+12*tonumber(note:sub(-1)) end
 samples[id]=samples[id] or synth(id)
 M.stop(channel)
 local source=samples[id]:clone()
 source:setPitch(2^((note-48)/12));source:setVolume((volume or 10)/20)
 source:play();voices[channel]={source=source,left=duration}
end

function M.start(frame)
 local accumulator,elapsed=0,0
 function love.load()
  g.setDefaultFilter('nearest','nearest')
  g.setLineStyle('rough')
  canvas=g.newCanvas(480,272)
  font=g.newImageFont('pixel.png',"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? .,'%><()@")
  g.setFont(font)
  love.mouse.setVisible(false)
  love.update(1/60) -- The window opens with the first picture, not with an empty one.
 end
 function love.update(dt)
  accumulator=math.min(accumulator+dt,5/60)
  while accumulator>=1/60 do
   accumulator=accumulator-1/60
   controls()
   for channel,v in pairs(voices) do
    v.left=v.left-1
    if v.left<=0 then M.stop(channel) end
   end
   g.push('all');g.setCanvas(canvas);g.clear(0,0,0);g.scale(2)
   frame()
   g.pop()
   elapsed=elapsed+1
   if elapsed%30==0 then flush() end
  end
 end
 function love.draw()
  local w,h=g.getDimensions()
  local scale=math.min(w/480,h/272)
  g.setColor(1,1,1)
  g.draw(canvas,floor((w-480*scale)/2),floor((h-272*scale)/2),0,scale)
 end
 love.quit=flush
end
return M
