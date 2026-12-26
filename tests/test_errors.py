"""Mistakes must raise a Python error, and not end the whole program."""
import cymunk as cy
import pytest


def make_ball(space=None, position=(0, 100), radius=10):
    body = cy.Body(1, 10)
    body.position = position
    circle = cy.Circle(body, radius)
    if space is not None:
        space.add(body, circle)
    return body, circle


class Space(cy.Space):
    """A space that remembers its floor"""


@pytest.fixture
def space():
    space = Space()
    space.gravity = 0, -900
    space.floor = cy.Segment(space.static_body, (-500, 0), (500, 0), 5)
    space.floor.collision_type = 2
    space.add_static(space.floor)
    return space


@pytest.mark.parametrize('value', [0, -1, float('nan')])
def test_mass_and_moment_must_be_positive(value):
    for arguments in ((value, 1), (1, value)):
        with pytest.raises(ValueError):
            cy.Body(*arguments)
    body = cy.Body(2, 3)
    with pytest.raises(ValueError):
        body.mass = value
    with pytest.raises(ValueError):
        body.moment = value
    assert (body.mass, body.moment) == (2, 3)


def test_polygon_with_a_dent():
    dent = [(0, 0), (10, 0), (5, 3), (10, 10), (0, 10)]
    with pytest.raises(ValueError, match='dent'):
        cy.Poly(cy.Body(1, 1), dent)
    square = [(0, 0), (10, 0), (10, 10), (0, 10)]
    for vertices in (square, square[::-1]):
        assert len(cy.Poly(cy.Body(1, 1), vertices).get_vertices()) == 4


def test_only_one_space(space):
    other = cy.Space()
    body, circle = make_ball(space)
    joint = cy.PinJoint(body, make_ball(space, (50, 100))[0], (0, 0), (0, 0))
    space.add(joint)
    for thing in (body, circle, joint):
        with pytest.raises(ValueError, match='already in a space'):
            other.add(thing)
    with pytest.raises(ValueError, match='already in a space'):
        other.add_static(space.floor)
    assert not (other.bodies or other.shapes or other.constraints)
    # It can move to the other space after it was removed
    space.remove(joint, circle, body)
    other.add(body, circle)
    other.step(1 / 60)


def test_static_shape_on_moving_body(space):
    body, _ = make_ball(space)
    with pytest.raises(ValueError, match='static_body'):
        space.add_static(cy.Circle(body, 5))


def test_sleep(space):
    with pytest.raises(ValueError):
        make_ball()[0].sleep()
    with pytest.raises(ValueError):
        space.static_body.sleep()
    space.sleep_time_threshold = 1
    body, _ = make_ball(space)
    body.sleep()
    body.sleep()
    assert body.is_sleeping


def in_callback(space, action):
    """Do something in a collision callback, and return its error"""
    errors = []

    def begin(space, arbiter):
        try:
            action()
        except Exception as error:
            errors.append(error)
        return True

    body, circle = make_ball(space)
    circle.collision_type = 1
    space.add_collision_handler(1, 2, begin=begin)
    for _ in range(60):
        space.step(1 / 60)
    assert errors, 'the ball did not touch the floor'
    return errors[0]


def test_changes_in_a_callback(space):
    body, circle = make_ball(space, (200, 9000))
    joint = cy.PinJoint(body, make_ball(space, (250, 9000))[0], (0, 0), (0, 0))
    space.add(joint)
    before = len(space.bodies), len(space.shapes), len(space.constraints)
    for action in (
            lambda: space.remove(body), lambda: space.remove(circle),
            lambda: space.remove(joint), lambda: space.remove_static(space.floor),
            lambda: make_ball(space), lambda: space.add(cy.Circle(body, 5)),
            lambda: space.add_static(cy.Circle(space.static_body, 5)),
            lambda: space.add(cy.PinJoint(body, body, (0, 0), (0, 0))),
            lambda: space.reindex_static(), lambda: space.reindex_shape(circle),
            lambda: body.sleep()):
        error = in_callback(space, action)
        assert isinstance(error, RuntimeError)
        assert 'add_post_step_callback' in str(error)
        ball = space.bodies[-1]
        space.remove(list(space.shapes.values())[-1], ball)
        assert before == (
            len(space.bodies), len(space.shapes), len(space.constraints))


def test_remove_after_the_step(space):
    body, circle = make_ball(space)
    circle.collision_type = 1

    def begin(space, arbiter):
        space.add_post_step_callback(
            lambda space, key: space.remove(circle, body), 'remove')
        return True

    space.add_collision_handler(1, 2, begin=begin)
    for _ in range(60):
        space.step(1 / 60)
    assert not space.bodies and not space.shapes


def test_post_step_callback_adds_another():
    space, calls = cy.Space(), []

    def first(space, key):
        calls.append(key)
        assert space.add_post_step_callback(
            lambda space, key: calls.append(key), 'second')

    space.add_post_step_callback(first, 'first')
    space.step(1 / 60)
    assert calls == ['first']
    space.step(1 / 60)
    space.step(1 / 60)
    assert calls == ['first', 'second']
