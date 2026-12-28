# Cymunk

[![Build](https://github.com/kivy/cymunk/actions/workflows/build.yml/badge.svg)](https://github.com/kivy/cymunk/actions/workflows/build.yml)

**Cymunk is a 2D physics library for Python.** It works out how things fall,
bounce, slide, roll and swing, so your game doesn't have to.

It only does the physics. You draw the result with whatever you like, such as
[Kivy](https://kivy.org), [KivEnt](https://github.com/kivy/kivent) or
[pygame](https://github.com/pygame-community/pygame-ce). The hard work is done by
[Chipmunk](https://github.com/slembcke/Chipmunk2D), a fast physics engine written
in C, which is included.

![Nine Cymunk examples running side by side, made with Kivy, KivEnt and pygame](https://raw.githubusercontent.com/kivy/cymunk/master/docs/images/examples.gif)

*The [examples](#examples) in this repository.*

**Contents:**
[What you need](#what-you-need) ·
[Install](#install) ·
[Your first simulation](#your-first-simulation) ·
[How it works](#how-it-works) ·
[Bouncing balls with Kivy](#bouncing-balls-with-kivy) ·
[More things to do](#more-things-to-do) ·
[Examples](#examples) ·
[Problems](#if-something-goes-wrong) ·
[Help](#get-help) ·
[Contribute](#contribute)

## What you need

| | |
|---|---|
| **Python** | 3.11 to 3.15 |
| **Computer** | Windows, macOS or Linux |
| **Phones** | Android. [iOS](#android-and-ios) is experimental. |

Cymunk doesn't need any other Python package. If you know some Python, you can
follow this page. You don't need to know physics.

## Install

```bash
python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
```

Cymunk isn't on PyPI yet, so this gets a ready-made
[test build](https://github.com/kivy/cymunk/blob/master/docs/install.md) from a
contributor's page. It's unofficial, and made from the newest code. You don't need
a compiler or Git. New to this? Follow the steps:

### Step 1: Get Python

Get it from [python.org](https://www.python.org/downloads/). On Windows, tick
**Add python.exe to PATH** if the installer asks. On Ubuntu or Debian, also run
`sudo apt install python3-venv`.

### Step 2: Make a virtual environment

A virtual environment is a private folder for the packages of one project, so
they can't get in the way of your other projects. Open a terminal in your
project's folder.

**macOS and Linux**

```bash
python3 -m venv .venv
source .venv/bin/activate
```

**Windows**

```powershell
python -m venv .venv
.venv\Scripts\activate
```

Your terminal now shows `(.venv)` at the start of the line. When you open a new
terminal later, run the second command again.

### Step 3: Install Cymunk

```bash
python -m pip install --index-url https://kengoon.github.io/cymunk/simple/ cymunk
```

That's it!

<details>
<summary><b>Do you use uv?</b></summary>

[uv](https://docs.astral.sh/uv/) is a faster alternative to `pip`. You don't
need it, but if you have it, use this instead of steps 2 and 3:

```bash
uv init my-game
cd my-game
uv add --index test-builds=https://kengoon.github.io/cymunk/simple/ cymunk
```

Run your programs with `uv run python your_file.py`.

</details>

### Build it yourself

Do this if you want to change Cymunk, or if there is no test build for your
computer. You need Python, [Git](https://git-scm.com/downloads) and a
**C compiler**, which turns the code into something your computer can run.

<details>
<summary><b>Windows</b></summary>

1. Install Python and Git from the links above. In the Python installer, tick
   **Add python.exe to PATH** if it asks.
2. Install the
   [Microsoft C++ Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
   and select **Desktop development with C++**.

</details>

<details>
<summary><b>macOS</b></summary>

1. Install Python from the link above.
2. Open the Terminal app and run this. It installs the compiler and Git:

   ```bash
   xcode-select --install
   ```

</details>

<details>
<summary><b>Linux (Ubuntu or Debian)</b></summary>

```bash
sudo apt update
sudo apt install git build-essential python3-dev python3-venv
```

</details>

Then do step 2, and this instead of step 3:

```bash
python -m pip install "git+https://github.com/kivy/cymunk"
```

With uv, use this instead of steps 2 and 3:

```bash
uv init my-game
cd my-game
uv add "cymunk @ git+https://github.com/kivy/cymunk"
```

## Your first simulation

This drops a ball and prints how high it is. There is nothing to draw yet, so it
only needs Cymunk. Save it as `first.py`:

```python
import cymunk

# 1. A space is the world. Gravity pulls down, 900 units per second squared.
space = cymunk.Space()
space.gravity = 0, -900

# 2. The floor: a line that never moves.
floor = cymunk.Segment(space.static_body, (-500, 0), (500, 0), 5)
floor.elasticity = 0.8
space.add_static(floor)

# 3. The ball: a body (weight and movement) and a shape (a circle).
mass, radius = 1, 25
body = cymunk.Body(mass, cymunk.moment_for_circle(mass, 0, radius))
body.position = 0, 300
ball = cymunk.Circle(body, radius)
ball.elasticity = 0.8
space.add(body, ball)

# 4. Move time forward in small steps, and look at the ball.
for step in range(121):
    if step % 20 == 0:
        print(f'{step / 60:.2f} s: height {body.position.y:.0f}')
    space.step(1 / 60)
```

Run it with `python first.py`:

```text
0.00 s: height 300
0.33 s: height 252
0.67 s: height 105
1.00 s: height 106
1.33 s: height 141
1.67 s: height 75
2.00 s: height 71
```

The ball falls, bounces back up, and gets lower with each bounce. The height is
that of its middle.

## How it works

| Part | What it is |
|---|---|
| **Space** | The world. It holds everything and moves it forward in time. |
| **Body** | One object that can move. It has a mass, a position, an angle and a speed. |
| **Shape** | The outline of a body, used to find out what it touches: `Circle`, `Segment` (a line), `BoxShape` or `Poly`. |
| **Joint** | Something that connects two bodies, such as a pin or a spring. |

A body without a shape can move, but goes straight through everything. That is
why most objects need both.

**Good to know**

- **Units:** use whatever you like. In games, one unit is usually one pixel, and
  y points up, as in Kivy.
- **Moment:** this says how hard it is to spin something. You don't have to work
  it out. Use `moment_for_circle`, `moment_for_box`, `moment_for_poly` or
  `moment_for_segment`.
- **Things that never move,** such as floors and walls, go on
  `space.static_body` and are added with `space.add_static()`.
- **`elasticity`** is how bouncy a shape is: 0 doesn't bounce at all, and 1
  bounces back almost fully. **`friction`** is how much it grips. When two shapes
  touch, both of their values count, so set them on each one.
- **Always use the same small step,** such as `space.step(1 / 60)`. With big or
  uneven steps, fast objects can go through walls.

## Bouncing balls with Kivy

This is the whole [`bouncing_balls.py`](https://github.com/kivy/cymunk/blob/master/examples/kivy/bouncing_balls.py) example.
Tap the window to drop balls. It needs Kivy, which you install with
`python -m pip install kivy`.

```python
"""Tap to drop bouncing balls.

The smallest way to use Cymunk with Kivy: step the space on every frame, then
copy the position of each body to what is drawn on the canvas.
"""
import cymunk
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse
from kivy.uix.widget import Widget

RADIUS = 25


class Game(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -900
        w, h = Window.size
        # A floor and two side walls, just outside the window
        for a, b in (((0, -50), (w, -50)), ((-50, 0), (-50, h * 9)),
                     ((w + 50, 0), (w + 50, h * 9))):
            wall = cymunk.Segment(self.space.static_body, a, b, 50)
            wall.elasticity = 0.8
            self.space.add_static(wall)
        self.balls = []
        Clock.schedule_interval(self.update, 1 / 60)

    def on_touch_down(self, touch):
        body = cymunk.Body(
            1, cymunk.moment_for_circle(1, 0, RADIUS))
        body.position = touch.pos
        circle = cymunk.Circle(body, RADIUS)
        circle.elasticity = 0.8
        self.space.add(body, circle)
        with self.canvas:
            Color(1, 0.6, 0.2)
            ball = Ellipse(size=(RADIUS * 2, RADIUS * 2))
        self.balls.append((body, ball))
        return True

    def update(self, dt):
        self.space.step(1 / 60)
        for body, ball in self.balls:
            ball.pos = body.position.x - RADIUS, body.position.y - RADIUS


class BallApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    BallApp().run()
```

Only two things are new compared with the first simulation:

1. `on_touch_down` makes a body and a shape for the physics, and an `Ellipse` for
   the picture.
2. `update` runs 60 times a second. It moves the physics forward, then puts each
   picture where its body is. A body's position is its middle, but Kivy wants the
   bottom left corner, so the radius is taken off.

**Things to try**

- Change `elasticity` to `0.1`. What happens to the balls?
- Set the gravity to `0, 900`. Where do they go?
- Make `RADIUS` bigger.

It works the same way with any library: step the space, then draw each body where
it is. For thousands of objects, use KivEnt, which does this in compiled code.

## More things to do

**Find out when things touch.** Give your shapes a type, and say what happens when
those types meet:

```python
BALL, COIN = 1, 2
ball.collision_type = BALL
coin.collision_type = COIN


def collect(space, arbiter):
    print('Got a coin!')
    return False    # let the ball pass through


space.add_collision_handler(BALL, COIN, begin=collect)
```

`begin` runs when they first touch, and `separate` when they let go. Don't remove
things from the space inside these functions. Remember them, and remove them after
`space.step()`.

**Join two bodies.** This keeps them the same distance apart, as if there were a
stick between them:

```python
joint = cymunk.PinJoint(a, b, (0, 0), (0, 0))
space.add(joint)
```

There are also `PivotJoint`, `SlideJoint`, `GrooveJoint`, `DampedSpring`,
`DampedRotarySpring`, `RotaryLimitJoint` and `GearJoint`.

**Find the shape at a point,** such as under a finger. You get `None` if there
isn't one:

```python
shape = space.point_query_first(cymunk.Vec2d(100, 200))
```

**Push something:** `body.apply_impulse((200, 0))` gives it a kick to the right.

**Remove something:** `space.remove(ball, body)`.

## Examples

To get the examples, download the repository:

```bash
git clone https://github.com/kivy/cymunk.git
cd cymunk
python examples/kivy/bouncing_balls.py
```

| Folder | Install first | Examples |
|---|---|---|
| [`kivy`](https://github.com/kivy/cymunk/tree/master/examples/kivy) | `python -m pip install kivy` | `bouncing_balls`, `circle_box`, `coins`, `point_query`, `spiderweb` |
| [`kivent`](https://github.com/kivy/cymunk/tree/master/examples/kivent) | [KivEnt](https://github.com/kivy/kivent#install) | `bouncing_balls`, with up to 2000 balls |
| [`pygame`](https://github.com/kivy/cymunk/tree/master/examples/pygame) | `python -m pip install pygame-ce` | `arrows`, `balls_and_lines`, `box2d_pyramid`, `using_sprites` |

The [examples README](https://github.com/kivy/cymunk/blob/master/examples/README.md) says what each one shows.

## Android and iOS

Cymunk runs on Android, on 64-bit ARM phones and in the emulator. It also runs on
the iPhone and in its simulator, but that is **experimental**: you need a Mac, and a
Kivy game also needs Kivy 3 there, which isn't released yet.

To put a Kivy game on a phone, use
[KivyForge](https://github.com/ElliotGarbus/kivyforge), which is still in beta. It
needs a version of Cymunk that is built for phones, and there is no download page
for that yet. KivEnt builds one for both systems, and its
[page about phones](https://github.com/kivy/kivent/blob/master/docs/phones.md)
explains where to get it.

## If something goes wrong

<details>
<summary><b>The build says Microsoft Visual C++ is required (Windows)</b></summary>

Install the C++ Build Tools from [Build it yourself](#build-it-yourself). Make sure
that **Desktop development with C++** is selected.

</details>

<details>
<summary><b><code>No module named 'cymunk'</code></b></summary>

The virtual environment isn't active. Look for `(.venv)` in your terminal, and
run the second command of [step 2](#step-2-make-a-virtual-environment) if it
isn't there.

</details>

<details>
<summary><b><code>No module named 'cymunk.cymunk'</code></b></summary>

Your program is saved in the main folder of this repository, or you started
Python there. Python then finds the source code instead of the installed package.
Keep your own programs in another folder. The examples work, because they have
their own folders.

</details>

<details>
<summary><b><code>Cannot add a static Body in Space</code></b></summary>

A body made with `cymunk.Body()`, without a mass, never moves. Only add its
shapes to the space, not the body itself.

</details>

<details>
<summary><b>Objects fall through the floor</b></summary>

Make the floor thicker (the last number of `Segment`), or take several smaller
steps for each frame. Also check that they aren't just rolling off its end.

</details>

## Get help

- **Chat:** the [Kivy Discord](https://chat.kivy.org)
- **Bugs and ideas:** [GitHub issues](https://github.com/kivy/cymunk/issues)
- **Documentation:** the [`docs`](https://github.com/kivy/cymunk/blob/master/docs/index.md) folder has a tutorial, a guide
  for each part of Cymunk, and answers to common problems. Every class and method
  also explains itself: try `help(cymunk.Body)` in Python.
- **Learn more:** Cymunk is much like [Pymunk](https://www.pymunk.org/en/latest/),
  and some of its code comes from there. Pymunk's guides explain the ideas well,
  though some names are different.

When you ask for help, say which system and Python version you use, and include
the whole error message.

## Contribute

Fixes, examples and better explanations are all welcome. After you change the
code, build it and run the tests:

```bash
python -m pip install . pytest
cp -r tests /tmp/cymunk-tests
cd /tmp/cymunk-tests
python -m pytest
```

The tests are copied so that they use the installed package, and not the source
folder. On Windows, copy the `tests` folder to any other place and run
`python -m pytest` there.

## License

Cymunk is free to use, also in games you sell. It has the [MIT license](https://github.com/kivy/cymunk/blob/master/LICENSE),
and so does Chipmunk.
