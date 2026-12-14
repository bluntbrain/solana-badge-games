# Solana Badge Games

Fourteen small games for the Solana Breakpoint 2026 badge. The badge is an ESP32-C5 board that runs [Solana OS](https://github.com/solana-foundation/solana-os), and every game here is a Solana OS Lua app.

Each game is one folder with a `main.lua` and an `app.json` manifest, plus an `art/` folder when the game draws an image. This is the same layout the badge's App Store installs into `/sdcard/hh/apps/<id>/`.

## Install a game

You need a badge with a microSD card and Solana OS 0.5.0 or later.

1. Open the app submit page on the badge website. It is described in the Solana OS [Lua API docs](https://github.com/solana-foundation/solana-os/blob/main/docs/LUA_API.md#develop-and-publish).
2. Drop one folder from `games/` onto the editor. The `app.json` fills in the form.
3. Press **Try in emulator** to play it in the browser, or **Run on badge** to copy it onto a badge over USB. Run on badge needs desktop Chrome or Edge.

You can also copy the files over the serial console with the `lua` commands in the same docs.

## Controls

The badge has a d-pad (UP, DOWN, LEFT, RIGHT), a SELECT button and a BACK button. Every game starts with SELECT, BACK quits to the home screen, and every game keeps your best score on the badge.

## The games

| Game | What you do | Controls |
|---|---|---|
| [Buy The Dip](games/buy-the-dip) | You get $1000 and 60 seconds. Buy low and sell high on a live chart. | SELECT buys, SELECT again sells |
| [ETH Killer](games/eth-killer) | Fly the Solana ship and blast the gas fees before they land on users. A meme game. | LEFT and RIGHT fly, hold SELECT to fire |
| [Laser Eyes](games/laser-eyes) | Laser the bears across four rows before they cross the line. | UP and DOWN move, SELECT fires |
| [Mert's RPC Rush](games/mert-rpc-rush) | Requests fall down four lanes. Serve each one as it reaches the line, or the RPC goes down. A rhythm game and a fan parody. | The d-pad direction of each lane |
| [Proof of Memory](games/proof-of-memory) | Watch the pads and LEDs light up, then repeat the pattern. | The d-pad repeats it |
| [Restart The Chain](games/restart-the-chain) | The eight LEDs are validators. Restart them as they go offline. Three down at once and the chain halts. | LEFT and RIGHT pick one, SELECT restarts it |
| [Rug Smash](games/rug-smash) | Smash the rugs before they get pulled. Do not hit the builders. | The d-pad hits the pad a rug is on |
| [Slot Leader](games/slot-leader) | A light races across six slots and the LEDs. Press when it is on your slot to produce a block. | SELECT |
| [Sombra Shadow Run](games/sombra-shadow-run) | Sneak your token past the chain-analytics spotlights into the shielded pool. | The d-pad moves, SELECT shields you for a moment |
| [Spout Catch](games/spout-catch) | The Spout whale catches green stock candles and dodges the red ones. | LEFT and RIGHT move the whale |
| [Stake Stack](games/stake-stack) | Drop the sliding block on the tower. Only the part that overlaps stays. Miss and you get slashed. | SELECT |
| [To The Moon](games/to-the-moon) | Tap to boost your rocket through the gaps between red candles. | SELECT or UP boosts |
| [Toly Chase](games/toly-chase) | Chase toly around the venue for selfies before security stops you. A fan parody. | The d-pad moves |
| [Wen Lambo](games/wen-lambo) | Switch lanes, dodge the dips and the rugs, and grab coins. | UP and DOWN switch lanes |

## Screenshots

Each game on its title screen and in play. These were taken in the Solana OS 2.5.1 browser emulator on 14 Dec 2026. The badge screen is 320 by 240 pixels.

<table>
<tr><td><a href="games/buy-the-dip"><b>Buy The Dip</b></a></td><td><img src="screenshots/buy-the-dip-title.png" width="320" alt="Buy The Dip title screen"></td><td><img src="screenshots/buy-the-dip-play.png" width="320" alt="Buy The Dip in play"></td></tr>
<tr><td><a href="games/eth-killer"><b>ETH Killer</b></a></td><td><img src="screenshots/eth-killer-title.png" width="320" alt="ETH Killer title screen"></td><td><img src="screenshots/eth-killer-play.png" width="320" alt="ETH Killer in play"></td></tr>
<tr><td><a href="games/laser-eyes"><b>Laser Eyes</b></a></td><td><img src="screenshots/laser-eyes-title.png" width="320" alt="Laser Eyes title screen"></td><td><img src="screenshots/laser-eyes-play.png" width="320" alt="Laser Eyes in play"></td></tr>
<tr><td><a href="games/mert-rpc-rush"><b>Mert's RPC Rush</b></a></td><td><img src="screenshots/mert-rpc-rush-title.png" width="320" alt="Mert's RPC Rush title screen"></td><td><img src="screenshots/mert-rpc-rush-play.png" width="320" alt="Mert's RPC Rush in play"></td></tr>
<tr><td><a href="games/proof-of-memory"><b>Proof of Memory</b></a></td><td><img src="screenshots/proof-of-memory-title.png" width="320" alt="Proof of Memory title screen"></td><td><img src="screenshots/proof-of-memory-play.png" width="320" alt="Proof of Memory in play"></td></tr>
<tr><td><a href="games/restart-the-chain"><b>Restart The Chain</b></a></td><td><img src="screenshots/restart-the-chain-title.png" width="320" alt="Restart The Chain title screen"></td><td><img src="screenshots/restart-the-chain-play.png" width="320" alt="Restart The Chain in play"></td></tr>
<tr><td><a href="games/rug-smash"><b>Rug Smash</b></a></td><td><img src="screenshots/rug-smash-title.png" width="320" alt="Rug Smash title screen"></td><td><img src="screenshots/rug-smash-play.png" width="320" alt="Rug Smash in play"></td></tr>
<tr><td><a href="games/slot-leader"><b>Slot Leader</b></a></td><td><img src="screenshots/slot-leader-title.png" width="320" alt="Slot Leader title screen"></td><td><img src="screenshots/slot-leader-play.png" width="320" alt="Slot Leader in play"></td></tr>
<tr><td><a href="games/sombra-shadow-run"><b>Sombra Shadow Run</b></a></td><td><img src="screenshots/sombra-shadow-run-title.png" width="320" alt="Sombra Shadow Run title screen"></td><td><img src="screenshots/sombra-shadow-run-play.png" width="320" alt="Sombra Shadow Run in play"></td></tr>
<tr><td><a href="games/spout-catch"><b>Spout Catch</b></a></td><td><img src="screenshots/spout-catch-title.png" width="320" alt="Spout Catch title screen"></td><td><img src="screenshots/spout-catch-play.png" width="320" alt="Spout Catch in play"></td></tr>
<tr><td><a href="games/stake-stack"><b>Stake Stack</b></a></td><td><img src="screenshots/stake-stack-title.png" width="320" alt="Stake Stack title screen"></td><td><img src="screenshots/stake-stack-play.png" width="320" alt="Stake Stack in play"></td></tr>
<tr><td><a href="games/to-the-moon"><b>To The Moon</b></a></td><td><img src="screenshots/to-the-moon-title.png" width="320" alt="To The Moon title screen"></td><td><img src="screenshots/to-the-moon-play.png" width="320" alt="To The Moon in play"></td></tr>
<tr><td><a href="games/toly-chase"><b>Toly Chase</b></a></td><td><img src="screenshots/toly-chase-title.png" width="320" alt="Toly Chase title screen"></td><td><img src="screenshots/toly-chase-play.png" width="320" alt="Toly Chase in play"></td></tr>
<tr><td><a href="games/wen-lambo"><b>Wen Lambo</b></a></td><td><img src="screenshots/wen-lambo-title.png" width="320" alt="Wen Lambo title screen"></td><td><img src="screenshots/wen-lambo-play.png" width="320" alt="Wen Lambo in play"></td></tr>
</table>

## Notes

- These are fan-made games, not official Solana Foundation apps. Mert's RPC Rush and Toly Chase are parodies of real people in the Solana community, made in good fun.
- ETH Killer, Buy The Dip and the other market games are jokes, not financial advice.
- Every game uses only the `led` permission. None of them use the network, the radio or a wallet.

## License

MIT. See [LICENSE](LICENSE).
