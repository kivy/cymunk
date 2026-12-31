---
title: The space
description: Make the world, set its gravity, and move it forward in time.
---

# The space

The space is the world. You make one, put things in, and move it forward.

```python
space = cymunk.Space()
space.gravity = 0, -900

space.step(1 / 60)      # in every frame
```

## Put things in, and take them out

| You want to | Write |
|---|---|
| Add things that move | `space.add(body, shape)` |
| Add floors and walls | `space.add_static(shape)` |
| Add a joint | `space.add(joint)` |
| Remove things that move | `space.remove(shape, body)` |
| Remove floors and walls | `space.remove_static(shape)` |
| Move floors and walls | [Move the body, then `space.reindex_static()`](bodies.md#a-wall-that-moves-once) |

If you remove a body, remove its shapes and joints too. Otherwise they stay behind, and things bump
into something that you can't see.

You can't do this inside a function that Cymunk calls when things touch. [Here is what to do
instead.](collisions.md#remove-something)

## Take small steps

Always use the same small number, such as `space.step(1 / 60)`.

- **Don't use the `dt` that Kivy gives you.** It is a little different every time, and piles of boxes
  start to shake.
- **Do fast things go through walls?** Take several smaller steps in each frame:

    ```python
    for _ in range(4):
        space.step(1 / 60 / 4)
    ```

## Make it feel right

| Variable | What it does | At the start |
|---|---|---|
| `space.gravity` | How hard things are pulled, and in which direction | `0, 0` |
| `space.damping` | How much of their speed things keep every second. 0.5 feels like water. | `1`: all of it |
| `space.iterations` | How carefully it works. Try 20 if piles of boxes are soft. | `10` |
| `space.sleep_time_threshold` | How many seconds things lie still before they fall asleep | They never do |

**Sleeping** saves a lot of work if many things lie around. They wake up when something hits them, or when
you move them, push them or change their speed:

```python
space.sleep_time_threshold = 0.5
```

All of them are in the [reference](../reference/space.md).
