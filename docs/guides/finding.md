---
title: What is here?
description: Find the shape under a finger, everything in a box, or what a laser hits.
---

# What is here?

Which box is under the finger? Is there room for one more ball? What does the laser hit? You can ask
the [space](space.md).

| You ask | Write | You get |
|---|---|---|
| What is at this point? | `space.point_query_first(Vec2d(x, y))` | One shape, or `None` |
| What is close to it? | `space.nearest_point_query_nearest(Vec2d(x, y), 20)` | The closest shape, or `None` |
| What is in this box? | `space.bb_query(BB(left, bottom, right, top))` | A list |
| What does this shape touch? | `space.shape_query(shape)` | A list |

## Grab something

This works with a finger, because it doesn't have to hit exactly. 20 is how far away it may be:

```python
shape = space.nearest_point_query_nearest(Vec2d(x, y), 20)
if shape is not None:
    print('You touched', shape.body.data)
```

## Is there room?

Make the shape, but don't add it yet. First ask what it would touch:

```python
body = cymunk.Body(1, 100)
body.position = 200, 200
ball = cymunk.Circle(body, 25)
if not space.shape_query(ball):
    space.add(body, ball)
```

## A laser

First say which function to call. It is called once for every shape that the line hits:

```python
hits = []

def hit(shape, t, n):
    hits.append((t, shape))

space.register_segment_query_func(hit)
space.space_segment_query((0, 100), (500, 100))
if hits:
    t, shape = min(hits, key=lambda hit: hit[0])
```

`t` is how far along the line it is: 0 is the start, and 1 is the end. They come in **any order**, so
the last line picks the first thing that the laser hits.

There is only **one** such function for all your spaces.

## It doesn't find my shape!

- **Layers.** If you use [layers](shapes.md#let-things-go-through-each-other), say on which ones to
  look. Otherwise it only looks on layer 1. This looks on all of them:

    ```python
    space.point_query_first(Vec2d(x, y), layers=0xffffffff)
    ```

- **Sensors.** The first two questions in the table skip sensors. The last two find them.
- **New shapes.** The box and the line ask where shapes were after the last `space.step()`.

More is in the [reference](../reference/space.md).
