import cymunk as cy
import pytest


def make_floor(space):
    floor = cy.Segment(space.static_body, (-50, 0), (50, 0), 1)
    space.add_static(floor)
    return floor


def make_ball(space):
    space.gravity = 0, -100
    body = cy.Body(1, 10)
    body.position = 0, 6
    space.add(body, cy.Circle(body, 5))
    return body


def step(space, count):
    for _ in range(count):
        space.step(1 / 60.)


def test_is_static():
    space = cy.Space()
    assert cy.Body().is_static
    assert space.static_body.is_static
    assert not cy.Body(1, 1).is_static


def test_static_body_cannot_be_added():
    space = cy.Space()
    with pytest.raises(Exception, match='static Body'):
        space.add(cy.Body())
    assert len(space.bodies) == 0


def test_shape_on_static_body():
    space = cy.Space()
    shape = cy.Circle(cy.Body(), 5)
    space.add(shape)
    step(space, 5)
    space.remove(shape)
    step(space, 5)
    assert len(space.shapes) == 0


def test_body_falls_asleep_on_static_body():
    space = cy.Space()
    floor = make_floor(space)
    ball = make_ball(space)
    space.sleep_time_threshold = 0.5
    step(space, 180)
    assert ball.is_sleeping


def test_body_stays_awake_by_default():
    space = cy.Space()
    floor = make_floor(space)
    ball = make_ball(space)
    step(space, 600)
    assert not ball.is_sleeping
