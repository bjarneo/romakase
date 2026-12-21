function love.conf(t)
  t.identity = "romakase-chicken"
  t.version = "11.5"
  t.window.title = "Lava Chicken"
  t.window.width = 1280
  t.window.height = 720
  t.window.resizable = true
  t.window.fullscreen = true
  t.window.fullscreentype = "desktop"
  t.window.vsync = 1
  t.modules.physics = true
  t.modules.joystick = true
  t.modules.audio = true
  t.modules.sound = true
  t.modules.touch = false
  t.modules.video = false
end
