import gc
import weakref

import cymunk as cy
import pytest


def make_space(radius=10):
    '''Two circles, 30 apart, moving towards each other.'''
    space = cy.Space()
    circles = []
    for x, speed in ((0, 50), (30, -50)):
        body = cy.Body(1, 100)
        body.position = x, 0
        body.velocity = speed, 0
        circle = cy.Circle(body, radius)
        circle.elasticity = 1.
        circle.collision_type = 1
        space.add(body, circle)
        circles.append(circle)
    return space, circles


def step(space, count=60):
    for _ in range(count):
        space.step(1 / 60.)


@pytest.mark.parametrize('result', [True, False, None])
def test_collision_handler(result):
    space, _ = make_space()
    calls = []

    def handler(name, value):
        def callback(space, arbiter):
            calls.append(name)
            return value
        return callback

    # What post_solve and separate return doesn't matter
    space.add_collision_handler(
        1, 1, handler('begin', True), handler('pre_solve', True),
        handler('post_solve', result), handler('separate', result))
    step(space)
    assert calls == ['begin', 'pre_solve', 'post_solve', 'separate']


@pytest.mark.parametrize('result', [True, False, None])
def test_default_collision_handler(result):
    space, _ = make_space()
    calls = []

    def handler(name, value):
        def callback(arbiter, *args, **kwargs):
            calls.append((name, args, kwargs))
            return value
        return callback

    space.set_default_collision_handler(
        handler('begin', True), handler('pre_solve', True),
        handler('post_solve', result), handler('separate', result),
        'extra', key='word')
    step(space)
    assert calls == [
        (name, ('extra',), {'key': 'word'})
        for name in ('begin', 'pre_solve', 'post_solve', 'separate')]


def test_begin_can_ignore_collision():
    space, circles = make_space()
    space.add_collision_handler(1, 1, begin=lambda space, arbiter: False)
    step(space)
    assert circles[0].body.position.x > circles[1].body.position.x


def test_contacts():
    space, _ = make_space()
    assert space.contacts == []
    most = 0
    for _ in range(60):
        space.step(1 / 60.)
        most = max(most, len(space.contacts))
    assert most == 1


def test_unsafe_circle_changes():
    space, (circle, other) = make_space()
    circle.unsafe_set_radius(3.5)
    bb = circle.cache_bb()
    assert (bb['l'], bb['r']) == pytest.approx((-3.5, 3.5))
    circle.unsafe_set_offset(cy.Vec2d(2, 5))
    bb = circle.cache_bb()
    assert (bb['l'], bb['r']) == pytest.approx((-1.5, 5.5))
    assert (bb['b'], bb['t']) == pytest.approx((1.5, 8.5))


def test_collision_type_changed_in_callback(capsys):
    space, circles = make_space()
    calls = []

    def callback(name):
        def func(space, arbiter):
            calls.append(name)
            circles[0].collision_type = circles[1].collision_type = 0
            return True
        return func

    space.add_collision_handler(
        1, 1, callback('begin'), callback('pre_solve'), callback('post_solve'))
    step(space)
    assert calls == ['begin', 'pre_solve', 'post_solve']
    assert capsys.readouterr().err == ''


def test_each_space_has_its_own_handlers():
    calls = []
    spaces = []
    for name in ('first', 'second'):
        space, _ = make_space()
        space.add_collision_handler(
            1, 1, begin=lambda space, arbiter, name=name: calls.append(
                (name, space)) or True)
        spaces.append(space)
    for space in spaces:
        step(space)
    assert calls == [('first', spaces[0]), ('second', spaces[1])]


def test_replaced_collision_handler():
    space, _ = make_space()
    calls = []
    for name in ('old', 'new'):
        space.add_collision_handler(
            1, 1, begin=lambda space, arbiter, name=name: calls.append(
                name) or True)
    step(space)
    assert calls == ['new']


def test_collision_handlers_are_freed():
    class Callback:
        def __call__(self, space, arbiter):
            return True

    space, _ = make_space()
    callback = Callback()
    space.add_collision_handler(1, 1, begin=callback)
    ref = weakref.ref(callback)
    del callback
    gc.collect()
    step(space)
    assert ref() is not None
    del space
    gc.collect()
    assert ref() is None
