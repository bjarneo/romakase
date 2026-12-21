-- Catch the falling stars. Each catch speeds up the next star.
local x,y,target,score=100,0,100,0
local key=love.keyboard.isDown

function love.update(dt)
 local pad=love.joystick.getJoysticks()[1]
 local function button(name) return pad and pad:isGamepad() and pad:isGamepadDown(name) end
 if key('escape') or key('rshift') and key('return') or button('back') and button('start') then
  love.event.quit();return
 end
 if key('left') or button('dpleft') then x=math.max(0,x-160*dt) end
 if key('right') or button('dpright') then x=math.min(220,x+160*dt) end
 y=y+math.min(160,45+score*5)*math.min(dt,.05)
 if y>=119 then
  score=target>=x-3 and target<=x+23 and score+1 or 0
  target,y=love.math.random(4,236),0
 end
end

function love.draw()
 local g=love.graphics
 local w,h=g.getDimensions()
 local scale=math.min(w/240,h/136)
 g.clear(.07,.08,.16)
 g.translate((w-240*scale)/2,(h-136*scale)/2);g.scale(scale)
 g.setColor(.5,1,.9);g.rectangle('fill',x,122,20,4)
 g.setColor(1,.8,.3);g.circle('fill',target,y,3)
 g.print('Stars: '..score,6,4)
end
