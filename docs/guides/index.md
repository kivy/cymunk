---
title: How Cymunk works
description: The space, bodies, shapes and joints in one table, and a guide for each part.
---

# How Cymunk works

A world has four kinds of things in it:

| Part | What it is | Guide |
|---|---|---|
| **Space** | The world. It holds everything and moves it forward in time. | [The space](space.md) |
| **Body** | A thing that can move. It has a mass, a place and a speed. | [Bodies](bodies.md) |
| **Shape** | The outline of a body. It decides what bumps into what. | [Shapes](shapes.md) |
| **Joint** | It holds two bodies together, like a rope or a spring. | [Joints](joints.md) |

And there are two things that you often want to know:

- [When do things touch?](collisions.md)
- [What is here?](finding.md) For example, under a finger.

If you have thousands of things, read [Cymunk and KivEnt](kivent.md).

## Good to know

- **Units** are what you want them to be. In games, one unit is usually one pixel.
- **y points up**, as in Kivy. In pygame it points down, so turn it around when you draw.
- **Time** is in seconds, and **angles** are in radians. Half a turn is `math.pi`. More than 0 turns
  to the left.
- **Places** come back as a `Vec2d`, with an `x` and a `y`. You can also write `x, y = body.position`.
  Most of the time you can set them with a tuple.
- **A few things only take one kind of place.** Joints want tuples, such as `(0, 0)`. `body.force`,
  `body.local_to_world` and `space.point_query_first` want a `Vec2d`.
