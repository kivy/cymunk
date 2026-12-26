---
title: Collect the coins
description: A small game. Kick a ball around and collect all the coins, explained line by line.
---

# 3. Collect the coins

**Tap somewhere, and the ball flies there. Can you get all ten coins?**

![A blue ball flies through a room and collects golden coins](../images/tutorial/coins.gif){ .game }

This game shows the three things that almost every game needs: **kick** something, **find out** when
two things touch, and **remove** something.

## Play it

1. Copy this code into a new file. Name it `coins.py`.

    ??? example "The whole game"
        ```python
        --8<-- "coins.py"
        ```

2. Type this:

    ```bash
    python coins.py
    ```

3. Tap where the ball should go. The further away you tap, the harder you kick.

## The code: `coins.py`

### Get the tools

```python title="coins.py" linenums="1"
"""Tap to kick the ball, and collect all the coins."""
from random import randint

import cymunk
from cymunk import Vec2d
from kivy.app import App
from kivy.clock import Clock
from kivy.core.window import Window
from kivy.graphics import Color, Ellipse, Line
from kivy.uix.label import Label
from kivy.uix.widget import Widget

BALL, COIN = 1, 2
```

| Line | What it does |
|---|---|
| 1 | A note for people. |
| 2 | `randint` picks a whole number for us, like throwing dice. |
| 4 | Get Cymunk. |
| 5 | A `Vec2d` is two numbers that belong together. You can calculate with it. |
| 6–9 | The same tools as in the last lesson. `Line` is new: it draws a line. |
| 10 | A `Label` shows words. |
| 11 | An empty thing on the screen. |
| 13 | We have two kinds of things: balls and coins. Each kind gets its own number. |

### Make the room

```python title="coins.py" linenums="16"
class Game(Widget):
    def __init__(self, **kwargs):
        super().__init__(**kwargs)
        self.space = cymunk.Space()
        self.space.gravity = 0, -600
        self.space.add_collision_handler(BALL, COIN, begin=self.touch_coin)
        w, h = Window.size
        for a, b in (((0, 0), (w, 0)), ((0, h), (w, h)),
                     ((0, 0), (0, h)), ((w, 0), (w, h)),
                     ((w * 0.1, h * 0.4), (w * 0.4, h * 0.3)),
                     ((w * 0.6, h * 0.5), (w * 0.9, h * 0.6))):
            self.add_wall(a, b)
```

| Line | What it does |
|---|---|
| 16 | Our game is a `Widget` that can do more. |
| 17 | This runs once, when the game starts. |
| 18 | Let the `Widget` get ready first. |
| 19 | Make the world. |
| 20 | Things fall down, but not too fast. |
| 21 | **When a ball touches a coin, call `touch_coin`.** `begin` means: at the moment when they start to touch. |
| 22 | Ask how wide and how high the window is. |
| 23–24 | The four sides of the room: the floor, the ceiling, the left wall and the right wall. |
| 25–26 | Two ramps. `w * 0.1` is a tenth of the width, so they fit into every window. |
| 27 | Build each of them. |

### Fill the room

```python title="coins.py" linenums="29"
        self.coins = {}
        for _ in range(10):
            self.add_coin(randint(50, int(w) - 50), randint(50, int(h) - 50))
        self.add_ball(w / 2, h / 2)
        self.label = Label(center=(w / 2, h - 40), font_size=30)
        self.add_widget(self.label)
        Clock.schedule_interval(self.update, 1 / 60)
```

| Line | What it does |
|---|---|
| 29 | An empty dictionary. We will look up the picture of each coin in it. |
| 30 | Do the next line ten times. `_` means: we don't need the number. |
| 31 | Put a coin somewhere in the room, but not too close to the walls. |
| 32 | Put the ball in the middle. |
| 33 | Make the words at the top. |
| 34 | Show them. |
| 35 | Call `update` 60 times every second. |

### Walls

```python title="coins.py" linenums="37"
    def add_wall(self, a, b):
        wall = cymunk.Segment(self.space.static_body, a, b, 5)
        wall.elasticity = 0.6
        wall.friction = 0.5
        self.space.add_static(wall)
        with self.canvas:
            Color(0.5, 0.5, 0.6)
            Line(points=(*a, *b), width=5)
```

| Line | What it does |
|---|---|
| 37 | This builds one wall, from `a` to `b`. |
| 38 | A line in the world. It is on the body that never moves. |
| 39 | A little bouncy. |
| 40 | It **grips**, so the ball rolls instead of sliding. |
| 41 | Put it into the world. |
| 42 | Now we draw it. |
| 43 | Take a gray crayon. |
| 44 | Draw the line. `(*a, *b)` puts all four numbers in a row. |

### Coins

```python title="coins.py" linenums="46"
    def add_coin(self, x, y):
        coin = cymunk.Circle(self.space.static_body, 15, (x, y))
        coin.collision_type = COIN
        coin.sensor = True
        self.space.add_static(coin)
        with self.canvas:
            Color(1, 0.8, 0.1)
            self.coins[coin] = Ellipse(pos=(x - 15, y - 15), size=(30, 30))
```

| Line | What it does |
|---|---|
| 46 | This makes one coin at `x`, `y`. |
| 47 | A circle on the body that never moves, so the coin hangs in the air. `(x, y)` is where. |
| 48 | Say that it is a coin. |
| 49 | A **sensor** feels things, but doesn't stop them. The ball flies through it. |
| 50 | Put it into the world. |
| 51 | Now we draw it. |
| 52 | Take a golden crayon. |
| 53 | Draw the coin, and remember its picture. |

### The ball

```python title="coins.py" linenums="55"
    def add_ball(self, x, y):
        self.body = cymunk.Body(1, cymunk.moment_for_circle(1, 0, 20))
        self.body.position = x, y
        shape = cymunk.Circle(self.body, 20)
        shape.collision_type = BALL
        shape.elasticity = 0.8
        shape.friction = 0.5
        self.space.add(self.body, shape)
        with self.canvas:
            Color(0.2, 0.6, 1)
            self.picture = Ellipse(size=(40, 40))
```

| Line | What it does |
|---|---|
| 55 | This makes the ball. |
| 56 | A body that weighs 1. We keep it in `self.body`, because we need it later. |
| 57 | Put it at `x`, `y`. |
| 58 | Its outline is a circle. |
| 59 | Say that it is a ball. |
| 60 | It is bouncy. |
| 61 | It grips. |
| 62 | Put both into the world. |
| 63 | Now we draw it. |
| 64 | Take a blue crayon. |
| 65 | Draw it. `update` will put it in the right place. |

### Kick!

```python title="coins.py" linenums="67"
    def on_touch_down(self, touch):
        way = Vec2d(touch.pos) - self.body.position
        self.body.apply_impulse(way * 2)
        return True
```

| Line | What it does |
|---|---|
| 67 | Somebody tapped the window. |
| 68 | The way from the ball to the finger. With a `Vec2d` we can simply take one place minus the other. |
| 69 | An **impulse** is a kick. A longer way is a harder kick. |
| 70 | Tell Kivy that we used this tap. |

### Got it!

```python title="coins.py" linenums="72"
    def touch_coin(self, space, arbiter):
        ball, coin = arbiter.shapes
        space.add_post_step_callback(self.remove_coin, coin)
        return True

    def remove_coin(self, space, coin):
        space.remove_static(coin)
        self.canvas.remove(self.coins.pop(coin))
```

| Line | What it does |
|---|---|
| 72 | Cymunk calls this when the ball touches a coin. |
| 73 | The `arbiter` knows who touched. They come in the same order as in line 21: first the ball, then the coin. |
| 74 | Remove the coin, **but not now**. Cymunk is still busy moving things, and you can't take something out of the world at that moment. So we say: call `remove_coin` when you are done. |
| 75 | Yes, they may touch. |
| 77 | Cymunk calls this when the step is done. |
| 78 | Take the coin out of the world. |
| 79 | `pop` takes it out of our dictionary and gives us its picture, and we wipe that away. |

### Every frame

```python title="coins.py" linenums="81"
    def update(self, dt):
        self.space.step(1 / 60)
        x, y = self.body.position
        self.picture.pos = x - 20, y - 20
        self.label.text = f'{len(self.coins)} coins left'
        if not self.coins:
            self.label.text = 'You win!'
```

| Line | What it does |
|---|---|
| 81 | This runs 60 times a second. |
| 82 | Move the world forward. |
| 83 | Ask where the ball is. |
| 84 | Put its picture there. |
| 85 | Say how many coins are left. |
| 86 | Are there none? |
| 87 | Then you win! |

### Start

```python title="coins.py" linenums="90"
class CoinsApp(App):
    def build(self):
        return Game()


if __name__ == '__main__':
    CoinsApp().run()
```

| Line | What it does |
|---|---|
| 90 | Our app. |
| 91 | Kivy asks what to show. |
| 92 | Our game. |
| 95 | Only if we started this file ourselves. |
| 96 | Go! |

## Things to try

- Write 30 instead of 10 in line 30.
- Take away line 49. What happens when the ball hits a coin?
- Write `self.space.gravity = 0, 0` in line 20. Now you are in space.
- Harder: count how often you tapped, and show it when you win.

**Next:** the [guides](../guides/index.md) tell you what else Cymunk can do.
