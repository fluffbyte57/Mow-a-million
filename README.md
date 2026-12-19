# Mow A Million

A cozy Roblox incremental simulator: **mow grass, earn cash, buy better mowers, unlock bigger fields, rebirth.**

## Project layout (Rojo 7.7)

| Path | Studio location | What |
|---|---|---|
| `src/shared/Config/` | `ReplicatedStorage.MowAMillion.Config` | All balance & content: mowers, areas, upgrades, paints, retention, monetization, rebirth |
| `src/shared/Shared/` | `ReplicatedStorage.MowAMillion.Shared` | Grid math and number formatting used by client + server |
| `src/server/` | `ServerScriptService.MowAMillion` | `Main` entry + services (data, economy, grass validation, mowers, shop, retention, monetization, analytics) |
| `src/client/` | `StarterPlayerScripts.MowAMillionClient` | `Main` entry + grass rendering, effects, sound, HUD, panels, auto-mow |
| `assets/World.rbxm` | `Workspace.World` | The built map (5 areas, gates, decor, spawn) |

## Working with it

```powershell
aftman install          # installs the pinned Rojo
rojo serve              # then click Connect in the Rojo Studio plugin
rojo build -o MowAMillion.rbxl   # build a place file from the repo
```

Editing in Studio instead? Keep the Rojo plugin connected (two-way sync is off by default), or copy changes back into `src/`.

## Spawn plaza

- **Mower Dealership** (east): every mower on a spinning podium; walk up and use the prompt to buy or equip. Built at runtime by `PlazaService` from `Config/Mowers` into the `Spot1..12` parts.
- **Farmer's Market** (west): Farmer Fern opens the upgrade panel; the three crates are upgrade prompts. Mower and upgrade purchases only work within 45 studs of each shop.
- **Leaderboards** (south): this-server board (richest players) and a global board (most money earned, all time) with avatar statues of the top 3. Global scores are in OrderedDataStore `MowAMillion_Money` (lifetime cash), keyed by UserId, so you can also register it as Roblox's built-in Global leaderboard in Creator Hub.

## Grass bag & selling

Mowing fills your grass bag instead of paying instantly (HUD meter under the cash). When it's full you stop mowing until you walk onto a **ðŸ’° sell pad** â€” one at the entrance of every area (`Workspace.World.SellStations`, handled by `SellService`). Capacity = `Progression.Bag.base * growth ^ level`; buy the **Bigger Grass Bag** upgrade at the Farmer's Market. Auto-Mow walks to the sell pad on its own.

## Before publishing

1. **Monetization IDs** â€“ live. Published as universe `10790992652`; the 5 game passes and 6 developer products in `src/shared/Config/Monetization.luau` are real. Add icons for them in Creator Hub. A new item can use `id = 0` until it exists.
2. **Data stores** â€“ work once the place is published (Game Settings > Security > Studio Access to API Services for Studio testing).
3. Optional: set `Workspace.PlayerScriptsUseInputActionSystem` = Enabled and pick the Character Controller Library in Avatar Settings.

Studio-only helpers (never active in live servers): `STUDIO_TEST_GRANTS` in Monetization config and the `DebugCash` request.
