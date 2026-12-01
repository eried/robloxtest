# Catch an Egg!

Catch falling eggs, hatch cute animals, grow your zoo. A kind egg collector for kids 5 to 10, built after three critic agents reviewed v1 (scores 5, 6, 7 out of 10).

## Rules we keep
- No reading needed: icons, numbers, colors, sounds.
- Phone first. Walk and jump. Touch things to use them.
- Nobody takes anything from anyone. Other players only help.
- No paid random items, no trading, no chat needed.
- Progress saves, and the zoo earns a little while you are away.

## First minute (scripted)
- You spawn in your own zoo under a big balloon in your color with your name.
- 3 glowing eggs wait on a bouncing arrow path 10 studs from the nest.
- Walk into them: they stack on your head with rising pops.
- Walk onto the nest: the first egg hatches in 1.5 s, always a Chick.
- A big pulsing tap button lets you crack eggs faster (5 taps hatch at once).
- The coin pot starts with 30 coins, so the first basket upgrade (50) is bought in under a minute.

## Core loop
1. Eggs fall from the sky in the rings around your zoo. A shadow circle shows where. Stand under it to catch it in the air (sparkle, better luck) or pick it up after it lands.
2. Carry a stack home (basket size). Walk onto your nest to drop them in.
3. Eggs hatch by themselves, or faster when you tap. Confetti, a jingle by rarity, and the animal's own voice.
4. A new animal gets its own pen spot. A repeat makes that animal level up: it grows, gets a star, and earns more.
5. Animals fill your coin pot every second. Step on the pot: coin shower.
6. Upgrade pads in your zoo (stand on one for a moment to buy): Basket (carry more), Shoes (run faster), Nest (hatch faster).

## The island
- Rings around the zoos: Meadow, Beach, Snow, Candy Clouds. Farther rings have rarer, richer animals.
- Gates open when you have hatched enough eggs (paw icon, number and a filling ring).
- Each gate has a bounce pad that launches you home in an arc. A Home button does the same.
- 4 animals per ring (16) plus the secret: Pianka the black cat.

## Rarity and luck
- 4 rarities per ring (grey, green, blue, purple) and the ring makes them richer.
- Mutations: Golden (x2 coins) and Rainbow (x5). Weather gives a 25% chance, an air catch a small bonus, a runaway egg a sure Golden.

## Shared moments (a 10 minute show clock in the hub)
- Golden Sun and Rainbow Rain weather: sky, music and egg colors change for everyone.
- Big Egg: a whistle, a giant egg lands with a light beam in a ring everyone has open. It is sealed: players jump on it to crack it. The more players stomp it, the better the egg everyone gets. Anyone who misses still gets a small egg.
- Pianka sighting: the black cat runs across the island leaving glowing paw prints. Catch her for the secret egg.
- Rare hatches flash the sky for everyone with the owner's picture.

## Every day
- A present egg waits on your nest each day. Day 7 in a row is a sure purple.

## Tech
- Rojo project: server script, client script, shared Config and Animals builder.
- Server owns coins, eggs, hatching, saves. Only taps go from client to server (rate limited).
- Eggs are per player and only sent to their owner. Animals are drawn on clients from a zoo attribute on each plot.
- DataStore with UpdateAsync, a session lock, autosave every 90 s and on close.
- ShadowMap lighting, small part counts, safe-area UI with 48 px buttons.
- Bot playtests in an extended copy of the mock engine.
