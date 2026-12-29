"""What every joint does to its two bodies."""
import math

import cymunk as cy
import pytest
from test_movement import pair, run

ZERO = (0, 0)


@pytest.fixture
def space():
    space = cy.Space()
    space.gravity = 0, -100
    return space


def add_body(space, x, y):
    body = cy.Body(1, 100)
    body.position = x, y
    space.add(body)
    return body


def distance(a, b):
    return math.dist(pair(a.position), pair(b.position))


def test_pin_joint(space):
    """A pendulum: always 50 away, and swinging to the other side"""
    body = add_body(space, 50, 0)
    space.add(cy.PinJoint(space.static_body, body, ZERO, ZERO))
    places = []
    for _ in range(300):
        run(space, 1 / 60)
        places.append(pair(body.position))
        assert distance(space.static_body, body) == pytest.approx(50, abs=1)
    assert min(y for x, y in places) == pytest.approx(-50, abs=1)
    assert min(x for x, y in places) < -40


def test_slide_joint(space):
    """A rope: loose at first, and then it holds"""
    body = add_body(space, 0, -10)
    space.add(cy.SlideJoint(space.static_body, body, ZERO, ZERO, 0, 50))
    run(space, .5)
    assert body.position.y == pytest.approx(-22.5, abs=1)
    run(space, 5)
    assert body.position.y == pytest.approx(-50, abs=1)


def test_slide_joint_smallest_distance(space):
    body = add_body(space, 0, 60)
    space.add(cy.SlideJoint(space.static_body, body, ZERO, ZERO, 40, 100))
    run(space, 3)
    assert body.position.y == pytest.approx(40, abs=1)


@pytest.mark.parametrize('point', [
    [(0, 0)], [cy.Vec2d(0, 0)], [(0, 0), (-30, 0)],
    [cy.Vec2d(0, 0), cy.Vec2d(-30, 0)]])
def test_pivot_joint(space, point):
    """A door: the hinge stays, and the body can turn around it"""
    body = add_body(space, 30, 0)
    space.add(cy.PivotJoint(space.static_body, body, *point))
    run(space, .5)
    assert body.angle < -.1
    assert pair(body.local_to_world(cy.Vec2d(-30, 0))) == pytest.approx(
        ZERO, abs=1)


def test_groove_joint(space):
    """A rail of 40 that goes down: it slides to the end, and stops"""
    body = add_body(space, 0, 0)
    space.add(cy.GrooveJoint(space.static_body, body, ZERO, (0, -40), ZERO))
    body.velocity = 100, 0
    run(space, 3)
    assert pair(body.position) == pytest.approx((0, -40), abs=1)


def test_damped_spring(space):
    """It ends where the spring is as strong as the weight: 100 / 10"""
    body = add_body(space, 0, -20)
    space.add(cy.DampedSpring(
        space.static_body, body, ZERO, ZERO, 50, 10, 2))
    run(space, 20)
    assert body.position.y == pytest.approx(-60, abs=.5)


def test_spring_without_damping_does_not_stop(space):
    space.gravity = 0, 0
    body = add_body(space, 70, 0)
    space.add(cy.DampedSpring(
        space.static_body, body, ZERO, ZERO, 50, 10, 0))
    run(space, 20)
    places = []
    for _ in range(180):
        run(space, 1 / 60)
        places.append(body.position.x)
    assert min(places) == pytest.approx(30, abs=2)
    assert max(places) == pytest.approx(70, abs=2)


def test_damped_rotary_spring(space):
    a, b = add_body(space, 0, 0), add_body(space, 50, 0)
    space.add(cy.DampedRotarySpring(a, b, 1, 1000, 200))
    run(space, 10)
    assert a.angle - b.angle == pytest.approx(1, abs=.01)


@pytest.mark.parametrize('spin, end', [(3, .5), (-3, -.25)])
def test_rotary_limit_joint(space, spin, end):
    body = add_body(space, 0, 0)
    space.add(cy.RotaryLimitJoint(space.static_body, body, -.25, .5))
    body.angular_velocity = spin
    run(space, 2)
    assert body.angle == pytest.approx(end, abs=.05)


def test_gear_joint(space):
    """`a` turns three times while `b` turns once"""
    a, b = add_body(space, 0, 0), add_body(space, 50, 0)
    space.add(cy.GearJoint(a, b, 0, 3))
    b.angular_velocity = 5
    run(space, 2)
    assert b.angle > .5
    assert a.angle == pytest.approx(3 * b.angle, abs=.05)


def test_gear_joint_phase(space):
    a, b = add_body(space, 0, 0), add_body(space, 50, 0)
    space.add(cy.GearJoint(a, b, .5, 1))
    run(space, 3)
    assert b.angle - a.angle == pytest.approx(.5, abs=.01)


def test_max_force(space):
    """The weight is 100, so a joint with 50 gives way"""
    strong, weak = add_body(space, 0, 0), add_body(space, 0, 0)
    for body, force in (strong, 200), (weak, 50):
        joint = cy.PivotJoint(space.static_body, body, ZERO, ZERO)
        joint.max_force = force
        space.add(joint)
    run(space, 1)
    assert strong.position.y == pytest.approx(0, abs=1)
    assert weak.position.y == pytest.approx(-25, abs=2)


def test_impulse(space):
    """Holding a weight of 100 for one step takes 100 / 60"""
    body = add_body(space, 0, -50)
    joint = cy.PinJoint(space.static_body, body, ZERO, ZERO)
    space.add(joint)
    run(space, 1)
    assert joint.impulse == pytest.approx(100 / 60, abs=.05)
    assert (joint.a, joint.b) == (space.static_body, body)


def test_removed_joint_lets_go(space):
    body = add_body(space, 0, -50)
    joint = cy.PinJoint(space.static_body, body, ZERO, ZERO)
    space.add(joint)
    run(space, 1)
    space.remove(joint)
    assert space.constraints == []
    run(space, 1)
    assert body.position.y < -90


@pytest.mark.parametrize('name, args, changes', [
    ('GrooveJoint', (ZERO, (5, 0), ZERO),
     {'groove_a': (1, 2), 'groove_b': (9, 2), 'anchor2': (3, 4)}),
    ('PinJoint', (ZERO, ZERO), {'anchor1': (1, 2), 'anchor2': (3, 4)}),
    ('PivotJoint', (ZERO, ZERO), {'anchor1': (1, 2), 'anchor2': (3, 4)}),
    ('SlideJoint', (ZERO, ZERO, 1, 20),
     {'anchor1': (1, 2), 'anchor2': (3, 4), 'min': 5, 'max': 6}),
    ('DampedSpring', (ZERO, ZERO, 10, 5, 1),
     {'anchor1': (1, 2), 'anchor2': (3, 4), 'rest_length': 7,
      'stiffness': 8, 'damping': 9}),
    ('DampedRotarySpring', (0, 5, 1),
     {'rest_angle': 2, 'stiffness': 8, 'damping': 9}),
    ('RotaryLimitJoint', (-1, 1), {'min': -2, 'max': 2}),
    ('GearJoint', (0, 1), {'phase': 2, 'ratio': 4}),
])
def test_values_can_change(name, args, changes):
    joint = getattr(cy, name)(cy.Body(1, 1), cy.Body(1, 1), *args)
    changes = {**changes, 'max_force': 10, 'max_bias': 11, 'error_bias': .5}
    for key, value in changes.items():
        setattr(joint, key, value)
    # Only read them now, so that one can't overwrite another
    for key, value in changes.items():
        found = getattr(joint, key)
        assert (pair(found) if isinstance(found, dict) else found) == value
