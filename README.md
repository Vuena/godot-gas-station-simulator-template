# Godot 4 Gas Station Simulator Template

A free, small first-person gas station simulator for **Godot 4**: cars pull up to the pump, you take the nozzle and fill them, take their payment at the till, and order fuel when the underground tank runs low. Plain GDScript (MIT) and free CC0 low-poly gas station models and cars, so you can copy anything into your own game.

**Open `project.godot` in Godot 4.x and press F5.** No addons, no C#.

![Demo: a muscle car rolls into bay A, the attendant takes the nozzle, fills it with 31 litres while the fuel gauge climbs, takes the 55 dollar payment at the kiosk till, orders fuel for the tank, and a police car and an ice cream van pull in](docs/demo.gif)

*(Recorded with `tools/record.sh`: the real game, driven by a small autopilot script.)*

## What it does

- **Cars.** Toy cars roll in every 8-14 seconds, one per bay, and stop with their fuel cap right beside the pump. Each driver wants 15-50 litres, shown on a floating sign. Bay A cars drive in from the left, bay B cars from the right, so one pump with two sides serves both.
- **Pump.** Look at it and press **E** to take the nozzle: the pump's own nozzle disappears, a hose runs from the pump to your hand and sags in the middle. **E** again (or **Q** from anywhere) hangs it back.
- **Filling.** With the nozzle in your hand, look at the car's fuel cap and **hold E**: 10 litres a second go from the tank into the car, with a fuel gauge at the top of the screen. When the car is full the nozzle goes back by itself and the driver waits to pay.
- **Till.** Stand at the kiosk window and press **E**: the driver who has waited longest pays (1.80 dollars a litre), the money goes up and the car drives off.
- **Underground tank.** Every litre you pump leaves it. Its fill cover is in the forecourt floor: press **E** (hold to keep going) to have the tanker bring 25 litres for 25 dollars at cost. If the tank runs dry in the middle of a fill the driver pays for what he got; with an empty tank the next car gives up and leaves unhappy. Drivers also leave if you keep them waiting for 70 seconds.
- **First-person controller** with mouse look (click to capture the mouse, Esc to free it), walk and run.
- **HUD** built in code: money, served and unhappy drivers, the tank gauge, a fuel gauge for the car you are filling, a crosshair that lights up on usable things, a prompt that says what E will do, the nozzle in your hand, short messages, a controls panel.
- **A headless smoke test** that plays the whole loop through the real crosshair ray and input actions.

About 1,700 lines of commented, typed GDScript, the smoke test included. The forecourt (ground, island, kiosk building, lights) is built in code from a few CC0 pieces, so the only files you import are 15 `.glb` models and one font.

![Screenshot: filling a muscle car: the gauge at the top reads 24 of 31 litres, the prompt reads Hold to fill, the nozzle is in the attendant's hand next to the car's fuel cap](docs/screenshot.png)

![Screenshot: the pump on its island under the canopy; the prompt reads Take the nozzle; both hoses hang on the pump](docs/screenshot-2.png)

![Screenshot: the forecourt seen from the kiosk side: a police car in bay A and an ice cream van in bay B wait at the pump, each with a litres sign above it](docs/screenshot-3.png)

## Run it

1. Install **Godot 4.x** from [godotengine.org](https://godotengine.org/download). Tested with **Godot 4.7.2**. It only uses long-standing 4.x features, so 4.3 and newer should work, but I have not tried older versions.
2. Clone or download this repo.
3. In the Project Manager choose **Import**, pick `project.godot`, open it and press **F5**. Click the game window once to look around with the mouse.

The project uses the *Forward+* renderer (desktop). The first import takes a few seconds.

### Controls

| Input | Action |
| --- | --- |
| `W A S D` / arrow keys | Move |
| Mouse | Look (click the window first; `Esc` frees the mouse) |
| `E` or left click | Use what is under the crosshair: take the nozzle, fill a car, take a payment, order fuel |
| Hold `E` / left button on a car or the tank cover | Keep filling / ordering |
| `Q` | Hang the nozzle back |
| `Shift` | Run |
| `H` | Hide the controls panel |

First steps: when a car stops at the pump, press **E** at the pump to take the nozzle, then hold **E** on the car's round fuel cap.

## How it works

```
scenes/main.tscn        Main (main.gd): Station, Cars, Player, HUD
scenes/player.tscn      CharacterBody3D, Head/Camera3D, Hand (the nozzle in your hand)
scripts/fuel.gd         the data tables: the fuel (price, cost, tank size) and the cars (model, cap, litres)
scripts/station.gd      builds the forecourt: ground, island, canopy, kiosk, signs; the two bays
scripts/pump.gd         the pump: take / hang the nozzle, the sagging hose
scripts/car.gd          DRIVING_IN / WAIT_FUEL / WAIT_PAY / LEAVING, the fuel cap, the litres sign
scripts/tank.gd         the underground tank and its fill cover (order fuel)
scripts/register.gd     the kiosk till: takes the payment of the car that waited longest
scripts/player.gd       first-person controller, crosshair ray, the nozzle in hand
scripts/interact.gd     the small "usable thing" contract (prompt / can_use / use)
scripts/hud.gd          money, tank, fuel gauge, crosshair, prompt, messages, controls
scripts/main.gd         money, car arrivals
scripts/input_setup.gd  registers the input actions in code (change the table to rebind)
scripts/autopilot.gd    scripted demo used only for recording the GIF (`--autopilot`)
tools/smoke_test.gd     headless test; tools/record.sh re-records the GIF and screenshots
```

Anything the crosshair can use follows one tiny contract (`scripts/interact.gd`): it adds an invisible box on the *interact* physics layer with `Interact.add_body()`, and has three methods, `prompt(player)`, `can_use(player)` and `use(player)`. If it also has `repeat_seconds()`, holding E calls `use()` that often (the car and the tank cover do). Pump, car, tank and till all use this; a car wash button or a vending machine would too.

### Extend it

- **Another car:** add the `.glb` to `assets/cars/` (nose to +Z, origin at the bottom middle) and one entry to `Fuel.CARS` (size, fuel cap position, litres). It joins the traffic by itself.
- **Prices and balance:** `Fuel.FUEL` holds the price per litre, what a litre costs you, the tank size, the start level and the delivery size.
- **A second fuel (diesel):** give `Fuel.FUEL` a second entry, give each car a `fuel` key and keep one `Tank` per fuel. The pump would need a grade button.
- **Shop, car wash, upgrades, a day cycle, saving:** none of these are in here on purpose. `main.gd` holds the money and the counters; that is the place to start.

### Tests

```bash
# imports the project and runs the main scene for a few seconds; should print no errors
godot --headless --path . --quit-after 300

# the smoke test: prints one "ok" line per check and "SMOKE TEST: PASSED"
godot --headless --fixed-fps 60 --path . --script res://tools/smoke_test.gd
```

## Assets and licences

- **Code** (`scripts/`, `scenes/`, `tools/`, `project.godot`): MIT, see [LICENSE](LICENSE).
- **3D models and textures** in `assets/`: **CC0 1.0 (public domain)**, see [assets/LICENSE-ASSETS.txt](assets/LICENSE-ASSETS.txt). Use them for anything, commercial included, no credit needed. One photo texture (asphalt) comes from Poly Haven (also CC0) and is credited in that file. The 11 station models are a small cut of my Gas Station Simulator Kit and are released as CC0 inside this template; the 4 cars come from my free CC0 toy cars pack.
- **Font** `assets/fonts/Fredoka-Bold.ttf`: SIL Open Font License 1.1, see [assets/fonts/OFL.txt](assets/fonts/OFL.txt).

**Honest note:** I (Vuena) made these models myself with my own procedural Blender Python code, which I wrote with AI help. The meshes and textures are not AI-generated. This template's code was also written with AI assistance, then tested by running it (the smoke test above).

## More

This is a small free starter. The full **Gas Station Simulator Kit** has 76 models: pumps (modern, retro, dual, diesel), canopies, a kiosk with shelves, fridges and a coffee machine, a car wash, EV chargers, a tyre and service bay, road markings, signs and products, for Unity, Unreal, Godot, GLB and FBX: https://vuena.itch.io/gas-station-simulator-kit

Free CC0 models: [Vuena Free Mega Starter](https://vuena.itch.io/vuena-free-mega-starter). All my assets: https://vuena.itch.io

If you make something with this, I would love to see it.
