# Tide to Table

A Roblox game: catch sea life by day, run a seafood business by night.
Design doc: https://claude.ai/artifact/T5ogMNHe1C1PAZJkY45cix

## Phase 1: fishing core (this version)

- A test island built from code: sea, beach, grass, rocks, palm trees, a dock with lanterns, and a Fish Market stall.
- High-quality lighting: Future lighting, atmosphere, bloom, sun rays, colour grading, clouds.
- A bamboo fishing rod given to every player.
- Fishing: hold to charge a cast (timing the power bar matters), wait for a bite, click fast to hook, then win the reel minigame.
- 8 species across 5 rarities, each with its own size range, price and fight style.
- A 10-slot cooler. Sell everything at the Fish Market for money.
- Money, cooler and a catch journal save between sessions.

## Controls

| Action | PC | Mobile | Console |
| --- | --- | --- | --- |
| Equip rod | 1 | Tap the rod | D-pad |
| Charge and cast | Hold and release left click | Hold and release on screen | Hold and release R2 |
| Hook a bite | Click | Tap | R2 |
| Reel | Hold left click | Hold screen | Hold R2 or A |
| Sell | Walk to the Fish Market, hold E | Tap the prompt | Hold X |

Aim the cast by turning the camera toward open water.

## Set up in Roblox Studio (one time)

1. Install Rojo. Easiest: install [Aftman](https://github.com/LPGhatguy/aftman), then run `aftman install` in this folder. Or download `rojo` from the [Rojo releases](https://github.com/rojo-rbx/rojo/releases/tag/v7.4.4).
2. Install the Rojo plugin in Studio: run `rojo plugin install`, or get "Rojo" from the Creator Store.
3. In Studio, create a new **Baseplate** place and save it.
4. In this folder, run `rojo serve`.
5. In Studio, open the Rojo plugin and click **Connect**. The scripts appear in ServerScriptService, StarterPlayerScripts and ReplicatedStorage.
6. Turn on saving: **Home > Game Settings > Security > Enable Studio Access to API Services** (the place must be published to Roblox first: File > Publish to Roblox).
7. Press **Play**. The island is generated when the game starts, and the default baseplate is removed automatically.

From now on, any change pulled from GitHub shows up live in Studio while `rojo serve` is running.

## Project layout

```
src/
  shared/       ReplicatedStorage.Shared: Config, FishData, Remotes
  server/       ServerScriptService.Server
    Services/   DataService (saving), FishingService, ShopService
    World/      WorldBuilder (the Phase 1 test island)
  client/       StarterPlayerScripts.Client
    Controllers/FishingController
    UI/         Hud, ReelMinigame, Theme
```

Balance the game in `src/shared/Config.luau` and `src/shared/FishData.luau`: prices, rarity odds, rod stats, bite timing and cooler size are all numbers there.

## Known Phase 1 limits

- Fish, food and buildings are simple shapes; detailed models come later (Phase 7 polish, or your own models).
- No sound yet.
- The reel minigame result is checked for timing on the server, but the minigame itself runs on the client.
