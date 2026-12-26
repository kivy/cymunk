---
title: Shapes
description: Circles, lines, boxes and polygons, and how they bounce, slide and go through each other.
---

# Shapes

A shape is the outline of a [body](bodies.md). Without one, a body goes through everything.

| Shape | Write | Good to know |
|---|---|---|
| Circle | `cymunk.Circle(body, 25)` | The fastest one |
| Line | `cymunk.Segment(body, (0, 0), (100, 0), 5)` | 5 makes it 10 thick |
| Box | `cymunk.BoxShape(body, 40, 20)` | You can change its `width` and `height` later |
| Polygon | `cymunk.Poly(body, [(-20, -10), (0, 25), (20, -10)])` | It can't have a dent |

All places are seen from the **middle of the body**.

## How bouncy is it?

![Three balls fall. The first one stays down, and the last one keeps bouncing](../images/guides/elasticity.gif){ .game }

```python
shape.elasticity = 0.8
```

0 doesn't bounce at all, and 1 bounces back almost fully. In the picture it is 0, 0.5 and 0.9.

**Set it on both shapes!** Cymunk multiplies the two numbers. If the floor has 0, nothing bounces on
it, and every shape starts with 0.

## How much does it grip?

![Three boxes on a slope. The blue one stays, and the yellow one slides down](../images/guides/friction.gif){ .game }

```python
shape.friction = 0.8
```

0 is like ice, and 1 is like rubber. In the picture it is 0.8, 0.2 and 0. These are multiplied too, so
set it on both shapes.

## A shape with a dent

A polygon can't have a dent. Put several shapes on the **same body** instead, and they stick
together. This is a hammer:

```python
body = cymunk.Body(1, cymunk.moment_for_box(1, 60, 80))
handle = cymunk.BoxShape(body, 10, 60)
head = cymunk.BoxShape(body, 60, 20, (0, 40))    # 40 higher
space.add(body, handle, head)
```

## Let things go through each other

There are three ways:

**A sensor** feels things but doesn't stop them. Use it for coins and doors:

```python
shape.sensor = True
```

**A group** is for things that belong together, such as the arms and legs of one figure. Shapes with
the same number go through each other:

```python
arm.group = 1
leg.group = 1
```

**Layers** are for everything else. Every layer has its own number: 1, 2, 4, 8 and so on. Two shapes
only bump if they have a layer in common. Add the numbers up to use more than one layer:

```python
WALLS, GHOSTS = 1, 2
wall.layers = WALLS
ghost.layers = GHOSTS               # goes through the wall
hero.layers = WALLS + GHOSTS        # bumps into both
```

At the start, every shape is on all layers.

## A conveyor belt

```python
belt.surface_velocity = -50, 0      # carries things to the right
belt.friction = 1
```

Look at the minus: a floor pushes things the other way. The things on it need friction too.

All variables and methods are in the [reference](../reference/shapes.md).
