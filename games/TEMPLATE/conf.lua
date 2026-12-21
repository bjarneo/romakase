function love.conf(t)
 t.identity='romakase-'..love.filesystem.getSource():gsub('/+$',''):match('[^/]+$'):gsub('%.love$','')
 t.version='11.5'
 t.window.fullscreen=true
 t.window.fullscreentype='desktop'
end
