---
title: When things touch
description: Call a function when two things touch, let them pass, and remove them safely.
---

# When things touch

Things bump by themselves. But you often want to **do** something too, such as count a coin or play a
sound.

## Say what is what

Give every kind of thing its own number:

```python
BALL, COIN = 1, 2
ball.collision_type = BALL
coin.collision_type = COIN
```

Then say which function to call when these two kinds meet:

```python
def touch_coin(space, arbiter):
    ball, coin = arbiter.shapes
    print('Got it!')
    return True

space.add_collision_handler(BALL, COIN, begin=touch_coin)
```

The **arbiter** knows everything about this meeting. `arbiter.shapes` are the two shapes, in the same
order as in `add_collision_handler`.

## Four moments

| Name | When it runs | What you return |
|---|---|---|
| `begin` | Once, when they start to touch | `True`: bump. `False`: go through, until they let go |
| `pre_solve` | In every step while they touch, **before** they bump | `True`: bump. `False`: not in this step |
| `post_solve` | In every step while they touch, **after** they bumped | Nothing |
| `separate` | Once, when they let go | Nothing |

**Don't forget to return `True`** in `begin` and `pre_solve`. A function without a `return` gives back
`None`, and that counts as `False`: your things fall through each other.

## Remove something

You can't add or remove anything inside these functions, because Cymunk is still busy. Ask it to call
you when it is done:

```python
def touch_coin(space, arbiter):
    ball, coin = arbiter.shapes
    space.add_post_step_callback(remove_coin, coin)
    return False

def remove_coin(space, coin):
    space.remove(coin, coin.body)

space.add_collision_handler(BALL, COIN, begin=touch_coin)
```

The coin is also the *key*: if two balls touch it in the same step, it is still only removed once.

## How hard was it?

Only `post_solve` knows. Use it to break a vase, or to make a loud or a quiet sound:

```python
def after(space, arbiter):
    if arbiter.is_first_contact:
        x, y = arbiter.total_impulse.values()
        print('Bang!', cymunk.Vec2d(x, y).length)

space.add_collision_handler(BALL, FLOOR, post_solve=after)
```

`is_first_contact` is only True when they start to touch, so a ball that lies on the floor doesn't
bang all the time.

## Jump through a platform from below

`pre_solve` can look at the hero and decide every time:

```python
def platform(space, arbiter):
    hero, floor = arbiter.shapes
    return hero.body.velocity.y <= 0    # only stop it when it comes down

space.add_collision_handler(HERO, PLATFORM, pre_solve=platform)
```

## Everything else

`space.set_default_collision_handler` is for all things that don't have a function of their own. Its
functions are called **without the space**: `function(arbiter)`.

Everything that an arbiter knows is in the [reference](../reference/collisions.md).
