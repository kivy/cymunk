---
title: Cymunk and KivEnt
description: Thousands of moving things. KivEnt uses Cymunk and draws everything in fast code.
---

# Cymunk and KivEnt

With Cymunk alone, your Python code copies the place of every body to its picture. That is fine for a
few hundred things. For thousands, use [KivEnt](https://github.com/kivy/kivent), a game engine for
Kivy. It uses Cymunk too, but copies and draws in compiled code.

In KivEnt you don't make bodies and shapes yourself. You describe them, and its `CymunkPhysics` system
makes them:

| In Cymunk | In KivEnt |
|---|---|
| `space.gravity = 0, -900` | `gravity: 0, -900` in `CymunkPhysics` |
| `body.position` | `entity.position` |
| `body.velocity` | `entity.cymunk_physics.body.velocity` |
| `space.add_collision_handler(...)` | `physics.add_collision_handler(...)` |
| `body.data` | The `entity_id`. **Don't change it.** |

What you learned here still helps, because it is the same body: you can kick it with
`entity.cymunk_physics.body.apply_impulse((300, 0))`.

KivEnt's guide
[Bumping with Cymunk](https://github.com/kivy/kivent/blob/master/docs/guides/cymunk.md) explains how to
use it. The example
[`bouncing_balls.py`](https://github.com/kivy/cymunk/blob/master/examples/kivent/bouncing_balls.py)
shows up to 2000 balls.
