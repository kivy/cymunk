"""Does a body move the way that the reference says?"""
import math

import cymunk as cy
import pytest

FRAME = 1 / 60


@pytest.fixture
def space():
    return cy.Space()


def add_body(space, position=(0, 0), mass=2, moment=100):
    body = cy.Body(mass, moment)
    body.position = position
    space.add(body)
    return body


def run(space, seconds):
    for _ in range(round(seconds / FRAME)):
        space.step(FRAME)


def pair(value):
    """Turn a Vec2d, or a dict such as {'x': 1, 'y': 2}, into a tuple"""
    if isinstance(value, dict):
        return value['x'], value['y']
    return value.x, value.y


def test_velocity(space):
    body = add_body(space)
    body.velocity = 60, -30
    run(space, 1)
    assert pair(body.position) == pytest.approx((60, -30), abs=.01)
    assert body.speed == pytest.approx(math.hypot(60, 30))


def test_gravity_is_the_same_for_every_mass(space):
    space.gravity = 0, -100
    light, heavy = add_body(space, mass=1), add_body(space, mass=1000)
    run(space, 1)
    # 100 / 2, but the steps add a little
    assert light.position.y == pytest.approx(-50, abs=2)
    assert heavy.position.y == pytest.approx(light.position.y)
    assert light.velocity.y == pytest.approx(-100, abs=.01)


def test_damping(space):
    """It is the part of the speed that is left after one second."""
    space.damping = .25
    body = add_body(space)
    body.velocity = 100, 0
    body.angular_velocity = 4
    run(space, 1)
    assert body.velocity.x == pytest.approx(25, abs=.1)
    assert body.angular_velocity == pytest.approx(1, abs=.01)


def test_spin(space):
    body = add_body(space)
    body.angular_velocity = 2
    run(space, 1)
    assert body.angle == pytest.approx(2, abs=.001)
    assert pair(body.rotation_vector) == pytest.approx(
        (math.cos(2), math.sin(2)), abs=.001)


def test_velocity_limit(space):
    space.gravity = 0, -1000
    body = add_body(space)
    body.velocity_limit = 50
    run(space, 1)
    assert body.speed == pytest.approx(50, abs=.01)


def test_angular_velocity_limit(space):
    body = add_body(space)
    body.angular_velocity_limit = 3
    body.torque = 100000
    run(space, 1)
    assert body.angular_velocity == pytest.approx(3, abs=.01)


def test_impulse(space):
    """A kick of 10 makes a mass of 2 faster by 5."""
    body = add_body(space, mass=2)
    body.apply_impulse((10, 0))
    assert pair(body.velocity) == pytest.approx((5, 0))
    assert body.angular_velocity == 0


def test_impulse_beside_the_middle(space):
    """To the right, above the middle: it spins like a clock."""
    body = add_body(space, mass=2, moment=100)
    body.apply_impulse((10, 0), (0, 5))
    assert pair(body.velocity) == pytest.approx((5, 0))
    assert body.angular_velocity == pytest.approx(-.5)


def test_force_stays_on(space):
    body = add_body(space, mass=2)
    body.apply_force((20, 0))
    run(space, 1)
    assert body.velocity.x == pytest.approx(10, abs=.01)
    run(space, 1)
    assert body.velocity.x == pytest.approx(20, abs=.01)
    body.reset_forces()
    assert pair(body.force) == (0, 0)
    run(space, 1)
    assert body.velocity.x == pytest.approx(20, abs=.01)


def test_reset_forces_takes_the_torque(space):
    body = add_body(space, moment=100)
    body.apply_force((0, 10), (5, 0))
    assert body.torque == pytest.approx(50)
    run(space, 1)
    assert body.angular_velocity == pytest.approx(.5, abs=.001)
    body.reset_forces()
    assert body.torque == 0


def test_local_and_world():
    body = cy.Body(1, 1)
    body.position = 50, 10
    body.angle = math.pi / 2
    # What is on its right is above it after a turn to the left
    assert pair(body.local_to_world(cy.Vec2d(5, 0))) == pytest.approx(
        (50, 15))
    assert pair(body.world_to_local((50, 15))) == pytest.approx(
        (5, 0), abs=1e-6)


def test_change_mass(space):
    body = add_body(space, mass=2)
    body.mass = 5
    body.moment = 20
    assert (body.mass, body.moment) == (5, 20)
    body.apply_impulse((10, 0), (0, -4))
    assert body.velocity.x == pytest.approx(2)
    assert body.angular_velocity == pytest.approx(2)


def test_data():
    body = cy.Body(1, 1)
    assert body.data is None
    body.data = 7
    assert body.data == 7


def test_only_bodies_in_the_space_move(space):
    space.gravity = 0, -100
    body, other = add_body(space), cy.Body(1, 1)
    assert not body.is_rogue
    assert other.is_rogue
    run(space, .5)
    space.remove(body)
    height = body.position.y
    assert height < 0
    run(space, .5)
    assert body.position.y == height
    assert other.position.y == 0


def test_moments():
    assert cy.moment_for_circle(2, 0, 10) == pytest.approx(100)
    # A ring is harder to spin than a disc
    assert cy.moment_for_circle(2, 10, 10) == pytest.approx(200)
    # Away from the middle: mass times distance times distance more
    assert cy.moment_for_circle(2, 0, 10, (3, 4)) == pytest.approx(150)
    assert cy.moment_for_box(12, 3, 4) == pytest.approx(25)
    box = [(-1.5, -2), (-1.5, 2), (1.5, 2), (1.5, -2)]
    assert cy.moment_for_poly(12, box) == pytest.approx(25)
    assert cy.moment_for_segment(
        12, cy.Vec2d(-5, 0), cy.Vec2d(5, 0)) == pytest.approx(100)
