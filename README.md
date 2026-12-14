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

## Notes

- These are fan-made games, not official Solana Foundation apps. Mert's RPC Rush and Toly Chase are parodies of real people in the Solana community, made in good fun.
- ETH Killer, Buy The Dip and the other market games are jokes, not financial advice.
- Every game uses only the `led` permission. None of them use the network, the radio or a wallet.

## License

MIT. See [LICENSE](LICENSE).
