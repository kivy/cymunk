---
title: Joints
description: Ropes, sticks, hinges, springs, rails and gears, with a moving picture of each.
---

# Joints

A joint holds two [bodies](bodies.md) together. Make it, and add it to the space:

```python
joint = cymunk.PinJoint(a, b, (0, 0), (0, 0))
space.add(joint)
```

The places, such as `(0, 0)`, are seen from the middle of each body, so `(0, 0)` is the middle itself.
Write them as **tuples**.

**Do you want to hang something up?** Use `space.static_body` as one of the bodies. Its middle is at
`0, 0`, so its places are places in the world.

## Which one do I need?

| You want | Joint |
|---|---|
| A stick | [`PinJoint`](#a-stick) |
| A rope | [`SlideJoint`](#a-rope) |
| A hinge, a wheel or a chain | [`PivotJoint`](#a-hinge) |
| A spring | [`DampedSpring`](#a-spring) |
| A rail | [`GrooveJoint`](#a-rail) |
| A door that closes by itself | [`DampedRotarySpring`](#a-door-that-closes) |
| An elbow | [`RotaryLimitJoint`](#an-elbow) |
| Gears | [`GearJoint`](#gears) |

## A stick

![A ball swings on a stick](../images/guides/stick.gif){ .game }

```python
cymunk.PinJoint(a, b, (0, 0), (0, 0))
```

Both bodies stay as far apart as they are **now**. So put them in the right places first.

## A rope

![A ball falls, and a rope catches it](../images/guides/rope.gif){ .game }

```python
cymunk.SlideJoint(a, b, (0, 0), (0, 0), 0, 150)
```

The last two numbers are the smallest and the biggest distance. A rope can be loose, so its smallest
distance is 0.

## A hinge

![A chain of four links swings](../images/guides/hinge.gif){ .game }

```python
cymunk.PivotJoint(a, b, (110, 190))
```

Both bodies share one point, and turn around it. Here, the point is a place **in the world**. The
chain in the picture has one hinge between every two links. The links have the same
[group](shapes.md#let-things-go-through-each-other), so they don't push each other away.

## A spring

![A box bounces up and down on a spring](../images/guides/spring.gif){ .game }

```python
cymunk.DampedSpring(a, b, (0, 0), (0, 17), 60, 60, 0.6)
```

The last three numbers are:

1. how **long** it wants to be
2. how **strong** it is
3. how fast it **stops** bouncing. With 0 it never stops.

## A rail

![A ball slides along a rail](../images/guides/rail.gif){ .game }

```python
cymunk.GrooveJoint(space.static_body, b, (40, 160), (340, 90), (0, 0))
```

The first body has the rail, from the first place to the second one. The last place is the point of
the other body that slides along it.

## A door that closes

![A door swings open and closes by itself](../images/guides/door.gif){ .game }

```python
space.add(cymunk.PivotJoint(wall, door, (120, 110)),
          cymunk.DampedRotarySpring(wall, door, 0, 20000, 2500))
```

This spring **turns** things. The numbers are the angle it wants, how strong it is, and how fast it
stops. It doesn't hold the door in its place, so there is a hinge too.

## An elbow

![An arm falls, but only bends a little](../images/guides/elbow.gif){ .game }

```python
space.add(cymunk.PivotJoint(body, arm, (130, 120)),
          cymunk.RotaryLimitJoint(body, arm, -0.6, 0.6))
```

The arm can only turn from -0.6 to 0.6. That is about 34 degrees in both directions. It needs a hinge
too.

## Gears

![A big wheel turns, and a small one turns twice as fast](../images/guides/gears.gif){ .game }

```python
cymunk.GearJoint(small, big, 0, 2)
```

The small wheel turns two times while the big one turns once. Both turn in the **same** direction. If
they should turn like real gears that touch, write `-2`. Each wheel needs its own hinge.

## Break a joint

`joint.impulse` says how hard it had to work in the last step. Take it out when that is too much:

```python
space.step(1 / 60)
if joint.impulse > 500:
    space.remove(joint)
```

Or set `joint.max_force`: then it gives way, but doesn't break.

All variables are in the [reference](../reference/joints.md).
