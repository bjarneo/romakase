-- The music of the realm. Each piece is our own, and it stands here as notes that a person can read and change.
-- scripts/check-thornkeep-music.lua finds a bar with a wrong length, a note outside an instrument and a false chord, and it writes WAV files.
--
-- A piece has these fields:
--   key    the tonic and the mode: maj min dor phr lyd mix. '^c' after it raises a note for the whole piece, and '_b' lowers one.
--   bar    the steps of one bar. A step is an eighth note. beat is the steps of one beat, 2 without the field, and bpm the beats of a minute.
--   parts  the players. The first field is the instrument of instruments.lua. vol is the strength, pan the place from -1 to 1, room the share
--          of the echo, and up moves the part in half tones. A part plays the notes of a section that has a voice of its name. Without
--          such a voice, it follows the chords with one of these rows. A bar line starts a row for the next bar.
--            pick   a digit is a tone of the chord, counted from the note low upwards, x and X strum it, - holds a note and . is a rest
--            walk   the bass: 1 is the lowest tone of the chord, 3, 5 and 7 are its tones, 8 is the octave, and a leads to the next chord
--            hold   the number of voices that sing the chords between the notes low and high
--            beat   the drums: D d deep, T t light, K k H h B b kettle drums, R r the rim, J j small bells, S s a rattle
--          A part with fierce=true plays only in the last phase of a lord.
--   form   the order of the sections. 'A*' plays the tune with more notes, 'A@.8' plays softer, 'A: lute bass' names the players, and
--          'A: -drum' leaves one out.
--   loop   true for a fight, which goes on until it is over. back names the section after the last one.
--   rest   the seconds of silence after the piece. hall is the time of the echo. slow is how many bars slow down at the end.
-- A section has the field chords with the chords of each bar, and one text for each voice. band.lua explains the letters of the notes.
local M={themes={}}
local T=M.themes
-- The town pieces. The number is the place of the town in the list of places.lua. Each other town has the piece town.
M.towns={[2]='town_hill',[3]='town_dusk',[4]='town_dusk',[5]='town_hill',[6]='town_green',[7]='town_sea',[8]='town_sea'}

-- The title: a horn call, an answer in a brighter key, and the call again.
T.title={loud=.6,key='D min',bar=6,bpm=88,rest=14,hall=2.2,breath=.02,
  parts={tune={'horn',vol=1,pan=-.15,room=.5},second={'whistle',vol=.8,pan=.3,room=.5},harp={'harp',vol=.53,pan=.35,room=.4,low=45,pick='1-3-5-|1-4-6-'},bass={'viol',vol=.8,pan=-.1,walk='1---5-'},pad={'strings',vol=.33,hold=3,low=53,high=72,room=.5},drum={'drum',vol=.45,room=.4,beat='D.....|D...d.'}},
  I={chords='Dm | C/D | Bb/D | Dm',harp={pick='135785|135785'}},
  A={chords='Dm | C | Bb | F | Gm | Dm | A | Dm',tune='D3 A A2 | G3 F E2 | D3 F B2 | A4 z2 | B3 A G2 | A3 G F2 | E3 D ^C2 | D6',
    second='z6 | z4 g2 | f4 d2 | c4 f2 | d4 g2 | f4 d2 | e4 e2 | d6'},
  B={chords='F | C | Dm | Bb | F/A | Gm | C | F | Gm | Dm | A | A',second='c3 A c2 | g3 e c2 | f3 e d2 | d4 cB | c3 A c2 | d3 c B2 | c3 B G2 | A6 | B3 A G2 | A3 F D2 | E3 F E2 | ^c4 e2',
    tune='A4 F2 | E4 G2 | F6 | F4 D2 | C6 | D4 G2 | E6 | F6 | D6 | D4 F2 | E6 | E4 z2'},
  E={chords='Bb | C | Dm | Dm',tune='B3 A F2 | G4 E2 | A6 | D6',second='f6 | e4 c2 | f6 | A6'},
  form={'I: harp pad','A: tune harp bass pad','A','B: -drum','A','E'}}

-- The capital: a slow dance for a square with lamps.
T.town={key='G maj',bar=8,bpm=94,rest=11,hall=1.2,
  parts={tune={'recorder',vol=.82,pan=-.2,room=.35},second={'fiddle',vol=.5,pan=.35,room=.35},lute={'lute',vol=.5,pan=.2,low=50,pick='1.3.5.3.|1.3.5.43'},bass={'viol',vol=.45,pan=-.1},drum={'drum',vol=.3,beat='D..tD.t.',room=.3},bells={'jingle',vol=.12,pan=.4,beat='....j...'}},
  A={chords='G | D/F# | Em | Bm | C | G/B | Am D | G',tune='d3 e d2 B2 | A3 B A2 F2 | G2 B2 ~e3 d | d4 B2 d2 | e3 f g2 e2 | d3 c B2 G2 | A2 c2 A2 F2 | G6 z2',
    second='B4 G4 | F4 D4 | E4 B4 | F4 F4 | G4 E4 | G4 D4 | C2 E2 D2 C2 | B,6 z2',bass='G,,4 B,,2 D,2 | F,,4 A,,2 D,2 | E,,4 G,,2 B,,2 | B,,4 F,,2 B,,2 | C,4 E,2 C,2 | B,,4 G,,2 B,,2 | A,,4 D,2 D,,2 | G,,6 z2'},
  B={chords='Em | C | G | D | Em | Am | D | G',tune='e2 g2 b3 a | g2 e2 c2 e2 | d3 e d2 B2 | A4 d2 c2 | B2 e2 g3 f | e2 c2 A2 c2 | d2 c2 A2 F2 | G6 z2',
    second='G4 G2 B2 | c4 G4 | B4 G4 | F6 A2 | G4 B4 | A4 E4 | F4 D4 | D6 z2',bass='E,,4 E,2 D,2 | C,4 E,2 C,2 | G,,4 B,,2 G,,2 | D,4 F,2 D,2 | E,4 B,,2 E,2 | A,,4 C,2 A,,2 | D,4 D,,4 | G,,6 z2'},
  C={chords='Em | Bm | C | G | Am | Em | C D | G',lute={pick='15343543'},second='e4 B2 G2 | d4 B2 F2 | c2 e2 g2 e2 | d6 B2 | c4 A2 c2 | B4 G2 E2 | E2 G2 F2 A2 | G6 z2',bass='E,4 G,2 E,2 | B,,4 D,2 B,,2 | C,4 E,2 C,2 | G,,4 B,,2 D,2 | A,,4 E,2 A,,2 | E,4 B,,2 E,,2 | C,4 D,4 | G,,6 z2'},
  form={'A: lute bass','A: tune lute bass','A*','B','B*','C: second lute bass','A','B'}}

-- A town of miners: a jig with a drone.
T.town_hill={key='D mix',bar=6,beat=3,bpm=104,rest=12,hall=1.1,
  parts={tune={'fiddle',vol=.72,pan=-.25,room=.3},second={'pipe',vol=.48,pan=.3,room=.35},lute={'lute',vol=.25,pan=.25,low=50,pick='x.xx.x|x.xx.4',wide=3},bass={'bass',vol=.34,walk='1..5..|1..5.a'},drum={'drum',vol=.2,beat='D.tD.t|D.tDtt',room=.25},bells={'jingle',vol=.09,pan=-.4,beat='j..j..'}},
  A={chords='D | C | D | Am | D | C | G | D',tune='d2f a2f | g2e c2e | d2f a2b | a3 e3 | d2f a2f | g2e c2e | d2B G2B | d3-d2z',
    second='A3 d3 | e3 c3 | A3 d3 | c3 c3 | A3 d3 | e3 c3 | B3 D3 | F3-F2z'},
  B={chords='D | G | D | C | D | G | C | D',tune='a2d a2f | b2g d2g | a2f d2f | e3 c2d | a2d a2f | b2g d2g | e2c G2c | d3-d2z',
    second='f3 d3 | g3 B3 | f3 d3 | G3 e3 | f3 d3 | g3 B3 | c3 E3 | F3-F2z'},
  C={chords='Am | G | Am | D | Am | G | Em | D',tune='c2e a2e | d2B G2B | c2e a2b | a2f d3 | c2e a2e | d2B G2B | G2B e2B | A3-A2z',second='A3 c3 | B3 G3 | A3 c3 | d3 A3 | A3 c3 | B3 G3 | E3 G3 | F3-F2z'},
  E={chords='C | D',tune='e2c G2c | d3-d2z',second='g3 e3 | f3-f2z'},
  form={'A: lute bass drum','A: tune lute bass drum','A','B','B*','C: -bells','C','A*','B','E'}}

-- A village under old trees: a soft dance in three.
T.town_green={key='F maj',bar=6,bpm=100,rest=13,hall=1.3,breath=.02,
  parts={tune={'whistle',vol=.72,pan=-.2,room=.4},second={'fiddle',vol=.46,pan=.3,room=.35},harp={'harp',vol=.33,pan=.25,low=48,pick='1-3-5-|1-4-3-'},bass={'viol',vol=.42,walk='1-----|1---5-'},pad={'strings',vol=.26,hold=2,low=57,high=70,room=.5}},
  A={chords='F | C/E | Dm | Bb | F/A | Gm | C | F',tune='c3 d c2 | G3 A G2 | F2 A2 d2 | f4 d2 | c3 d c2 | B2 G2 B2 | A2 G2 E2 | F6',
    second='A4 F2 | E6 | D4 F2 | B4 F2 | A4 F2 | G4 B,2 | C4 B,2 | A,6'},
  B={chords='Dm | Am | Bb | F | Gm | Dm | C | C',tune='a3 g f2 | e3 d c2 | d2 f2 d2 | c4 A2 | B3 c d2 | f3 e d2 | c2 e2 g2 | g4 z2',
    second='f4 d2 | c4 A2 | B4 F2 | F4 C2 | G4 B2 | A4 F2 | G4 E2 | E4 z2'},
  C={chords='Bb | F/A | Gm | Dm | Bb | F/A | Gm C | F',second='f3 e d2 | c4 A2 | B3 A G2 | A6 | d3 c B2 | A4 f2 | B2 G2 E2 | F6',harp={pick='135356|146564'}},
  form={'A: harp','A: tune harp bass','A: -pad','B','A*','C: second harp bass pad','B','A'}}

-- A harbour: a rolling song with a drone, for people who come and go.
T.town_sea={loud=1.42,key='A dor',bar=6,beat=3,bpm=88,rest=12,hall=1.1,
  parts={tune={'pipe',vol=.52,pan=-.2,room=.35},second={'fiddle',vol=.33,pan=.35,room=.35},lute={'lute',vol=.26,pan=.2,low=52,pick='1.34.3|1.35.3'},bass={'bass',vol=.28,walk='1..5..|1..3.a'},drum={'drum',vol=.18,beat='D..d.t'},shake={'shaker',vol=.06,pan=.45,beat='S.sS.s'}},
  A={chords='Am | G | Am | Em | Am | G | Em | Am',tune='A2B c2d | B2G D2G | A2B c2e | e3-e2z | a2g e2c | d2B G2B | G2A B2G | A3-A2z',
    second='E3 E3 | D3 G3 | E3 A3 | B3 G3 | c3 A3 | B3 D3 | E3 G3 | E3-E2z'},
  B={chords='C | G | D | Am | C | G | Em | Am',tune='g2e c2e | d2g b2g | a2f d2f | e3 c2A | g2e c2e | d2B G2A | B2d e2B | A3-A2z',
    second='e3 G3 | B3 d3 | f3 A3 | c3 A3 | e3 G3 | B3 D3 | G3 G3 | E3-E2z'},
  form={'A: lute bass shake','A: tune lute bass drum','A','B','A*','B: second lute bass drum shake','B','A'}}

-- A town at the edge of the dark or of the snow: a lute alone, and a viol that joins it.
T.town_dusk={key='E min',bar=8,bpm=76,rest=14,hall=1.6,breath=.025,loose=.02,
  parts={tune={'lute',vol=.86,pan=-.1,room=.35},second={'viol',vol=.4,pan=.25,room=.45},low={'lute',vol=.56,pan=.05,low=40,pick='1...3.4.|1...4.3.'},bass={'viol',vol=.4,pan=-.15,walk='1-------'},pad={'choir',vol=.27,hold=2,low=59,high=72,room=.7}},
  A={chords='Em | D | C | Bm | Em | G | Am B | Em',tune='B2 e2 g3 f | f2 d2 A4 | G2 c2 e3 d | d4 B2 F2 | G2 B2 e3 f | g2 d2 B2 d2 | c2 A2 ^d2 B2 | e6 z2',
    second='E,4 G,4 | F,4 D,4 | G,4 E,4 | F,4 D,4 | E,4 G,4 | D4 B,4 | C4 B,4 | G,6 z2'},
  B={chords='G | D | Am | Em | C | G | Am | B',tune='d3 e d2 B2 | A3 B A2 F2 | E2 A2 c3 B | B6 z2 | e3 f g2 e2 | d3 B G2 B2 | c2 e2 a2 e2 | ^d6 z2',
    second='B,4 G,4 | F,4 D,4 | C4 E4 | G,6 B,2 | C4 G,4 | B,4 D4 | E4 C4 | B,6 z2'},
  E={chords='Am | Em',tune='c2 A2 E2 A2 | [EGBe]8',second='C4 A,4 | B,8'},
  form={'A: tune low','A','B: tune low bass','B*','A*: tune low second bass pad','E'}}

-- An inn: a reel for the late hours.
T.tavern={key='D mix',bar=8,bpm=112,rest=9,hall=.8,loose=.018,
  parts={tune={'fiddle',vol=.68,pan=-.25,room=.22},second={'recorder',vol=.5,pan=.3,room=.25},lute={'lute',vol=.26,pan=.2,low=50,pick='x.x.x.xx|x.x.xx4.',wide=4,room=.2},bass={'bass',vol=.34,walk='1.5.1.5.|1.5.1.3a',room=.15},drum={'drum',vol=.24,beat='D.t.Dtt.|D.t.D.tt',room=.15},clap={'rim',vol=.2,pan=.45,beat='..R...R.'},bells={'jingle',vol=.09,pan=-.45,beat='j.j.j.j.'}},
  A={chords='D | C | D | C D | D | C | G | D',tune='d2fd Adfd | c2ec Gcec | d2fd Adfa | gecG A2d2 | d2fd Adfd | c2ec Gcec | B2dB g2fe | d2AF D2z2',
    second='a4 f4 | g4 e4 | a4 d4 | e4 f4 | a4 f4 | g4 e4 | d4 b4 | a6 z2'},
  B={chords='D | G | D | C | D | G | C | D',tune='a3f d2fa | b3g d2gb | a2fd Adfa | gece c2g2 | a3f d2fa | b3g d2gb | g2ec G2ce | d4 D2z2',
    second='f4 a4 | g4 b4 | f4 d4 | e4 g4 | f4 a4 | g4 d4 | e4 c4 | f6 z2'},
  C={chords='G | D | Am | G | C | G | Am | D',tune='b2ab g2d2 | a2ga f2d2 | e2ce A2ce | d2Bd G4 | e2ce g2e2 | d2Bd g2d2 | c2Ac e2c2 | d4 A2z2',second='d4 B4 | d4 A4 | c4 c4 | B6 z2 | g4 c4 | b4 B4 | a4 A4 | f6 z2'},
  form={'A: lute bass drum','A: tune lute bass drum','A','B','B*','C: tune lute bass clap','C','A*','B','B*'}}

-- The vale: green hills, a low whistle and a harp.
T.vale={key='D dor',bar=6,beat=3,bpm=62,rest=22,hall=1.8,breath=.03,
  parts={tune={'whistle',vol=.76,pan=-.2,room=.5},second={'fiddle',vol=.46,pan=.3,room=.45},harp={'harp',vol=.28,pan=.25,low=50,room=.4,pick='135653|135463'},bass={'viol',vol=.42,walk='1-----|1--5--'},pad={'strings',vol=.21,hold=3,low=55,high=72,room=.6}},
  I={chords='Dm | C | Dm | Am'},
  A={chords='Dm | C | Dm | Am | F | G | Am | Dm',tune='A2d f2e | e2c G2c | ~d2e f2g | a3 e3 | a2g f2c | d2e d2B | c2e A2c | d3-d2z',
    second='F3 A3 | G3 E3 | F3 A3 | c3 A3 | F3 A3 | G3 B3 | A3 E3 | F3-F2z'},
  B={chords='F | C | G | Am | F | C | Em | Dm',tune="c'3 a2f | g2a g2e | d2g b2a | a3 e2c | f2g a2f | e2f g2e | B2d e2B | d3-d2z",
    second='f3 c3 | e3 c3 | B3 d3 | c3 A3 | A3 c3 | G3 c3 | G3 G3 | A3-A2z'},
  C={chords='Dm | Bb | F | C | Dm | Bb | Gm | A',second='a2f d2A | f2d _B3 | c2A F2A | G3-G2z | a2f d2f | f2d _B2d | _B2A G2_B | A3-A2z',harp={pick='1-3-5-|1-4-3-'},tune=false},
  form={'I: harp bass','A: tune harp bass','A','B','A*','C: second harp bass pad','I: harp pad','B','A'}}

-- The hills: a horn from ridge to ridge over an open fifth.
T.hills={loud=.75,key='A mix',bar=8,bpm=80,rest=24,hall=2.4,breath=.02,
  parts={tune={'horn',vol=.92,pan=-.3,room=.65},second={'fiddle',vol=.76,pan=.25,room=.45},drone={'gurdy',vol=.32,pan=.05,hold=2,low=45,high=57,room=.4},harp={'psaltery',vol=.81,pan=.4,low=57,room=.5,pick='1.3.5.6.|1.3.6.5.'},bass={'bass',vol=.75,walk='1---5---|1---5-a-'},drum={'drum',vol=.46,beat='D...d.t.|D...d...',room=.4}},
  A={chords='A5 | G | D | A5 | A5 | G | Em | A5',tune='A,2E2 A4 | G3F D4 | F3E D2A,2 | E6z2 | A,2E2 A2c2 | B3A G2D2 | E3F G2E2 | A,6z2',
    second='z8 | z4 b4 | a4 f4 | e6z2 | z4 e4 | d4 B4 | B4 e4 | e6z2'},
  B={chords='A | D | A | G | D | A | G | A5',second='e3d c2A2 | d3e f2d2 | ~a3g e2c2 | d6B2 | f3e d2A2 | c3d e2c2 | B2d2 g2d2 | e6z2',
    tune='z8 | A,4 D4 | E8 | D6z2 | D4 F4 | E4 C4 | D4 B,4 | A,6z2'},
  C={chords='Em | D | A5 | A5 | Em | G | D | A5',second='g3f e2B2 | f3e d2A2 | e4 a4 | a6z2 | g3a b2g2 | d3e d2B2 | A2d2 f2d2 | e6z2',tune=false},
  form={'A: tune drone','A','B: second drone harp bass','B','C: -tune','A'}}

-- The fen: still water, a viol that asks and a low whistle that answers.
T.fen={loud=.8,key='E phr',bar=6,bpm=60,rest=26,hall=2.4,breath=.03,loose=.02,
  parts={tune={'viol',vol=.8,pan=-.2,room=.5},second={'whistle',vol=.8,pan=.35,room=.6},lute={'lute',vol=.91,pan=.2,low=52,room=.45,pick='1...3.|..4...'},drone={'men',vol=.3,hold=2,low=40,high=52,room=.6},pad={'choir',vol=.34,hold=2,low=57,high=69,room=.8}},
  A={chords='Em | F | Em | Dm | Em | F | Dm | Em',tune='B,3C B,2 | A,4 C2 | B,3A, G,2 | A,3F, D,2 | E,2G,2B,2 | C3D C2 | A,3F, D,2 | E,6',
    second='z6 | z2 c4 | B4 z2 | z2 A4 | G4 B2 | A4 z2 | z2 F4 | E6'},
  B={chords='Am | Em | F | G | Am | Em | F Dm | Em',second='c3B A2 | B3A G2 | A3G F2 | D4 G2 | c3d e2 | ~e3d B2 | c2A2F2 | E6',
    tune='A,4 C2 | B,4 G,2 | C4 A,2 | B,6 | A,4 C2 | B,4 G,2 | A,4 D,2 | E,6'},
  form={'A: tune drone','A','B: second lute drone','B','A: tune lute drone'}}

-- The frozen mountains: bells of ice, far voices and much air.
T.frost={loud=1.32,key='C lyd',bar=8,bpm=62,rest=24,hall=2.8,breath=.03,
  parts={tune={'recorder',vol=.6,pan=-.25,room=.7},second={'viol',vol=.32,pan=.2,room=.6},glass={'glass',vol=.47,pan=.35,low=72,room=.6,pick='1.3.5.4.|1.4.3.5.'},harp={'harp',vol=.42,pan=-.35,low=48,room=.5,pick='1---5---'},pad={'choir',vol=.17,hold=3,low=55,high=74,room=.8}},
  I={chords='C | D/C'},
  A={chords='C | D/C | C | Em | Am | D | Em | C',tune='g4 e2g2 | f6d2 | e4 g2c\'2 | b6z2 | c\'4 a2e2 | d4 f2a2 | g4 e2B2 | e6z2',
    second='C4 E4 | D6A,2 | G,4 C4 | B,6z2 | A,4 C4 | F4 D4 | B,4 G,4 | C6z2'},
  B={chords='Am | Em | D | G | Am | Em | Bm | C',tune='a4 c\'2b2 | b4 g2e2 | f4 a2f2 | d6z2 | c4 e2a2 | g4 e2B2 | d4 f2b2 | g6z2',
    second='E4 C4 | B,4 G,4 | A,4 D4 | B,6z2 | A,4 E4 | E4 G,4 | F,4 B,4 | C6z2'},
  E={chords='D/C | C'},
  form={'I: glass pad','A: tune glass pad','I: glass harp','B: tune harp pad','A','E: glass pad'}}

-- The Ash Wall: a low horn over a drone, and a drum that never hurries.
T.ash={loud=.75,key='D phr',bar=8,bpm=68,rest=20,hall=2,
  parts={tune={'horn',vol=.9,pan=-.2,room=.5},second={'pipe',vol=.77,pan=.3,room=.5},drone={'gurdy',vol=.37,hold=2,low=38,high=50,room=.35},drum={'kettle',vol=.75,beat='K...k.h.|K.....k.',room=.45},low={'strings',vol=.55,pan=.1,hold=2,low=50,high=64,room=.4}},
  A={chords='D5 | Eb | D5 | Cm | D5 | Eb | Cm | D5',tune='D3E D2A,2 | B,3C B,2G,2 | D3F A4 | G3F E2C2 | D3E D2A,2 | G3F E2B,2 | C3D E2C2 | D6z2',
    second='z8 | z4 e4 | d6z2 | z4 g4 | a4 f4 | g4 e4 | e4 c4 | d6z2'},
  B={chords='Gm | D5 | Eb | D5 | Gm | F | Eb | D5',second='g3a b2g2 | a3g f2d2 | ~g3f e2B2 | d6z2 | b3a g2d2 | c3d f2c2 | B3c e2g2 | a6z2',
    tune='D4 G4 | F4 D4 | E4 G4 | A6z2 | G4 D4 | F4 A,4 | B,4 E4 | D6z2'},
  form={'A: tune drone drum','A','B: second drone drum','B','A'}}

-- The Blight: two chords that do not belong together.
T.blight={loud=1.22,key='A min',bar=8,bpm=54,rest=24,hall=3,breath=.03,loose=.025,
  parts={tune={'psaltery',vol=.9,pan=-.25,room=.6},second={'viol',vol=.4,pan=.25,room=.6},pad={'choir',vol=.22,hold=3,low=52,high=69,room=.8},low={'men',vol=.34,hold=1,low=40,high=51,room=.6},drum={'kettle',vol=.55,beat='b.......|......b.',room=.6}},
  A={chords='Am | Eb | Am | Bdim | Am | F | E | Am',tune='e4 c2e2 | _e6_B2 | c4 A2E2 | F6z2 | A4 c2e2 | a4 f2c2 | ^G4 B2^G2 | A6z2',
    second='A,4 C4 | _B,6_E,2 | A,4 E,4 | D4 B,4 | C4 A,4 | F,4 A,4 | B,4 E,4 | C6z2'},
  B={chords='Fm | C | Ab | Em | Dm | Am | Bdim | E',tune='z4 _a4 | g6z2 | _e4 c2_A2 | B6z2 | z4 d4 | c4 A4 | B4 d2f2 | e6z2',second='_A,4 F,4 | G,4 E,4 | C4 _A,4 | G,4 B,4 | A,4 F,4 | E,4 C4 | D4 B,4 | ^G,6z2'},
  form={'A: tune pad','A','B','A: tune second pad low'}}

-- The Elder Weald: old trees that listen.
T.weald={key='A dor',bar=6,bpm=74,rest=24,hall=2.2,breath=.03,
  parts={tune={'whistle',vol=.66,pan=-.2,room=.6},second={'viol',vol=.38,pan=.25,room=.5},harp={'harp',vol=.33,pan=.35,low=45,room=.45,pick='1-3-5-|1-5-4-'},pad={'choir',vol=.18,hold=3,low=55,high=72,room=.8},bass={'viol',vol=.35,pan=-.1,walk='1-----'}},
  A={chords='Am | Em | G | D | Am | C | Em | Am',tune='E2A2B2 | B4 G2 | d3c B2 | A4 F2 | E2A2c2 | e3d c2 | B3A G2 | A6',
    second='C4 E2 | E4 B,2 | D4 G,2 | F4 D2 | C4 A,2 | G4 E2 | E4 B,2 | C6'},
  B={chords='C | G | Am | Em | D | G | Em | Am',tune='g3f e2 | d3e d2 | c3B A2 | B6 | f3e d2 | B3c d2 | e2B2G2 | A6',
    second='E4 G2 | B,4 D2 | A,4 E2 | G,6 | A,4 F2 | D4 B,2 | G,4 E2 | C6'},
  C={chords='Am | Am | Em | Em | F | F | E | E',second='A,3B, C2 | E6 | G3F E2 | B,6 | A,3B, C2 | =F4 A,2 | B,6 | E6',tune=false,harp={pick='1.....|3.....'}},
  form={'A: harp','A: tune harp bass','A','B','C: second pad harp','B: tune harp pad bass','A*'}}

-- The Amber Reach: a lute, a hand drum and a reed pipe.
T.sand={key='A phr ^c',bar=8,bpm=92,rest=20,hall=1.4,
  parts={tune={'lute',vol=.9,pan=-.15,room=.3},second={'pipe',vol=.68,pan=.3,room=.45},low={'lute',vol=.5,pan=.1,low=45,pick='1..1.1..|1..1.2..',room=.25},drone={'gurdy',vol=.42,hold=1,low=45,high=52,room=.35},drum={'drum',vol=.37,beat='D.tTD.t.|D.tTD.tt',room=.3},shake={'jingle',vol=.17,pan=.45,beat='..j...j.'}},
  A={chords='A | A | Bb | A | Gm | A | Bb | A',tune='A2Bc e2dc | c2B2 A4 | B2cd f2dc | e6z2 | ~g3f d2B2 | e2dc e2c2 | d2cB d2B2 | A6z2',
    second='z8 | z4 e4 | d4 B4 | c6z2 | z4 g4 | e4 c4 | f4 d4 | e6z2'},
  B={chords='Dm | Gm | A | Bb | Dm | Gm | Bb | A',second='a3g f2d2 | g3a b2g2 | ~a3g e2c2 | d6z2 | a2b2 a2f2 | g3f d2B2 | d2cB f2d2 | e6z2',tune='F4 D4 | G4 B4 | A4 E4 | F6z2 | d4 A4 | B4 G4 | B4 F4 | A6z2'},
  form={'A: tune low','A: tune low drum','A','B: second low drone drum shake','B','A*: tune low drum shake','A: tune low drone'}}

-- The Gull Shore and the open sea: a song that rocks.
T.sea={key='D maj',bar=6,beat=3,bpm=70,rest=20,hall=1.7,breath=.02,
  parts={tune={'fiddle',vol=.68,pan=-.25,room=.4},second={'whistle',vol=.43,pan=.3,room=.45},harp={'harp',vol=.22,pan=.2,low=50,room=.35,pick='135535|146646'},bass={'viol',vol=.36,walk='1--5--|1--3-a'},pad={'strings',vol=.24,hold=2,low=57,high=69,room=.5},drum={'drum',vol=.22,beat='D....d|D..d..',room=.4}},
  A={chords='D | A/C# | Bm | G | D | A | G A | D',tune="f2a a2f | e2c A2c | d2f b2a | g3 d'2b | f2a d'2a | e2a c2e | b2g e2c | d3-d2z",
    second='d3 d3 | c3 E3 | B3 f3 | d3 g3 | a3 f3 | c3 A3 | B3 c3 | A3-A2z'},
  B={chords='Bm | F#m | G | D | Em | Bm | G | A',tune='b2f d2f | a2f c2f | g2d B2d | a3 f3 | g2e B2e | f2d B2d | d2e g2b | a3-a2z',
    second='d3 B3 | c3 A3 | B3 G3 | F3 d3 | e3 G3 | d3 F3 | B3 d3 | c3-c2z'},
  form={'A: harp','A: tune harp bass','A','B','A*','B: second harp bass pad','A'}}

-- A cave: one low voice, and a string that somebody touches in the dark.
T.deep={loud=1.73,key='D min',bar=8,bpm=50,rest=22,hall=3.4,breath=.03,loose=.03,
  parts={tune={'psaltery',vol=.85,pan=-.3,room=.8},second={'viol',vol=.36,pan=.2,room=.6},drone={'men',vol=.22,hold=2,low=38,high=50,room=.7},pad={'choir',vol=.13,hold=2,low=55,high=67,room=.9},drum={'kettle',vol=.5,beat='b.......|........',room=.8}},
  A={chords='D5 | Bb | Gm | D5 | D5 | Bb | A | D5',tune='z4 a4 | f6z2 | z4 d4 | A6z2 | z4 d2f2 | f4 d4 | e6z2 | d6z2',second=false},
  B={chords='Dm | C | Bb | A | Gm | Dm | Bb A | D5',second='D,4 F,4 | G,4 E,4 | F,4 D,4 | E,6z2 | G,4 B,4 | A,4 F,4 | D,4 ^C,4 | D,6z2',tune='z8 | z4 g4 | f6z2 | z4 e4 | z8 | z4 d4 | B4 A4 | d6z2'},
  form={'A: tune drone','B: second drone','A: tune drone pad drum','B'}}

-- A fight: kettle drums, short strings and a horn.
T.battle={loud=.63,key='D min',bar=8,bpm=150,loop=true,back='A',hall=.9,loose=.008,
  parts={tune={'horn',vol=.95,pan=-.15,room=.35},second={'fiddle',vol=.84,pan=.3,room=.3},run={'strings',vol=1.38,pan=.15,low=50,room=.2,pick='1.1231.2|1.1213.2',rise=.35,fall=.5},bass={'bass',vol=.52,walk='1.1.5.1.|1.1.5.3a',room=.15},drum={'kettle',vol=.54,beat='K..kH.k.|K..kH.hh',room=.3},snare={'drum',vol=.34,pan=-.3,beat='..T...Tt'}},
  I={chords='Dm | Dm'},
  A={chords='Dm | Dm | Bb | C | Dm | Dm | Gm | A',tune='D3E F2D2 | A4 F2D2 | B3A F2D2 | E4 G2C2 | D3E F2A2 | d4 F2A2 | G3A B2d2 | ^c4 A2E2',
    second='a4 f4 | d6z2 | d4 f4 | g4 e4 | f4 d4 | a6z2 | b4 g4 | a4 e4'},
  B={chords='Bb | F | C | Dm | Bb | F | Gm | A',second='f3g f2d2 | c3d c2f2 | e3f g2e2 | f4 d2A2 | f3g b2f2 | a3g f2c2 | d2g2 b2a2 | a4 ^c2e2',tune='D4 F4 | F4 C4 | G4 E4 | D6z2 | F4 D4 | C4 F4 | G4 D4 | E6z2'},
  C={chords='Dm | Dm | Gm | Dm | Bb | Gm | A | A',tune='z8 | D2F2 A4 | z8 | A2F2 D4 | z4 F4 | G4 B4 | A8 | ^c4 A4',second=false,run={pick='11231123'}},
  form={'I: run bass drum','A: -second','A','B','C','A','B'}}

-- The tune of a lord. In his last phase the thread plays it faster and two half tones higher, and the parts with fierce=true join.
T.boss={loud=.57,key='C min',bar=8,bpm=146,loop=true,back='A',hall=1.1,loose=.008,
  parts={tune={'horn',vol=1,pan=-.15,room=.4},second={'strings',vol=1.25,pan=.25,room=.35},run={'strings',vol=1.41,pan=.1,low=48,room=.2,pick='1.1.2131|1.1.3121',rise=.35,fall=.5},bass={'bass',vol=.66,walk='1..1..1.|1..1..5a',room=.15},drum={'kettle',vol=.54,beat='K..K..K.|K..K..Kh',room=.35},high={'kettle',vol=.55,pan=.2,beat='..h..h.h|..h.hhhh',room=.35},men={'men',vol=.42,hold=2,low=43,high=58,room=.5},
    storm={'kettle',vol=.34,pan=-.2,beat='KhKhKhKh|KhKhHhHH',fierce=true},scream={'fiddle',vol=.6,pan=.35,hold=1,low=72,high=84,room=.4,fierce=true}},
  I={chords='Cm | Cm'},
  A={chords='Cm | Ab | Cm | G | Cm | Fm | Db | G',tune='C3D E2C2 | C3A, E4 | G3F E2C2 | D4 =B,2G,2 | C3D E2G2 | A3G F2C2 | _D3F A2F2 | G6z2',
    second='g4 e4 | e4 c4 | g4 e4 | g4 d4 | e4 c4 | c4 f4 | f4 _d4 | d4 =B4'},
  B={chords='Fm | Cm | Db | Ab | Fm | Cm | Db | G',tune='F3G A2F2 | E3D C2G,2 | _D3E F2D2 | C6z2 | c3B A2F2 | G3F E2C2 | F2_D2 A,2_D2 | D4 =B,4',
    second='c4 f4 | e4 c4 | f4 _d4 | e4 c4 | a4 f4 | g4 e4 | f4 _d4 | d4 g4'},
  form={'I: run bass drum high','A: -second','A','B','B','A'}}

-- The world of the dead: bells without a tower.
T.shade={loud=1.49,key='F lyd',bar=8,bpm=46,rest=8,hall=3.6,breath=.04,loose=.03,
  parts={tune={'glass',vol=.8,pan=-.2,room=.9},second={'viol',vol=.3,pan=.25,room=.8},pad={'choir',vol=.26,hold=3,low=53,high=72,room=.9},low={'men',vol=.3,hold=1,low=41,high=52,room=.8}},
  A={chords='F | G/F | F | Em | Dm | Am | G | F',tune='c4 a4 | b6z2 | a4 c2f2 | g6z2 | f4 d4 | e6z2 | d4 B4 | c6z2',second='A,4 C4 | B,6z2 | C4 A,4 | B,6z2 | A,4 F,4 | C6z2 | B,4 G,4 | A,6z2'},
  form={'A: pad','A: tune pad low','A'}}

-- The packs add their pieces. A piece with like='boss' takes each absent field from the piece boss, and its players join those of boss.
M.lands={'vale','hills','fen','frost','ash','blight','weald','sand','sea','blight','sea','sea'}
require('more').each('music',T,M.lands)
for _,p in pairs(T) do
  -- A row of the first music of this game has no form.
  if type(p[1])=='string' then
    local like=p.fight and 'boss' or ({harp='town_green',flute='vale',horn='hills',bell='deep'})[p[4]]
    for i=1,6 do p[i]=nil end
    p.like=like
  end
end
for name,p in pairs(T) do
  local q=T[p.like]
  if q then
    if q.like then error(name..' is like a piece that is like another one') end
    if p.parts then for id,part in pairs(q.parts) do if p.parts[id]==nil then p.parts[id]=part end end end
    setmetatable(p,{__index=q})
  end
end
return M
