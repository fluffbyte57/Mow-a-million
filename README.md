# 🌱 Mow A Million

**Mow grass. Earn cash. Upgrade your mower. Become a mowing millionaire.**

Mow A Million is a cozy Roblox incremental simulator built around a simple, satisfying progression loop: cut grass, fill your bag, sell your harvest, buy better equipment, unlock new areas, and keep growing.

## Screenshots

### Noob → Pro → God
<img width="200" height="200" alt="From Sad Mower to Millionaire" src="https://github.com/user-attachments/assets/f357c33e-180e-417e-b1af-645bf4e696c8" />

### Game thumbnail
<img width="500" height="250" alt="Noob to God_ Lawn Mowing Upgrade" src="https://github.com/user-attachments/assets/d322d1e9-cd70-42ed-bab9-fab536529db5" />

## Gameplay

- **Mow grass** to fill your grass bag.
- **Sell your grass** at the sell stations to earn cash.
- **Upgrade your equipment** and improve your mowing progression.
- **Unlock new areas** with more valuable grass.
- **Rebirth** to continue progressing with permanent bonuses.
- **Automate mowing** with the Auto-Mow feature.

## Project layout

Built with **Rojo 7.7**.

| Path | Studio location | What |
|---|---|---|
| `src/shared/Config/` | `ReplicatedStorage.MowAMillion.Config` | Balance and content configuration: mowers, areas, upgrades, paints, retention, monetization, and rebirth |
| `src/shared/Shared/` | `ReplicatedStorage.MowAMillion.Shared` | Shared grid math and number formatting |
| `src/server/` | `ServerScriptService.MowAMillion` | Main entry point and services for data, economy, grass validation, mowers, shop, retention, monetization, and analytics |
| `src/client/` | `StarterPlayerScripts.MowAMillionClient` | Main entry point, grass rendering, effects, sound, HUD, panels, and Auto-Mow |
| `assets/World.rbxm` | `Workspace.World` | Built world containing five areas, gates, decorations, and spawn |

## Working with the project

```powershell
aftman install
rojo serve
```

Then click **Connect** in the Rojo Studio plugin.

To build a place file:

```powershell
rojo build -o MowAMillion.rbxl
```

If you edit directly in Studio, keep the Rojo plugin connected. Two-way sync is off by default, so copy Studio changes back into `src/` as needed.

## Spawn plaza

- **Mower Dealership (east):** Mowers are displayed on spinning podiums. Walk up and use the prompt to buy or equip one. `PlazaService` builds the dealership at runtime from `Config/Mowers` into the `Spot1..12` parts.
- **Farmer's Market (west):** Farmer Fern opens the upgrade panel, and the three crates provide upgrade prompts. Mower and upgrade purchases only work within 45 studs of the relevant shop.
- **Leaderboards (south):** Includes a this-server richest-player board and a global all-time money-earned board, with avatar statues for the top three players.

The global leaderboard uses the OrderedDataStore `MowAMillion_Money` (lifetime cash), keyed by UserId. It can also be registered as a Roblox built-in Global leaderboard in Creator Hub.

## Grass bag and selling

Mowing fills the player's grass bag instead of paying instantly. The HUD meter beneath the cash display shows the current bag amount.

When the bag is full, mowing stops until the player reaches a **💰 sell pad**. There is one at the entrance of every area, under `Workspace.World.SellStations`, handled by `SellService`.

Bag capacity is calculated as:

```text
Progression.Bag.base * growth ^ level
```

The **Bigger Grass Bag** upgrade is available at the Farmer's Market. Auto-Mow can walk to the sell pad automatically.

## Before publishing

1. **Monetization IDs:** The experience is published as universe `10790992652`. The five game passes and six developer products in `src/shared/Config/Monetization.luau` are real IDs. Add their icons in Creator Hub. New items can use `id = 0` until they exist.
2. **Data stores:** Data stores work once the place is published. For Studio testing, enable **Game Settings → Security → Studio Access to API Services**.
3. **Optional input setting:** Set `Workspace.PlayerScriptsUseInputActionSystem` to `Enabled` and choose the Character Controller Library in Avatar Settings if desired.

Studio-only helpers (never active in live servers): `STUDIO_TEST_GRANTS` in Monetization config and the `DebugCash` request.

## Built with

- Roblox Studio
- Luau
- Rojo 7.7

---

*Thanks for checking out Mow A Million!*
