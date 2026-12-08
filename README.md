# Engage

Battleships, in space. Place a fleet of six ships (a carrier, a support ship, two destroyers and two scouts) on an
18 x 12 grid, then trade shots with the enemy until one fleet is gone.

This is the Godot 4.6 version, built on the [Thicket SDK](https://github.com/RhemaGames/thicket_sdk)
(`addons/thicket_sdk`, a submodule). The older Qt version is in [`legacy-qt/`](legacy-qt/) for reference.

## Playing

- **Play the computer.** It hunts around its hits.
- **Play online.** Both players log in and join the same lobby name. The battle is an S2P match: a Thicket node runs
  Engage's server build (this same game, headless, from the `Linux server` export preset) and keeps the battle, so
  neither player can see the other's fleet. The first player in (seat 0) chooses the map.

Click a cell to place a ship or fire; click a placed ship to pick it up again. **R** (or Y on a controller) turns a
ship. Arrows or the d-pad move over a grid; Enter or A places or fires.

## Thicket features

| Feature | Where |
|---|---|
| Log in and sign up | `components/login_panel.gd` |
| Network multiplayer: lobby, then an S2P match on a node-hosted server | `main.gd` (`lobby_join` with mode `s2p`, `match_ready`, `serve_match`), `game/match.gd` (RPCs) |
| Tournament mode from shared config: best of N rounds, its own high scores | `tools/make_config.gd` (`tournament`, `tournament_rounds`), `main.gd` (`apply_settings`) |
| Paid add-on: the Nebula pack, three maps with asteroids | `game/maps.gd` (`ITEM_REF`), `main.gd` (store screen, `get_entitlements`) |
| High scores: against the computer, online and tournament | `main.gd` (`submit`, `request_scores`) |
| Achievements | `main.gd` (`ACHIEVEMENTS`) |

**Tournament mode** is a location's choice: on an arcade the game reads the location's settings
(`request_app_settings`), set in Thicket-mgr. Elsewhere it's the default in `thicket_config.dat` (off).

**The Nebula pack** is a product of kind `item` with ref `com.vagueentertainment.engage/nebula_pack`; set it up on the
Dashboard. Once bought it's an entitlement of the buyer's account, and its maps can be picked. Online, the player who
chooses the map needs the pack; the other plays it anyway.

**Achievements** (declare them on the Dashboard with these keys): `first_victory`, `sharpshooter` (40 shots or
fewer), `online_victory`, `tournament_champion`, `nebula_explorer` (a win on a Nebula map).

`tools/make_config.gd` writes the game's identity, shared options and store text into `thicket_config.dat`:

    godot --headless --path . -s tools/make_config.gd

## Tests

    GODOT=/path/to/godot tests/run.sh       # headless checks: rules, the server's rules, the scene
    GODOT=/path/to/godot tests/net_test.sh  # a whole battle over ENet: a server and two players, three processes
    GODOT=/path/to/godot tests/screens.sh   # the screens as PNGs

## Credits

Vague Entertainment.
