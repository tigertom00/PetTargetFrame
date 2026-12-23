# PetTargetFrame

A small unit frame for your pet's target, built for **World of Warcraft: Forever** (interface `16001`). It copies its size, bar texture, font and colors from EllesmereUI's pet frame, and also works without EllesmereUI.

- Shows the name, health bar and health percentage of whatever your pet is targeting
- Hidden when your pet has no target
- Left-click to target, right-click for the unit menu

## Installation

- **With [WowUp](https://wowup.io):** choose **Get Addons**, then **Install from URL**, and paste `https://github.com/tigertom00/PetTargetFrame`. WowUp then keeps it up to date.
- **By hand:** download the zip of the [latest release](https://github.com/tigertom00/PetTargetFrame/releases/latest) and unpack it in `World of Warcraft/_forever_/Interface/AddOns/`.

Restart the game if it's running, as it only finds new addons when it starts.

## Commands

| Command | Effect |
|---|---|
| `/ptf` | Show the command list |
| `/ptf unlock` | Show a box you can drag to move the frame |
| `/ptf lock` | Hide the box |
| `/ptf size 136 25` | Set width and height |
| `/ptf reset` | Back to the default size, just above the pet frame |
| `/ptf on` / `/ptf off` | Turn the frame on or off |

None of these work in combat.

## License

MIT, see [LICENSE](LICENSE).
