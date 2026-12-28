"""A sleeping body has to wake up when a game moves it."""
import cymunk as cy
import pytest


@pytest.fixture
def space():
    space = cy.Space()
    space.sleep_time_threshold = .5
    return space


def make_sleeper(space, x=0):
    body = cy.Body(1, 10)
    body.position = x, 0
    space.add(body, cy.Circle(body, 10))
    step(space, 1)
    assert body.is_sleeping
    return body


def step(space, seconds):
    for _ in range(round(seconds * 60)):
        space.step(1 / 60)


def test_velocity(space):
    body = make_sleeper(space)
    body.velocity = 60, 0
    assert not body.is_sleeping
    step(space, 1)
    assert body.position.x == pytest.approx(60)


def test_angular_velocity(space):
    body = make_sleeper(space)
    body.angular_velocity = 2
    step(space, 1)
    assert body.angle == pytest.approx(2)


def test_force(space):
    body = make_sleeper(space)
    body.force = cy.Vec2d(60, 0)
    step(space, 1)
    assert body.velocity.x == pytest.approx(60)


def test_torque(space):
    body = make_sleeper(space)
    body.torque = 10
    step(space, 1)
    assert body.angular_velocity == pytest.approx(1)


def test_force_just_before_it_sleeps():
    """It must not fall asleep in the same step in which it is pushed."""
    for frames in range(25, 35):
        space = cy.Space()
        space.sleep_time_threshold = .5
        body = cy.Body(1, 10)
        space.add(body, cy.Circle(body, 10))
        step(space, frames / 60)
        body.force = cy.Vec2d(60, 0)
        step(space, 1)
        assert body.velocity.x == pytest.approx(60), frames


def test_position(space):
    """The space has to notice the new place, so others can bump into it."""
    body = make_sleeper(space)
    body.position = 200, 0
    assert not body.is_sleeping
    space.step(1 / 60)
    assert space.point_query_first(cy.Vec2d(200, 0)) is not None
    assert space.point_query_first(cy.Vec2d(0, 0)) is None


def test_other_bodies_keep_sleeping(space):
    body, other = make_sleeper(space), make_sleeper(space, 500)
    body.velocity = 60, 0
    assert not body.is_sleeping
    assert other.is_sleeping


def test_falls_asleep_again(space):
    body = make_sleeper(space)
    body.velocity = 60, 0
    step(space, 1)
    body.velocity = 0, 0
    step(space, 1)
    assert body.is_sleeping


def test_in_a_callback(space):
    """Here the space is locked, so the body wakes up after the step."""
    sleeper = make_sleeper(space, 500)
    a, b = cy.Body(1, 10), cy.Body(1, 10)
    b.position = 5, 0
    space.add(a, cy.Circle(a, 10), b, cy.Circle(b, 10))

    def begin(space, arbiter):
        sleeper.velocity = 60, 0
        return True

    space.add_collision_handler(0, 0, begin=begin)
    step(space, 1)
    assert sleeper.position.x > 540


def test_without_a_space():
    """Bodies that aren't in a space can still be changed."""
    for body in cy.Body(1, 10), cy.Body():
        body.position = 1, 2
        body.velocity = 3, 4
        body.angular_velocity = body.torque = 5
        body.force = cy.Vec2d(6, 7)
        assert body.velocity == (3, 4)


def test_after_the_space_is_gone():
    space = cy.Space()
    space.sleep_time_threshold = .5
    bodies = [make_sleeper(space, x) for x in (0, 100)]
    for x in 5, 105:  # These touch the others, and don't sleep yet
        body = cy.Body(1, 10)
        body.position = x, 0
        space.add(body, cy.Circle(body, 10))
        bodies.append(body)
    step(space, .1)
    del space
    for body in bodies:
        body.velocity = 60, 0
        body.position = 1, 2
        assert body.velocity == (60, 0)
