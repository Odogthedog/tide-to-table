# Tide to Table

A Roblox game: catch sea life by day, run a seafood business by night.
Design doc: https://claude.ai/artifact/T5ogMNHe1C1PAZJkY45cix

## What's in this version

- **A big handcrafted-feeling island**, generated from code (`src/shared/IslandLayout.luau`): a rocky mountain, jungle forests with giant kapok trees, open meadows with flowers, two ponds with reeds and lily pads, beaches lined with palms, low cliffs and a lighthouse on the north point, a shallow turquoise lagoon with sandbars in the east, and deep water offshore.
- **Catch and Cook day cycle.** Catch runs 6 AM to 6 PM (10 minutes). Cook runs 6 PM to 1 AM (6 minutes). Then an end-of-day summary and a new morning. Minimal cards introduce each phase, and a clock sits at the top of the screen.
- **Realistic lighting.** Future lighting, an atmosphere and colour grade that shift through sunrise, noon, golden hour, sunset, blue hour and night, plus bloom, sun rays, depth of field, animated grass and stars. Lamps, string lights and torches switch on at dusk.
- **A life-size restaurant on the southeast coast** in three tiers: The Salty Shack, Salty's Beach Grill and Salty's Seafood House. Walk up to the Customize board to change wall, trim, roof and accent colours.
- **Fishing by location.** Aim with the cursor; a marker on the water shows where the cast will land and what kind of water it is. Each habitat has its own realistic species: freshwater ponds (bass, catfish, koi), the lagoon flats (bonefish, permit, tarpon), the reef and coast (snapper, grouper, lionfish) and deep water past the drop-off (tuna, swordfish, blue marlin). Deep water is at the north cliffs by the lighthouse and in the blue hole at the end of the dock. 55 species, each with its own habitat, time of day (dawn, midday, dusk, night), strength and price. A fish stronger than your rod is much harder to land: a big tuna on the Bamboo Rod is close to impossible. When a fish bites, the bobber is pulled under with bubbles and a plop; click to set the hook.
- **Field Guide** (G, or the Guide button): every species by habitat with where, when, difficulty and price. Uncaught fish show as ???.
- **A living world:** palms, trees and plants sway in the wind, kelp sways in the swell, coral heads and rock dot the reefs between clear sand patches, small fish school in the shallows and jump now and then, and you leave footprints in the sand. The open ocean now runs about 3,500 studs from the island.
- **Tackle Shop** next to the dock with five rods, from the Bamboo Rod to the Tidecaller. Better rods have a bigger catch zone, reel faster, respond quicker, cast further and attract rarer fish. There's no way to earn money yet, so use the **+$5,000** test button in Studio.
- Fast travel buttons on the phase cards, a restaurant waypoint at night, sprint with Shift, and seagulls.
- Selling and cooking are switched off for now. Fish left in the cooler spoil at the end of the day.

Roblox doesn't allow custom shaders, so the realistic look comes from its built-in lighting, materials and post effects.

## Controls

| Action | PC | Mobile | Console |
| --- | --- | --- | --- |
| Equip rod | 1 | Tap the rod | D-pad |
| Charge and cast | Hold and release left click | Hold and release on screen | Hold and release R2 |
| Hook a bite (bobber goes under) | Click | Tap | R2 |
| Field guide | G | Guide button | |
| Reel | Hold left click | Hold screen | Hold R2 or A |
| Sprint | Hold Shift | | Click left stick |
| Customize restaurant | Walk to the Customize board, hold E | Tap the prompt | Hold X |

Aim the cast with the cursor (or where you touch). The marker shows where it lands.

Sounds use the ones built into Roblox so they always load. Swap in better ones from the Creator Store by pasting their ids into `src/shared/Sounds.luau`.

## Import the 3D assets (one time, about 2 minutes)

Trees, palms, bushes, banana plants, rocks and the tin and shingle roofs have real 3D models in `assets/TideToTable_Assets.obj` (made by `tools/make_assets.py`). Until you import them, the game uses the simpler part-built versions.

1. In Studio, open the **Avatar** tab (or **File** menu) and click **Import 3D**.
2. Pick `assets/TideToTable_Assets.obj` from the project folder. Keep the default settings (make sure **Merge Meshes** is off) and click **Import**.
3. In the Explorer, drag the imported model into **ServerStorage** and rename it to `TideAssets`.
4. Run the Bake command (below) and save the place. Trees and rocks are rebuilt from the models; roofs pick them up on every start.

## Set up in Roblox Studio (one time)

1. Install Rojo. Easiest: install [Aftman](https://github.com/LPGhatguy/aftman), then run `aftman install` in this folder. Or download `rojo` from the [Rojo releases](https://github.com/rojo-rbx/rojo/releases/tag/v7.4.4).
2. Install the Rojo plugin in Studio: run `rojo plugin install`, or get "Rojo" from the Creator Store.
3. In Studio, create a new **Baseplate** place and save it.
4. In this folder, run `rojo serve`.
5. In Studio, open the Rojo plugin and click **Connect**. The scripts appear in ServerScriptService, StarterPlayerScripts and ReplicatedStorage.
6. Turn on saving: **Home > Game Settings > Security > Enable Studio Access to API Services** (the place must be published to Roblox first: File > Publish to Roblox).
7. Press **Play**. The first time, the island takes a few seconds to generate behind a loading screen.

## Bake the island (recommended)

Generating the island every time you press Play is slow. Bake it into your place once:

1. Make sure Rojo is connected and you are **not** playing.
2. Open **View > Command Bar** and run:
   `require(game.ServerScriptService.Server.World.WorldBuilder).Bake()`
3. Wait for "Island baked" in the Output window, then **save the place**.

Now Play starts instantly, and you can hand-edit the terrain and trees in Studio. If a future update changes the island, it will regenerate once; bake again to keep it. (Updates that change the island or seabed need a fresh bake after pulling.)

## Studio testing panel

When you play in Studio, a small panel on the left lets you skip to the next phase and switch the restaurant between Shack, Beach Grill and Seafood House. It never shows in the published game.

From now on, any change pulled from GitHub shows up live in Studio while `rojo serve` is running.

## Project layout

```
src/
  shared/       ReplicatedStorage.Shared: Config, FishData, IslandLayout, Remotes
  server/       ServerScriptService.Server
    Services/   DataService (saving), FishingService, DayCycleService,
                RestaurantService, TravelService
    World/      WorldBuilder, TerrainGenerator, Props, Flora,
                RestaurantBuilder, Builder (part helpers)
  client/       StarterPlayerScripts.Client
    Controllers/FishingController, LightingController, PhaseController,
                AmbientController
    UI/         Hud, ReelMinigame, PhaseCard, CustomizePanel, LoadingScreen, Theme
```

Balance the game in `src/shared/Config.luau` and `src/shared/FishData.luau`: day length, restaurant colours and tiers, prices, rarity odds, rod stats, bite timing and cooler size are all numbers there. Reshape the island in `src/shared/IslandLayout.luau`.

## Known limits

- Everything is built from Roblox parts; there are no custom meshes.
- No sound yet.
- Restaurant upgrades can only be previewed in Studio until money comes back with selling and cooking.
- The reel minigame result is checked for timing on the server, but the minigame itself runs on the client.
