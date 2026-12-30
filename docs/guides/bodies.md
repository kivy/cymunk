---
title: Bodies
description: Make things that move, kick them, push them and turn them.
---

# Bodies

A body is a thing that can move. It knows how heavy it is, where it is and how fast it goes. It has
**no outline**, so give it a [shape](shapes.md) too.

```python
mass, radius = 1, 25
body = cymunk.Body(mass, cymunk.moment_for_circle(mass, 0, radius))
body.position = 100, 200
space.add(body, cymunk.Circle(body, radius))
```

## What is the moment?

The mass says how hard it is to **push** something. The *moment* says how hard it is to **spin** it.
You don't have to work it out:

| Shape | Moment |
|---|---|
| Circle | `cymunk.moment_for_circle(mass, 0, radius)` |
| Box | `cymunk.moment_for_box(mass, width, height)` |
| Polygon | `cymunk.moment_for_poly(mass, corners)` |
| Line | `cymunk.moment_for_segment(mass, Vec2d(0, 0), Vec2d(50, 0))` |

**Should your hero never fall over?** Give it a very big moment, such as `1e9`. Then nothing can spin
it.

## Three kinds of bodies

| Kind | What it does | Use it for |
|---|---|---|
| `Body(mass, moment)` | Falls, bumps and can be kicked | Balls, boxes, heroes |
| `space.static_body` | Never moves. It is always there. | Floors and walls |
| `Body('INF', 'INF')` | You move it yourself, and nothing can push it away | Lifts, moving platforms |

## Kick it or push it

![Two boxes are kicked. The blue one flies straight, and the pink one spins too](../images/guides/kick.gif){ .game }

```python
body.apply_impulse((300, 0))            # a kick, once
body.apply_impulse((300, 0), (0, 10))   # a kick above the middle: it also spins
```

A **force** is different: it pushes all the time, like the engine of a rocket, until you turn it off.

```python
body.apply_force((500, 0))
body.reset_forces()     # turn it off
```

You can also say how fast it should be. That is good for a hero who runs:

```python
body.velocity = 200, body.velocity.y    # run to the right, and keep falling
body.velocity_limit = 600               # never faster than this
```

**Don't set the `position` of something in every frame** if it should bump into things. It then jumps
from place to place, and can land inside a wall.

## A wall that moves once

Floors and walls stay where they are. Do you want to put one somewhere else, for example to open a door? Give
it its own body, move that, and tell the space:

```python
door = cymunk.Body()
door.position = 300, 0
space.add_static(cymunk.Segment(door, (-50, 0), (50, 0), 5))

door.position = 600, 0      # open the door
space.reindex_static()      # don't forget this
```

Without the last line, things still bump into the place where the door was.

Does it move all the time? Then make a lift.

## A lift

A lift isn't pushed by gravity or by the people on it. Make it `'INF'`, add **only its shape** to the
space, and move it yourself. Give it a `velocity` too, so that Cymunk knows how fast it carries things:

```python
lift = cymunk.Body('INF', 'INF')
space.add(cymunk.Segment(lift, (-50, 0), (50, 0), 5))

def update(dt):
    lift.velocity = 0, 60
    lift.position = lift.position.x, lift.position.y + 60 / 60
    space.step(1 / 60)
```

## Remember something

Put anything you like into `body.data`. Cymunk doesn't use it:

```python
body.data = {'name': 'Bob', 'lives': 3}
```

All variables and methods are in the [reference](../reference/body.md).
