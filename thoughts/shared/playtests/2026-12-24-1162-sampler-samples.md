# Qwen4 35B A3B: sampler samples to read (#1162)

Each prompt is a real story turn from a playtest, sent once with each setting at temperature 0.7. The replies are as the model wrote them, chosen every 12th prompt and not by quality; only the hidden speaker tags are taken out. The numbers are in [the research note](../../../docs/research/issue-1162-qwen4-profile.md).

## 1. Two days on the river road, I reach

### A: no sampler settings (what the profile sends)

The river road unwinds through wet hill grass, the wind at Ari's back instead of his face for once, and the sound of the sea drops away behind each ridge until it is only a low hum beneath everything. Two days of it. The bread runs out first, then the water, and the sky holds its grey patience the whole way without giving or taking.

The landing appears where the road bends — a wooden jetty half-sunk in mud at the waterline, two skiffs tied nose-out, and a woman crouched on the nearest one with a bilge pump working in steady strokes. She doesn't look up.

### B: the model card's top_p 0.8 and top_k 20

The river road unwinds through wet grass and low hedgerow, the wind at Ari's back most of the way, the smell of brine fading behind them. Cairnmoor appears where the land lifts — a low ridge crowned with weathered stones, the path rutted and ankle-deep in mud where carts have turned for years. The graves are old, some leaning, their markers worn to shallow suggestions of letters. But the heather grows thick and wild along the ridge's edge, silver-green in the failing light, and a handful pulled free releases a dry, resinous scent that clings to fingers.

Below the ridge, where the river bends wide and slow, a figure stands beside a moored skiff — not Maren's, but another, smaller, with a flat-bottomed hull built for shallow water. The person straightens at the sound of boots on the path and turns. It is Cora, oilskin hood pushed back, one hand resting on the skiff's gunwale as though testing something.

"Edrin sent you, or did he?" Cora's voice carries over the water, easy but watchful. "He usually sends you when he doesn't want to say something himself." Her eyes catch the heather in Ari's hand. "And you brought flowers to a boat. That's either very sweet or very confused."

### C: B with presence penalty 0.5

The river road unwinds through wet grass and gorse, the Ash Coast falling away to the left where storm-light flickers on the water beyond the ridgeline. Cairnmoor rises ahead — a low stone wall half-swallowed by heather, and above it the dark shape of a headstone leaning slightly to the east as though tired of standing straight. The wind cuts across the open ground without shelter, carrying the mineral bite of rain that hasn't quite fallen yet.

White heather grows thick along the wall's base, its plumes catching the grey light like small flames. Below the slope, the river bends wide and brown, and at the landing a boat sits ready at its mooring — Cora standing in the stern with a coil of line in her hands, watching the road. She sees Ari coming and lifts one hand, not a wave but an acknowledgement: *I'm here, I'm waiting.*

Edrin's letter is still in Ari's satchel. The heather is within reach.

### D: B with presence penalty 1.5

The river road has been churned to mud by wind that came through sideways, and the trees on either side lean inward like something listening. Ari's boots — soaked through hours ago — slap against the last puddle before the path drops toward the water. The front is overhead now: a grey ceiling that doesn't move, pressing low enough to feel on the skin.

Cora's landing is a cleared shelf of gravel below the treeline, two boats pulled up on stones with their prows pointed downstream. Cora herself is crouched beside the nearer one, coiling a painter rope with bare forearms and a scarf wound tight around her hair. She looks up. Her eyes go from Ari's face to the road behind, then back.

"Edrin sent you, or did he?" She stands, wipes her hands on her thighs. "Because if he did, he'll want you upstream past the bend. And if he didn't — " She studies Ari a moment longer. "You look like someone who walked here instead of taking the boat."

Behind her, the river runs high and brown, moving faster than it should for this time of year.

## 2. I crouch low by the trapdoor's edge and run my fingers along the crate's rope lashing, feeling for whether it's been tied to anything below.

### A: no sampler settings (what the profile sends)

Fingertips found the lashing: hemp rope, tarred and stiff, looped twice around a ring bolt set flush into the floor joist beneath the trapdoor frame. Whoever pinned it had done so carefully — the bolt was old, green with verdigris, but the rope was new and knotted with a dockhand's cleat hitch that could be undone from below without shifting the crate. A second length of the same rope ran sideways, not to the joist but to something heavier: the leg of the overturned counter, dragged across the floorboards and wedged tight against the wall.

From above, the voice came again, closer to the trapdoor seam now. "Courier. I'm not going to shout through floorboards all night." A wet cough, suppressed. "Edrin said you'd know the signal when you heard it. Three taps means you're dock-runner or someone who's been taught by one. Either way, we've got maybe an hour before the tide finds this cellar and we're both standing in water talking like fools."

Water seeped around Ari's knees in the passage. Cora crouched beside her, one hand braced on the stone wall, and watched the trapdoor's edges where thin threads of cellar damp made the wood glisten.

### B: the model card's top_p 0.8 and top_k 20

Fingers found the rope where it crossed the crate's edge — coarse hemp, salt-stiff, knotted in a bowline that led nowhere below. No cleat, no ring, no anchor point in the cellar floor. The lashing was decorative theatre: someone had tied the crate shut from above and left the other end loose to dangle against the wood, enough to make a listener think the trapdoor was secured from both sides. It wasn't.

The voice behind the trapdoor shifted closer, boots on floorboards. "Still feeling around in the dark, courier. I can hear your boots in the water." A short breath through teeth. "You want proof you're not wasting your time? Ask me about the tar-marked groove at the ropewalk south pillar. Or don't — I'll know who sent you either way."

### C: B with presence penalty 0.5

Fingertips found the rope where it crossed the trapdoor's edge — hemp, tarred, stiff with age. The lashing ran through a rusted iron ring set flush into the cellar wall, not into the floorboards above. Whoever pinned the trapdoor with that crate had done so from below, anchoring the rope to the ring before climbing the ladder and dragging furniture across the hatch above. The knot was old, dressed tight by hands that knew rigging. This room had been used before, prepared.

"Then talk," the voice said again through the wood. "Tide's turning faster than you think. Whatever you're sitting on, courier, it's already in the water." A sound like a chair pushed back from a table.

### D: B with presence penalty 1.5

Fingers found the rope where it crossed the trapdoor's iron ring — hemp, tarred stiff, knotted with a bowline that sat loose on the underside. No peg, no cleat, no anchor point below. The lashing existed only above: someone had cinched it tight from the top side and dragged the crate across to pin what the knot couldn't hold alone. Whoever was up there could slip free in seconds if they chose.

From beyond the trapdoor, the voice came again, closer now to the wood. "Smart hands you've got. Runs before you reach." A short breath that might have been a laugh or a cough catching wrong. "I'll say this much free — the man watching your window from the fish market loft, he never moved for the tide. Water's past his doorstep and he didn't shift. That's not patience. That's orders."

Cora crouched beside Ari in the seeping dark, one hand resting on the belt knife at her hip but not drawing it. Her eyes stayed on the thin line of grey light around the trapdoor's edge.

## 3. Something cold knots in my chest at that

### A: no sampler settings (what the profile sends)

Ari's boots struck the wet stone too loud in the narrow alley. The hooded woman stood where Ari had left her — not gone, not hidden — close enough that rain had darkened the wool of her hood to the colour of that scrap caught on the chandlery tile. Grey-green. The same.

The woman did not step back. Her hand rose slowly from her side, fingers open, palm toward Ari — not a threat, but a check, as though she expected Ari to reach for something. Behind her, the alley opened toward the ropewalk arch, and from somewhere inside the building came the creak of floorboards shifting weight. Nobody was in the chandlery. Someone was in the arch.

"You went looking for me," the woman said, her accent thick on every word. "Most people who find something in this town run from it. You run toward it." Her eyes dropped to Ari's hands — still grey with ash — then back up. "The second follower is not my concern. He is yours. He has been waiting since before you came to Saltmere."

### B: the model card's top_p 0.8 and top_k 20

The sound from the back room stopped. Whoever leaned against the door frame had heard the shift in Ari's breathing — or perhaps the scrape of her hand through the ash. A long pause, then the creak reversed: weight lifted, slow deliberate steps receding toward the alley. The back door opened and closed with a wet slap of timber against wet stone.

"That's close enough," said from the doorway behind Ari, voice low. Edrin stood in the chandlery's dark entrance, rain streaming from the brim of his oilskin, one hand resting on the doorpost. He had followed. His eyes moved past Ari to the partial print in the ash, then to the scrap of grey-green wool caught on the tile edge. "Cloth resole. Not a fisherman's boot — too clean for the quay. And that wool," he reached down but didn't touch it, fingers hovering. "Grey-green. Not the grey of your stranger in the coat. Different."

Outside, the mist had thickened until the ropewalk arch vanished entirely. Somewhere beyond the fish market, a dog barked twice and stopped.

### C: B with presence penalty 0.5

Ari's boots struck wet stone hard and fast, cutting back along the fish market toward the harbour wall. The rain had thinned to a fine spray that clung to eyelashes and collar. The hooded woman was still there — not gone, not hidden, just standing where Ari had left her, hands folded inside her cloak as though she'd never moved. The harbour below stretched dark and empty, mooring posts black against oily water.

"You're faster than most couriers," the woman said, her accent thick and clipped, each consonant precise. "But speed won't tell you what the second follower wants. He isn't chasing you for the letter itself. He's waiting for you to open it — or for whoever sealed it to make contact." She pulled one hand free from her cloak and held it palm-up: a square of folded paper, wax still unbroken, edges soft with damp. "This was left at the abbey side door while you were climbing your tower. No name. Just the seal." She turned her hand slightly in the lamplight — a compass rose, six points, the south-south-east arm whole and unbroken.

### D: B with presence penalty 1.5

The creak came again — slower this time, wood settling against the weight of someone pressing a shoulder to the frame. Then bare feet on wet stone in the alley beyond the back door, quickening away from the chandlery rather than toward it. Whoever had been listening was leaving.

Ari's boots struck the flooded passage floor as she moved past the overturned stool. The alley mouth showed a ribbon of rain-slick cobble between the ropewalk wall and the fish market stalls — empty now, mist pooling ankle-deep where the gutter overflowed. But at the far end, near the quay edge, a shape turned a corner: broad-shouldered, moving fast, Brann's forge hammer still strapped across his back. He hadn't stopped at the forge road after all. He was cutting back through the market, heading straight for the chandlery door.

## 4. I drop onto the bench by the stove, pull off my soaked boots, and tear the heel of bread in my pack in half.

### A: no sampler settings (what the profile sends)

Cold air hits bare socks and the stove radiates against Ari's shins — a dry, iron heat that aches where the wind has been. Bread tears apart, crust softening at the edges, and Edrin watches from the doorway with his coat still open against the storm.

"Eat. You'll need it." He steps back inside and pulls the door shut with his heel, cutting the wind to a muffled groan. "Cora keeps odd hours but she's never turned anyone away who was hungry first and asked second. It's the only hospitality she believes in." He pulls the desk chair close and rubs his hands together, staring at the stove as though the answer to something is written in the flame. After a long moment: "Forty crowns to Maren. You're carrying my letters, my keys, and now my debt. I'd offer payment but I suspect she'd skin me." A dry exhale that isn't quite a laugh. "Just get to the landing before the tide turns."

### B: the model card's top_p 0.8 and top_k 20

Cold air rises off the wet leather as Ari's boots hit the floorboards, and the stove throws its amber reach across bare socks. Bread comes apart soft and slightly sour — yesterday's bake, the crust already yielding to pressure. Oswin's lamp has burned to its last wick but the stove still holds heat enough to make the room almost bearable.

Edrin watches from the doorway for a moment longer, then pulls the door shut with his heel and the wind drops to a muffled complaint behind the wood. He does not sit. Instead he crosses to the correspondence stack on his desk and begins sorting — one hand flat on the pile, the other drawing letters aside. The spare tower key is gone from his ring. He does not reach for it, does not look at the ring, does not seem to notice its absence.

"Eat fast. The river landing's a fifteen-minute walk if the path hasn't washed out, and I'd rather not test that in this." He slides a letter under the stack without reading it. "Cora keeps her boat under the third arch. You'll know it when you see it — the one with the green hull."

### C: B with presence penalty 0.5

Bread comes apart soft and stale — a day old at least, crumb packed tight. Ari tears it in half and the pieces crack against the bench slats. Boots come off wet, socks dark at the heel, and the stove ticks where the heat meets its iron skin.

Edrin watches from the doorway for a moment longer, then pulls the door shut with his heel and the wind drops to a murmur behind wood. He doesn't offer the bread or ask for it. Instead he crosses to the corner where a folded oilskin hangs from a hook and shakes out a second coat — heavier wool, older, lined with rabbit fur. "You'll want that over what you've got. River landing's another twenty minutes in this and you're barefoot."

He sets the coat on the bench beside Ari's torn boots without waiting to be accepted. The logbook sits between them, water-warping at one corner already. Outside, the rope on the bollard creaks again — slower now, heavier between each pull, as though something out there is testing the tide's patience.

### D: B with presence penalty 1.5

Bread comes apart in Ari's hands — dense, dark, a little sour, the crust still hard from the walk. The stove ticks where the iron plate meets flame, and heat finds the soaked wool of Ari's socks within a breath. Edrin watches from the doorway for a moment longer, then closes it with his heel and crosses to the correspondence stack on the desk.

"Eat slow. We walk to the river landing and I'll find Cora myself." He splits a letter open with a paper knife, scans it, sets it aside without reading twice. "She keeps her boat in a slip below the old mill race. If anyone can get you up the bend to Cairnmoor and back before the water rises, it's her." A pause — not long, but deliberate. "You asked her about the spyglass once. She'll know whether that brass is still somewhere on this coast or gone for good." 

Wind presses against the closed door and holds there, low and persistent.

## 5. I run my fingers along the crumbled edge of the parapet, feeling for fresh chisel marks or a loose stone that might hide a handhold or a cache.

### A: no sampler settings (what the profile sends)

Fingers found mortar crumbling at the parapet's edge — soft, flaking away under pressure like old bread crust. No chisel marks, no fresh tool scores in the stone. But a quarter-turn from the left, one block sat proud of its neighbours, its inner face bare where the render had fallen clean away. A hand could grip there. Enough to hold weight if someone leaned in close and stayed still.

Below, the lantern swung higher. One soldier's voice carried up in fragments — "— check every lodging above the quay" — then the scrape of iron heel on wet granite grew louder, closer to the tower base. Cora's rope creaked again from below: she was aboard, pushing off, the skiff's hull knocking loose from the shingle with a sound like a cough swallowed by current.

### B: the model card's top_p 0.8 and top_k 20

Fingers traced the crumbled parapet edge — mortar brittle, stone rough with lichen. No chisel marks. No loose block. But a third course down from the lip, where the whitewash had sheared away entirely, someone had scratched initials into the bare stone: a small circle with a line through it, shallow and deliberate, not weathered yet. Below, boots on stone grew louder. Cora's voice drifted up, low and steady, calling something about the swell — she was already working the skiff free of the willow.

### C: B with presence penalty 0.5

Fingertips found the crumbled edge rough with salt-eaten stone — crumbling, not cut. No chisel marks, no fresh mortar, no wedge of something hidden behind a loose block. But one stone near the parapet's inner face sat proud of the others, warm to the touch where the afternoon sun had baked it, and when Ari pressed it the whole section shifted half an inch outward with a gritty scrape. A gap behind it — narrow, maybe a hand's width deep — held a folded oilcloth packet, stiff with dried grease and tied with waxed thread. Someone had packed it tight and left it here long enough for the paint on the stonework to crust over the seam.

Below, the lantern had climbed another ten feet. One soldier's voice carried up in fragments: "—ford's clear, nothing tied at the willow." A pause. "Check the tower. Someone might have signal from the heights." Boots resumed their scrape against stone, faster now.

### D: B with presence penalty 1.5

Fingers traced the crumbled parapet edge — mortar brittle as dried clay under the thumb, then something different: a chisel groove, fresh enough to show bright stone beneath the weathered surface. Not one mark but several, spaced at intervals along the inner face where the wall was thickest, each cut deep enough to seat a hand or wedge a flat object into.

Below, the iron heel scraped closer. The lantern light swung and caught the cliff face for an instant — long enough to show that the grooves were recent, their edges unrounded by rain. Someone had been here before Ari, and had left something in or through the wall that wasn't visible from this angle.

The boots on the steps paused. A voice carried up, muffled by wind but distinct: "Mark it. There's a shelf here."

## 6. Before we go, how long did you know Hale? Did you ever lose someone to this river?

### A: no sampler settings (what the profile sends)

Cora's jaw works once. Rain runs down her collar into the rolled fabric at her elbows, and she stares at the river instead of at Ari — long enough that the question hangs unanswered between gusts.

"Twelve years I ran this channel. Knew Hale since he was a boy jumping freight canoes for his father." She pulls the painter line once, tight, testing its bite on the post before letting it settle. "Lost someone? Not to the water. The water takes people you don't ask questions about — driftwood, fools crossing in August when they should have waited." A pause, her boots shifting weight on wet gravel. "I lost my brother to fever in a dry bed three towns inland. So don't ask me like that. You're asking me like that because you think this grave means something, and maybe it does, but you're not going to like what it means if you keep pulling threads."

She turns fully toward the boat now, shoulders squared against the wind, and settles onto the thwarts with the practiced ease of someone who has spent years reading water.

### B: the model card's top_p 0.8 and top_k 20

Rain fills the shallow hollow between two stones on the landing, a cup of dark water that trembles with each gust. Cora watches it settle before she answers — not looking at Ari, but at the ripple that won't still.

"Knew him six years back. He ran freight from here to the mill crossings above Thornwick when the channel was clean enough for a loaded barge." A pause long enough for wind to fill it. "Lost my brother to it four seasons ago. Drunk, reckless, went out in a skiff he hadn't checked over." Her voice doesn't break, but something in her shoulders draws inward, the way a rope tightens when weight shifts onto it. "So yes. I know this river. And Hale didn't die by accident — he owed people who didn't forget debts. That's why nobody carried his body ashore. They made an example of the absence." She turns fully toward Ari now, rain streaming from her jaw. "A fresh grave with his name and a warning scratched into wood — somebody just buried what they found, or what they wanted found. And they didn't want it near the water where questions start." 

Upstream, the sound of wood on wood comes again — closer this time, deliberate, like oars finding a catch against current.

### C: B with presence penalty 0.5

Cora's jaw works once. Rain runs from the brim of a cap she hasn't been wearing a moment — it appears as though she's had it on the whole time, pulled low against the slope.

"I knew Hale by sight. Every runner on that channel did. He'd come down to the landing with freight for the hills — grain, sometimes worse — and he never talked much. Paid fair, took no risks I could see." A pause long enough for a gust to flatten the grass between them. "You want to know if I lost someone? My brother went out the same channel two seasons back. Didn't reach Thornby. Didn't reach anywhere. They found his boat tied to a stump forty miles downstream with the cargo still lashed in. He wasn't in it." She shifts her weight to one hip, boots pressing gravel into mud. "So yes. I know that name. I know what it costs. And I've never seen a fresh grave for him until right now."

### D: B with presence penalty 1.5

Cora's jaw works once. She turns slightly, shoulders squared to the river as though the answer belongs to the water more than to Ari.

"Knew him six years back. He ran freight for anyone with cargo and no questions — grain, salt fish, sometimes things I didn't ask about. I was younger then, still learning the upper channels." A pause long enough for rain to fill it. "Lost someone to this river? Yes. My brother. Took a weir trap in spring flood when the channel was running high enough to drown a horse. Didn't wash out for three days. Found him caught in the roots below the narrows like he'd tried to climb out." She uncrosses her arms, wraps both forearms instead, pressing hard. "Hale went out on the water and never came back. That's what everyone said. But nobody dragged the channel. Nobody looked proper. And now here's a fresh grave with his name and a warning scratched into wood." Her voice drops, almost under the rain. "I want to know who buried him. And why they told the whole coast not to look by the river."

## 7. I catch the door before it slams and ask Edrin, "Did your wife ever know about the spyglass, or did you carry that one alone too?

### A: no sampler settings (what the profile sends)

Edrin stops on the step. The wind pulls at his coat and he doesn't answer right away — he looks out toward the water where the light is already going, grey eating grey. "She knew I lost it." His voice comes lower than before, stripped of the harbour-master flatness he wears like a collar. "Not how. Not to whom. Just that it was gone and I wouldn't say why." He turns back, and something in his mouth is close to a smile with nothing glad in it. "Elise didn't keep secrets from me. I kept one from her. That's a different thing entirely."

He steps past Ari into the wind without waiting for the door, boots striking stone. The gulls below have gone quiet.

### B: the model card's top_p 0.8 and top_k 20

Edrin stops on the step. Wind presses at his coat and he doesn't close the door, doesn't turn around. The lamp behind him throws his shadow long across the floorboards, and he stands in it the way a man stands when deciding how much weight a question deserves.

"She knew I lost it. Not how. Not to what." His voice has gone flat — the harbour-master register, the one that keeps water out. "She died the spring after. I never had the chance to tell her it was a bet and not a thief's work. So yes. I carried it alone. Same as I carry everything else here." A gust off the water rattles the lantern on its bracket. "Cora's at the river landing. Go." 

He steps past Ari into the wind and starts down toward the quay without looking back, collar turned up against the spit.

### C: B with presence penalty 0.5

Edrin stops on the step, one boot already on the stone below. The wind pulls at his coat but he doesn't come back inside. His answer arrives slowly, the way a man arrives at a place he's avoided walking toward for years.

"She knew I lost it. Not how — not the dice, not the quay, not that I let them think a thief took it." He looks out toward the water where the cloud ceiling has dropped low enough to blur the line between sky and sea. "Elise thought it had been stolen. She said nothing for two years because she was kind that way. Then she asked me one night if I'd ever told the truth about it, and I said no, and she never asked again." A breath held and released. "I carried that one alone. She let me."

The door swings slightly in the gust, tapping against the wall beside him. He doesn't move to close it.

### D: B with presence penalty 1.5

The door shudders against Ari's grip, wind hammering the outside face of it. Edrin has already stepped past into the grey air when the question lands. He stops — not dramatically, just stops, one boot on the step and the other on the frozen flagstone.

Nobody speaks for a count of breaths. The wind fills the silence with a low moan through the rigging of moored boats below.

"She knew I lost things." He doesn't turn around. His voice carries back flat, stripped of the careful harbour-master cadence. "Not that. Not what. She knew the drawer by the window stayed empty and she never asked why because asking meant I'd have to say it out loud." A short breath out, visible in the cold. "That's not the same as carrying it alone. It's its own kind of alone." 

He sets off down the path toward the river landing without waiting for an answer, his coat dark against the bruised sky.

## 8. Cora, I've got a sealed letter for Saltmere's harbormaster and it can't wait for the pilot's schedule. What's your price for running us across tonight, and can you keep your mouth shut about it?

### A: no sampler settings (what the profile sends)

Cora studied Ari for a long moment, one hand still resting on the rope coil as though it might be the thing that answered instead. The current dragged at the exposed stones between them, carrying bits of moor — a tuft of heather, a leaf — past on the brown water.

"Sealed letter for the harbourmaster." She tested the words without inflection. "That's either important or trouble, and out here they're the same animal." She uncrossed her arms and reached into the skiff's locker, coming up with a short paddle worn smooth at the grip. "My price is half what you'd pay the pilot in fair weather, and I don't mean coin — I mean the letter stays sealed from my eyes unless you choose otherwise. My mouth has been shut about cargo since I was twelve years old. That part costs nothing." She hitched the skiff deeper into the shallows with her foot. "The channel's running hard tonight but the cut through Alderstone holds if the bar hasn't shifted further. I know every stone under this water by feel. Get in."

She settled into the stern of the skiff and held the paddle ready, not waiting for Ari to answer but not refusing to leave without them either. The willow branches hung low over the bank, and the dusk had gone the colour of wet ash.

### B: the model card's top_p 0.8 and top_k 20

Cora's hands went still on the rope she was coiling — then she finished the last loop, tucked the end under the skiff's thwarts, and looked at Ari with the flat directness of someone who has never needed a reason to lie.

"Silence costs extra. Not because I'm dishonest — because every quiet crossing I make is one more question someone might ask later." She stepped into the skiff and held the gunwale steady against the current's pull. "The bar's breaking wide out there. I can thread it tonight if the swell stays under two fathoms, but if it goes higher I'm risking more than my licence." She paused, one foot on the willow branch hanging low enough to grab. "And a sealed letter for Saltmere's harbourmaster doesn't strike me as cargo you'd hand to just anyone. You've got something else riding with you — questions, maybe. Those cost more than silence."

The river dragged stones over its bed with a sound like knuckles on wood. Somewhere upstream, a heron shifted in the reeds and lifted away into the darkening sky without a sound.

### C: B with presence penalty 0.5

Cora tested the skiff's mooring rope with one sharp tug, then looked at Ari with the flat economy of someone who had priced a hundred crossings in bad weather. "Sealed letter for the harbourmaster — that's either a government errand or a personal one, and I don't care which. My price is six crowns and I don't ask what's in a sealed box. That's the first rule of running people across water." She unhooked a short line from the willow branch and coiled it into the bow. "But the bar won't hold tonight. I can take you across the ford on the skiff — shallow draft, I'll poled the stones myself — but it's a hundred yards of current over flat rock and your boots will feel every one. After that, the north road is open as far as the headland before the storms close it. Six crowns gets you dry feet on the far side and my silence all the way there." She paused, one hand on the gunwale. "My mouth stays shut because I'm paid to. Not because I like you." She stepped into the skiff and held it steady against the current with her foot, waiting.

### D: B with presence penalty 1.5

Cora tested the skiff's mooring rope with one foot, then looked at Ari with the flat assessment of someone who had carried everything from grain to fugitives up this river. "Sealed letter for a harbour master — that's not what soldiers are hunting." She paused, watching Ari's face. "But you're carrying it like it is, and they're searching every lodging from here to the headland. So either it's more dangerous than you're saying, or you're smarter than you're letting on." She untied the skiff from the willow and swung it into the shallows; the hull ground against stone once, then slid free. "Three crowns. My price, not a negotiator's — I don't haggle with cargo and I don't haggle with people running from patrol. And my mouth stays shut because I've done this before, and the ones who talked ended up in the river themselves." She pushed off the bank with a short pole, reading the current without looking down. "Get in. Midships, where the weight sits lowest. And keep that letter dry or swim for it yourself."
