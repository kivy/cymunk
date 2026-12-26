---
title: Drop a ball
description: Your first Cymunk program. A ball falls and bounces, explained line by line.
---

# 1. Drop a ball

**We let go of a ball. It falls, and bounces back up.**

There is no picture yet. The program only prints how high the ball is, so you see what Cymunk does
and what it doesn't do: it works out **where things are**. Drawing them comes in the next lesson.

## Try it

1. Copy this code into a new file. Name it `first.py`.

    ??? example "The whole program"
        ```python
        --8<-- "first.py"
        ```

2. Type this:

    ```bash
    python first.py
    ```

3. You see this:

    ```text
    0.00 s: height 300
    0.33 s: height 252
    0.67 s: height 105
    1.00 s: height 106
    1.33 s: height 141
    1.67 s: height 75
    2.00 s: height 71
    ```

The ball starts at 300 and falls. After one second it is on its way up again. It never gets as high
as before. The height is that of the **middle** of the ball.

## The code: `first.py`

### The world

```python title="first.py" linenums="1"
import cymunk

# 1. The world, where everything falls down
space = cymunk.Space()
space.gravity = 0, -900
```

| Line | What it does |
|---|---|
| 1 | Get Cymunk. |
| 3 | A note for people. Python skips it. |
| 4 | Make a **space**. That is the world. Everything that should fall or bump goes in here. |
| 5 | Turn on the **gravity**, which pulls things down. The first number is for sideways: 0, so nothing. The second is for up and down: less than 0 is down. |

### The floor

```python title="first.py" linenums="7"
# 2. A floor that never moves
floor = cymunk.Segment(space.static_body, (-500, 0), (500, 0), 5)
floor.elasticity = 0.8
space.add_static(floor)
```

| Line | What it does |
|---|---|
| 7 | A note for people. |
| 8 | A **segment** is a line. It goes from `(-500, 0)` to `(500, 0)`, so it lies flat. The 5 makes it thicker. `space.static_body` is the part of the world that never moves. |
| 9 | How **bouncy** the floor is. 0 is like mud, and 1 is like a trampoline. |
| 10 | Put the floor into the world. `add_static` is for things that never move. |

### The ball

```python title="first.py" linenums="12"
# 3. A ball
body = cymunk.Body(1, cymunk.moment_for_circle(1, 0, 25))
body.position = 0, 300
ball = cymunk.Circle(body, 25)
ball.elasticity = 0.8
space.add(body, ball)
```

| Line | What it does |
|---|---|
| 12 | A note for people. |
| 13 | Make a **body**. That is a thing that can move. The first 1 is how heavy it is. The rest is how hard it is to spin. That is a difficult number, so Cymunk works it out for a circle with a radius of 25. |
| 14 | Put it at 0, 300. That is in the air, above the floor. |
| 15 | A body has no outline. So we give it a **shape**: a circle with a radius of 25. |
| 16 | The ball is bouncy too. Cymunk multiplies both numbers: 0.8 × 0.8 is 0.64. |
| 17 | Put both into the world: the body **and** its shape. |

### Time

```python title="first.py" linenums="19"
# 4. Let time go by
for step in range(121):
    if step % 20 == 0:
        print(f'{step / 60:.2f} s: height {body.position.y:.0f}')
    space.step(1 / 60)
```

| Line | What it does |
|---|---|
| 19 | A note for people. |
| 20 | Do the next lines 121 times. `step` counts from 0 to 120. |
| 21 | Only print every 20th time. `%` is what is left over when you divide. |
| 22 | Print the time and the height. `body.position.y` is how high the middle of the ball is. `:.2f` shows two digits after the point, and `:.0f` shows none. |
| 23 | **Move the world forward** by a 60th of a second. Nothing moves without this line. |

## Things to try

- Write `0.2` in lines 9 and 16. How high does the ball bounce now?
- Write `space.gravity = 0, -150` in line 5. That is almost like on the moon.
- Write `space.gravity = 100, -900`. Print `body.position.x` too. What does the wind do?

**Next:** [Bouncing balls](balls.md), with a window.
