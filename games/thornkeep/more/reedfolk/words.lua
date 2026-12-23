-- What the people of the village say. Each topic has a label, a text, and the least level of trust.
local C=require 'more.reedfolk.core'
local G,S,F,K=C.GUEST,C.STRANGER,C.FRIEND,C.KIN
local W={}
-- These lines follow a name.
W.closed={' looks at you and says nothing.',' looks at your hands and says nothing.',' stops the talk until you are past.'}
W.hello={
  Oreth={[S]='You look at the wall first. Good. Most look at the food.',[F]='Come closer. Your eyes are younger than mine.',[K]='There is a new dancer on the wall. Look at the boots.'},
  Maruk={[S]='Sit, if your legs know how.',[F]='Ah, the loud one. Sit down.',[K]='Our kin comes home. Sit here. The stone on this side is warm.'},
  Ivva={[S]='You came in the pause between two songs.',[F]='I made a verse about you. It does not rhyme yet.',[K]='The song about you rhymes now.'},
  Dorro={[S]='Touch the wood, not the paint. The paint is wet.',[F]='Your face is hard to carve. That is a compliment.',[K]='Your mask looks at me when you are away. It looks well.'},
  Mesha={[S]='Are you hungry, or do you only look like it?',[F]='Taste this. Say nothing. Taste it again.',[K]='Your bowl is the blue one. Nobody else gets the blue one.'},
  Haskel={[S]='Slowly. They bite what runs.',[F]='The big one asks for you. He asks with his tail.',[K]='You sit like one of us. I did not say that to my brother.'},
  Tavren={[S]='You step on every dry stick in the mire. We heard you at noon.',[F]='The tracks are fresh today.',[K]='When I am old, somebody has to lead the hunt. I am not old. I only say it.'},
  Nalo={[S]='Mind the wet pitch. It does not come off. Not ever.',[F]='I kept a good board for you.',[K]='The new boat has your mark at the bow. Try to bring her back.'},
  Lio={[S]='I am faster than you.',[F]='Race me to the drum! I already won.',[K]='I told everybody that you are my cousin.'},
  Senna={[S]='Why do you have a shadow at noon?',[F]='I have three new questions.',[K]='If you are kin now, is your horse my horse?'},
  Bram={[S]='I found a track. It was mine.',[F]='Show me how you hold it. Not that way. The other way.',[K]='When I am tall, I go with you. That is in nine days.'}}
W.topics={
  Oreth={{'The story wall','Five pictures. My mother cut the first four, and I cut the last one. Look at them from the left. In winter I tell one each night, and then I start again.'},
    {'The first arch','People ask who built the first arch. The wall does not say, so I do not say it. It tells who went through, and who waited with a drum. That is the part that matters.'},
    {'The Ashkai','Ashkai means "those who stand in the water". It is a name for people, and also for herons. They were here first.',G}},
  Maruk={{'The spear before my feet','That was good manners. We say stop with a spear, because voices do not carry over water. A spear that wants to hit does not land before you.'},
    {'How to win your trust','Do small things often. Lay down your weapon when we ask. Share your food. Fill the pot. Stand beside us when the water jumps. We count, but we count slowly.'},
    {'The orcs and the sea people','They come for the lizards and for the reeds. They think that quiet people are weak people. We let them think it until they are close.'},
    {'My years','I have hunted for sixty rains. I have missed twice. Ask me about the first time, and I tell you about the second.',G}},
  Ivva={{'The song of the hunters','It is not magic. It tells the heart how fast to go, and the heart is polite. When somebody hits the singer, everybody loses the beat. So we stand between the singer and the world.'},
    {'The drum','A drum talks to the water. What hides below comes up to listen. Dorro makes small ones for travellers.'},
    {'The four steps','Heron, lizard, wave and rain. Everybody can dance three of them. Rain needs practice.',G}},
  Dorro={{'The masks','A mask is not a face to hide behind. It tells the others your work. A heron sees, a singer holds, and a rider falls well. You wear what you do.'},
    {'The paint','White for quiet, ochre for quick, and blue for a long breath. It lasts one day. A guest may take from the bowls at my hut.',G},
    {'Good wood','Wood from below the water. It drowned a hundred years ago, so nothing can surprise it.'}},
  Mesha={{'The pot','The pot belongs to everybody, so everybody puts something in. When it is full we do not wait for a feast day. Then it is one.'},
    {'What is in it','Fish. Root. Leaf. The rest is between me and the pot.'},
    {'Frog legs','You need two hands and a lid.'}},
  Haskel={{'The ridge lizards','They walk where a boat gets stuck and a horse gets lost. Mud, reeds and swamp are a road to them. Only the open sea is too deep.'},
    {'A rider without a lizard','A lizard that loses its rider looks for the next calm hand. A throwing rope can make that happen. If you do that to me, be fast and be sorry.'},
    {'A lizard for you','You can tame a wild one. Two rest at the edges of the mire. Or win three races as a friend, and we talk about Mudfoot.'}},
  Tavren={{'Read the water','Rings with nothing in the middle: a crocodile. Look for two eyes. A heron that stands is a good sign, and a heron that leaves is a better one.'},
    {'Fight a crocodile','It jumps where the mark is. So be somewhere else, and then hit the soft side. It has only a moment, and so do you.'},
    {'Sleep darts','One makes slow. Two make sleep. A blow wakes them, but it hurts more. Count to two.',G},
    {'My daughter','Taru walks faster than I do now. I tell her that it is the boots. She has no boots.',F}},
  Nalo={{'The boats','Reed on the outside and patience on the inside. A boat of the Ashkai weighs less than its owner.'},
    {'Dorrek of Reedholm','He builds from boards. We trade nails for pitch and tell each other that the other one is wrong. He is my best friend.'},
    {'The sea','I went out once. It was large, and I came home.'}},
  Lio={{'Who is the fastest?','Me. Then Sukka on her lizard. Then the wind.'},{'The races','Sukka looks back before each turn. That is when you pass her. I told nobody. I told you.',G}},
  Senna={{'Three questions','One: why do frogs close their eyes when they eat? Two: who ties the first knot in a net? Three: do you go home at night, or do you only have places? You can answer tomorrow.'}},
  Bram={{'Your spear','Tavren says I get a real one when I can stand still for a whole song. I can do it now. Ask somebody else.'}}}
W.barks={'The water is calm today.','Mind the third board.','A heron stood on my boat.','Did you eat?','The drum is dry. Good.','Rain before night.','Somebody tied this knot wrong. It was me.'}
W.meet={[G]={'The guest is back.','You find the way now.','Your hands are empty. Good.'},[F]={'Friend.','There you are.','We kept fish for you.'},[K]={'Kin.','Home again.','Your place is free.'}}
W.reedholm={
  low={'The Ashkai do not sing about you. Be careful in the reeds.','People say that you raised a hand against the Ashkai. We live beside them. Think about that.'},
  none={'You go east? Then look for a spear before your feet, and stop there.','The Ashkai live on the Drum Isle. Bring food, and keep your hands open.'},
  good={'The Ashkai speak well of you. That is rare, and they speak little.','Is it true that you ate from the pot?','My cousin married an Ashkai. He says you are all right.'}}
-- The five pictures of the story wall.
W.wall={
  {'The two in the boat','In the beginning there was water, and two people in a boat. They had one spear and one question. The stars were there too, but the stars did not answer.'},
  {'The lizard with the land','They asked the water for a place to stand. A lizard came up from the mire, old and slow, and it carried a land on its back. It is asleep now. We walk quietly because of that.'},
  {'The first arch','On the back of the lizard stood an arch, and nobody had built it. One morning light ran out of it. People came in from this side, and people came in from the other side. They met in the middle, and each one said: so this is where you are.'},
  {'The dark arch','Then the arch went dark, and half of the people were on the wrong side. A girl sat down before it and beat a drum, so that the others could hear where home was. She beat it for nine nights.'},
  {'The fire','On the tenth night they came back, all of them, and they were hungry. That is why a drum begins our feast, and why nobody eats before the last one sits. The arch stands behind the fire. It waits, and it listens.'}}
W.wallKin='Oreth has cut one more dancer at the edge of the fire. The boots are yours. Nobody else in the picture wears boots.'
return W
