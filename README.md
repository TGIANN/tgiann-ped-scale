# Fivem Character Scaling Script

Adjust your players’ height and weight dynamically using the native `SetEntityMatrix`.

Licensed under the [GPL-3.0](LICENSE). Free to use, change and share, also on paid servers.

Get it free on [tgiann.com](https://www.tgiann.com/package/fivem-ped-scale); it reaches your [Cfx.re Portal](https://portal.cfx.re) as an asset.

## Features

- **Height & Weight Adjustment**  
  Uses `SetEntityMatrix` to change a ped’s height and width.
- **Admin‑Only Commands by Default**  
  All commands are restricted to admins out of the box (can be enabled for everyone via config).
- **Full Sync**  
  Changes are synchronized across all connected players.
- **High Performance**  
  Optimized for minimal impact on client tick rate.

## Known Issues

Because this relies on the native `SetEntityMatrix`, you may encounter:

- **Unchanged Hitbox**  
  The character’s collision bounds remain at the original size.
- **Animation Glitches**  
  During certain animations the ped may briefly revert to its default size.
- **In‑Vehicle Reversion**  
  While inside a vehicle, the character may snap back to its original dimensions.
- **Weight Scaling Limitations**  
  Increasing the weight scale can introduce more severe visual glitches.

## Requirements

- [ox_lib](https://github.com/overextended/ox_lib) and [oxmysql](https://github.com/overextended/oxmysql).

## Installation

1. Download `tgiann-ped-scale.zip` from the [latest release](../../releases/latest) and put `tgiann-ped-scale` in
   your resources folder.
2. Import `tgiann-ped-scale/sql.sql` into your database.
3. Add `ensure tgiann-ped-scale` to your `server.cfg`, after `ox_lib` and `oxmysql`.
4. Restart your FiveM server.

Settings are in `tgiann-ped-scale/configs/config.lua`.

## Exports

Server side, the size the server set for a player (`1.0` when it is not changed):

```lua
local scale = exports['tgiann-ped-scale']:GetPlayerScale(source) -- { height = 1.2, weight = 1.0 }
```

The same value is in the player state bag `tgiann:pedScale:weightHeight` (`nil` at normal size) for client code. On
the server read the export: a client can write its own state bag.

## Contributing

Issues and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Code: [GPL-3.0](LICENSE). You may use, change and share it, also on paid servers; a version you share must stay open
source under the same license.

## Images

<img width="1920" height="1080" alt="Ekran görüntüsü 2025-07-15 155141" src="https://github.com/user-attachments/assets/dd270736-064c-49c7-a590-5b796bc9ae55" />

<img width="1920" height="1080" alt="Ekran görüntüsü 2025-07-15 155217" src="https://github.com/user-attachments/assets/7087a333-2f4c-48da-aaa3-7d0e815796ad" />

<img width="1920" height="1080" alt="Ekran görüntüsü 2025-07-15 155251" src="https://github.com/user-attachments/assets/b93245ea-2b19-4dba-a54c-921c448cacd6" />

<img width="1920" height="1080" alt="Ekran görüntüsü 2025-07-15 155354" src="https://github.com/user-attachments/assets/ff0f9844-2c04-4c2b-8995-814c997b8b88" />
