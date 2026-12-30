"""Eyes, mouths and cheeks. All animals, clouds and winds share them, and the game moves them. An eye is 10 units large."""
from kit import *


def sheets():
    s = Sheet("faces", (-40, -40, 80, 80), 1.3)
    s.part("eye", dot(0, 0, 10, 11.4, "#ffffff", INK, 3.4))
    s.part("pupil", dot(0, 0, 6.6, 7.6, INK) + dot(2.2, -3, 2.6, 2.9) + dot(-2.4, 3, 1.3))
    s.part("shut", line("M-10,-2 Q0,8.5 10,-2", INK, 4.6))
    s.part("glad", line("M-10,4 Q0,-9.5 10,4", INK, 4.6))
    s.part("lid", path("M-11.4,0 A11.4,12.6 0 0 1 11.4,0 Z", "#ffffff", INK, 3))
    s.part("brow", line("M-8,2.6 Q0,-3 8,-1", INK, 4.2))
    s.part("smile", line("M-9,-2 Q0,8.5 9,-2", INK, 4))
    s.part("sad", line("M-8,4 Q0,-5.5 8,4", INK, 4))
    s.part("flat", line("M-6,0 Q0,2.4 6,0", INK, 4))
    s.part("laugh", path("M-13,-5 Q0,-1.5 13,-5 C14,14 -14,14 -13,-5 Z", "#7a2140", INK, 3.6) + dot(0, 6.4, 7, 3.4, "#ff7b8a"))
    s.part("oh", path(ell(0, 0, 5, 6.4), "#7a2140", INK, 3.4))
    s.part("cheek", dot(0, 0, 8, 5.4, "#ff6b86", more='opacity=".5"'))
    s.part("tear", path("M0,-9 C5,-1 6,2 6,4.4 A6,6 0 0 1 -6,4.4 C-6,2 -5,-1 0,-9 Z", "#8fd4ff", "#2f62b8", 2.4) + shine(-2, 3, 1.4, 2.6, 0, .9))
    return [s]
