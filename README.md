# Mario Game - 8086 Assembly Project

## Description
A Mario game made in 8086 Assembly Language with NASM. It runs in DOSBox.

## Objectives
- Practice 8086 assembly programming.
- Use procedures, interrupts, memory and graphics.
- Work as a two-member team.

## Technologies
- 8086 Assembly Language
- NASM
- DOSBox
- VS Code and GitHub

## Game Features
- Mario can move, run and jump.
- Goombas and Koopas move in the level.
- Mario can collect coins and power-ups.
- Blocks, shells and collisions are included.
- The game has a score, lives and timer.
- Title, pause, win and game-over screens are included.
- Level 2 follows Level 1. Press ENTER on the Level Complete screen to continue. Score, coins and lives are kept.

## Team Members
- Member 1: 25F0066
- Member 2: 25F0072

## Project Files
```text
Mario-Game/
|-- Gameplay.asm
|-- levels.asm
|-- README.md
|-- .gitignore
```

## Work Division
### Member 1 - Gameplay.asm - 25F0066
- Main program and game start/end.
- Keyboard and timer interrupts.
- Sprite, text and screen drawing.
- Game screen and status bar.

### Member 2 - levels.asm - 25F0072
- Drawing support and frame buffer.
- Collision checking and Mario movement.
- Enemies, shells, blocks and power-ups.
- Score, level and game-state logic.
- Level 2 map, enemies and loading (end of member2.asm).

## Build
Keep both ASM files in the same folder. Open that folder in the VS Code terminal and run:

```bash
nasm -f bin Gameplay.asm -o MARIO.COM
```

Only assemble `Gameplay.asm`. It includes `levels.asm` automatically.

## Run in DOSBox
Change the path to your project folder:

```text
mount c C:\Mario-Game
c:
MARIO.COM
```

## How the Files Work
`Gameplay.asm` has the only program entry and `org 100h`. At the end, it has:

```asm
%include "levels.asm"
```

NASM reads both files and makes one `MARIO.COM` program. Do not assemble `levels.asm` alone. Keep both files in the same folder.

