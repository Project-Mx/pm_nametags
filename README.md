# GTA Nametags

A comprehensive nametag system for FiveM servers using ESX framework. Displays player names, IDs, ages, and heights above player heads with support for marking, friend systems, and meeting mechanics.

## Features

- **Dynamic Nametags**: Display player names, IDs, ages, and heights above player heads
- **Toggle Controls**: Enable/disable all nametags or your own nametag
- **Player Marking System**: Mark players as red (enemies) or blue (friends)
- **Meeting System**: Request to meet players to reveal their names
- **Mask Integration**: Automatic integration with prodigy-chat mask system
- **Damage Indicators**: Visual feedback when players take damage
- **Camera-Aware Positioning**: Nametags adjust based on camera perspective
- **Stream Distance Optimization**: Only renders nametags within configured distance

## Dependencies

- [es_extended](https://github.com/esx-framework/esx_core)
- [oxmysql](https://github.com/overextended/oxmysql)
- [ox_lib](https://github.com/overextended/ox_lib)

## Installation

1. Place the resource in your `resources` folder
2. Add the resource to your `server.cfg`:
   ```
   ensure gta_nametags
   ```
3. Run the database SQL file (`database.sql`) to add required columns
4. Configure the stream distance in `shared.lua` if needed

## Configuration

### Stream Distance

Edit `shared.lua` to adjust the maximum distance nametags are visible:

```lua
STREAM_DISTANCE = 6.0  -- Distance in meters
```

## Commands

| Command | Description | Arguments |
|---------|-------------|-----------|
| `/toggleallnames` | Toggle all player nametags on/off | None |
| `/selfnametag` | Toggle your own nametag on/off | None |
| `/toggleid` | Toggle player ID display on nametags | None |
| `/mark [player_id]` | Mark a player as red on nametags | `player_id` - The ID of the player to mark |
| `/unmark [player_id]` | Remove mark from a player | `player_id` - The ID of the player to unmark |
| `/friend [player_id]` | Add a player as friend (blue nametag) | `player_id` - The ID of the player to add as friend |
| `/unfriend [player_id]` | Remove friend status from a player | `player_id` - The ID of the player to remove from friends |
| `/meet [player_id]` | Request to meet a player | `player_id` - The ID of the player to request a meeting with |

## Meeting System

The meeting system allows players to request to meet other players. When a meeting is accepted:
- Both players can see each other's names (even if they haven't met before)
- Meeting status is saved persistently using KVP storage
- Players can accept/deny meeting requests using keybinds:
  - **Y** - Accept meeting request
  - **X** - Deny meeting request

## Player Marking System

Players can mark other players with different colors:
- **Red**: Marked players (enemies)
- **Blue**: Friend players
- **White**: Default/unmarked players

Marking and friend status is per-player and persists during the session.

## Integration

### Prodigy-Chat Mask System

This resource automatically integrates with the `prodigy-chat` resource's mask system:
- When a player wears a mask, their name is replaced with the masked name
- Mask state changes are automatically synced
- Works seamlessly with the meeting system

## Database

The resource requires the following columns in the `users` table:
- `height` (VARCHAR(50)) - Player height in feet and inches format (e.g., "5'8\"")
- `age` (INT) - Player age in years

These columns are automatically created on resource start if they don't exist.

## Exports

### Client Exports

- `setMyNameVisible(state)` - Set your own nametag visibility
- `getMyNameVisible()` - Get your own nametag visibility state
- `setNamesVisible(state)` - Set all nametags visibility
- `isNamesVisible()` - Get all nametags visibility state

### Server Exports

- `getPlayerHeight(player)` - Get player height
- `getPlayerAge(player)` - Get player age
- `getPlayerMaskedName(player)` - Get player masked name (if applicable)

## License

This resource is part of the Project-M GTAW Series 2025 server base.

## Support

For support, visit: https://discord.gg/rxhz2EMQSX

