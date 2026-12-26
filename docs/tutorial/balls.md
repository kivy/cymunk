---
title: Bouncing balls
description: Draw what Cymunk moves. Tap the window to drop balls, explained line by line.
---

# 2. Bouncing balls

**Tap the window. Plop, plop, plop!**

![Orange balls fall down, bounce, and push each other away](../images/tutorial/balls.gif){ .game }

Now we draw. We use [Kivy](https://kivy.org), which makes windows and works on phones too. The same
idea works with pygame and other libraries.

## Play it

1. Get Kivy:

    ```bash
    python -m pip install kivy
    ```

2. Copy this code into a new file. Name it `bouncing_balls.py`.

    ??? example "The whole program"
        ```python
        --8<-- "bouncing_balls.py"
        ```

3. Type this, and tap the window:

    ```bash
    python bouncing_balls.py
    ```

## The idea

There are two of every ball: one in the **world** of Cymunk, which falls and bumps, and one on the
**screen**, which is only a picture. In every frame we ask the first one where it is, and put the
second one there.

## The code: `bouncing_balls.py`

### Get the tools

```python title="bouncing_balls.py" linenums="1"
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
```

| Line | What it does |
|---|---|
| 1–5 | A note for people. It says what the program does. |
| 6 | Get Cymunk. |
| 7 | `App` is an empty app. We build ours on top of it. |
| 8 | `Clock` calls a function again and again. |
| 9 | `Window` knows how big the window is. |
| 10 | `Color` picks a crayon, and `Ellipse` draws something round. |
| 11 | A `Widget` is an empty thing on the screen. |
| 13 | How big the balls are, from the middle to the edge. |

### Make the world

```python title="bouncing_balls.py" linenums="16"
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
```

| Line | What it does |
|---|---|
| 16 | Our game is a `Widget` that can do more. |
| 17 | This runs once, when the game starts. |
| 18 | Let the `Widget` get ready first. |
| 19 | Make the world. |
| 20 | Things fall down. |
| 21 | Ask how wide and how high the window is. |
| 22 | A note for people. |
| 23–24 | Do the next lines three times: for the floor, for the left wall and for the right wall. `a` is where the line starts, and `b` is where it ends. The walls are 50 outside of the window, because they are 50 thick. `h * 9` makes them very high, so no ball can jump over them. |
| 25 | Make the line. |
| 26 | Make it bouncy. |
| 27 | Put it into the world. |
| 28 | An empty list. We will remember all balls in it. |
| 29 | Call `update` 60 times every second. |

### Drop a ball

```python title="bouncing_balls.py" linenums="31"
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
```

| Line | What it does |
|---|---|
| 31 | Kivy calls this when somebody taps the window. `touch` knows where. |
| 32–33 | Make a body for the ball. It weighs 1, and Cymunk works out how hard it is to spin. |
| 34 | Put it where the finger is. |
| 35 | Give it an outline: a circle. |
| 36 | Make it bouncy. |
| 37 | Put both into the world. |
| 38 | Now we draw on the widget. |
| 39 | Take an orange crayon. The numbers are red, green and blue, from 0 to 1. |
| 40 | Draw the ball. Kivy wants to know how wide and how high it is, so it is two times the radius. |
| 41 | Remember the body and its picture together. |
| 42 | Tell Kivy that we used this tap. |

### Move the balls

```python title="bouncing_balls.py" linenums="44"
    def update(self, dt):
        self.space.step(1 / 60)
        for body, ball in self.balls:
            ball.pos = body.position.x - RADIUS, body.position.y - RADIUS
```

| Line | What it does |
|---|---|
| 44 | This runs 60 times a second. |
| 45 | Move the world forward by a 60th of a second. We always use the same number, also if the computer is slow for a moment. |
| 46 | Take every ball, with its picture. |
| 47 | Put the picture where the body is. The position of a body is its **middle**, but Kivy wants the **bottom left corner**. So we take off the radius. |

### Start

```python title="bouncing_balls.py" linenums="50"
class BallApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    BallApp().run()
```

| Line | What it does |
|---|---|
| 50 | Our app. |
| 51 | Kivy asks what to show. |
| 52 | Our game. |
| 55 | Only if we started this file ourselves. |
| 56 | Go! |

## Things to try

- Write `0.1` in line 36. What do the balls do?
- Write `0, 900` in line 20. Where do they go?
- Write `RADIUS = 60` in line 13.

**Next:** [Collect the coins](coins.md), a real game.
