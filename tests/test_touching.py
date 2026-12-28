"""What happens when shapes meet: bouncing, sliding, and going through."""
import math

import cymunk as cy
import pytest
from test_movement import pair, run


@pytest.fixture
def space():
    space = cy.Space()
    space.gravity = 0, -500
    return space


def add_floor(space, **values):
    floor = cy.Segment(space.static_body, (-2000, 0), (2000, 0), 5)
    for name, value in values.items():
        setattr(floor, name, value)
    space.add_static(floor)
    return floor


def add_box(space, x, y, **values):
    """A box of 20 that can't turn, so that it only slides"""
    body = cy.Body(1, math.inf)
    body.position = x, y
    box = cy.BoxShape(body, 20, 20)
    for name, value in values.items():
        setattr(box, name, value)
    space.add(body, box)
    return box


def test_lands_on_the_floor(space):
    add_floor(space)
    box = add_box(space, 0, 100)
    run(space, 3)
    assert box.body.position.y == pytest.approx(15, abs=.5)


@pytest.mark.parametrize('floor, box, bounces', [
    (1, .8, True), (1, 0, False), (0, 1, False)])
def test_elasticity(space, floor, box, bounces):
    """The two values are multiplied"""
    add_floor(space, elasticity=floor)
    shape = add_box(space, 0, 100, elasticity=box)
    highest = 0
    hit = False
    for _ in range(180):
        run(space, 1 / 60)
        hit = hit or shape.body.position.y < 17
        if hit:
            highest = max(highest, shape.body.position.y - 15)
    # It fell 85, and .8 times the speed goes .8 * .8 as high
    assert highest == pytest.approx(85 * .64 if bounces else 0, abs=6)


@pytest.mark.parametrize('friction, stops', [(0, False), (.5, True)])
def test_friction(space, friction, stops):
    add_floor(space, friction=1)
    box = add_box(space, 0, 15, friction=friction)
    box.body.velocity = 100, 0
    run(space, 1)
    if stops:
        # 100 * 100 / (2 * .5 * 500)
        assert box.body.velocity.x == pytest.approx(0, abs=.01)
        assert box.body.position.x == pytest.approx(20, abs=2)
    else:
        assert box.body.position.x == pytest.approx(100, abs=.1)


def test_conveyor_belt(space):
    """To carry things to the right, a floor needs a speed to the left"""
    add_floor(space, friction=1, surface_velocity=(-50, 0))
    box = add_box(space, 0, 15, friction=1)
    run(space, 2)
    assert box.body.velocity.x == pytest.approx(50, abs=.5)


def test_runner(space):
    add_floor(space, friction=1)
    box = add_box(space, 0, 15, friction=1, surface_velocity=(50, 0))
    assert box.surface_velocity == (50, 0)
    run(space, 2)
    assert box.body.velocity.x == pytest.approx(50, abs=.5)


@pytest.mark.parametrize('floor, box, falls', [
    ({'layers': 1}, {'layers': 2}, True),
    ({'layers': 1 + 4}, {'layers': 4}, False),
    ({'group': 3}, {'group': 3}, True),
    ({'group': 3}, {'group': 4}, False),
    ({'group': 0}, {'group': 0}, False),
    ({'sensor': True}, {}, True),
    ({}, {}, False),
])
def test_go_through(space, floor, box, falls):
    add_floor(space, **floor)
    shape = add_box(space, 0, 50, **box)
    run(space, 1)
    assert (shape.body.position.y < 0) is falls


def test_sensor_still_calls(space):
    add_floor(space, sensor=True, collision_type=2)
    add_box(space, 0, 50, collision_type=1)
    calls = []
    space.add_collision_handler(
        1, 2, begin=lambda space, arbiter: calls.append('begin') or True,
        separate=lambda space, arbiter: calls.append('separate') or True)
    run(space, 2)
    assert calls == ['begin', 'separate']


def test_arbiter(space):
    floor = add_floor(space, friction=.5, elasticity=1, collision_type=2)
    box = add_box(space, 0, 50, friction=.5, elasticity=.5, collision_type=1)
    found = []

    def post_solve(space, arbiter):
        found.append((
            arbiter.shapes, arbiter.friction, arbiter.elasticity,
            arbiter.is_first_contact, pair(arbiter.total_impulse),
            arbiter.total_ke, len(arbiter.contacts)))
        return True

    speeds = []

    def begin(space, arbiter):
        speeds.append(box.body.velocity.y)
        return True

    space.add_collision_handler(1, 2, begin=begin, post_solve=post_solve)
    while not found:
        run(space, 1 / 60)
    shapes, friction, elasticity, first, impulse, energy, points = found[0]
    assert shapes == (box, floor)
    assert friction == pytest.approx(.25)
    assert elasticity == pytest.approx(.5)
    assert first
    assert points == 2
    assert impulse[0] == pytest.approx(0, abs=.01)
    # It has a mass of 1, so this is how much its speed changed
    assert abs(impulse[1]) == pytest.approx(
        box.body.velocity.y - speeds[0] + 500 / 60, abs=.5)
    assert energy > 0
    run(space, 5)
    assert not found[-1][3]


def test_change_friction_in_pre_solve(space):
    """Ice, but only for this kind of thing"""
    add_floor(space, friction=1, collision_type=2)
    box = add_box(space, 0, 15, friction=1, collision_type=1)
    box.body.velocity = 100, 0

    def pre_solve(space, arbiter):
        arbiter.friction = 0
        return True

    space.add_collision_handler(1, 2, pre_solve=pre_solve)
    run(space, 1)
    assert box.body.position.x == pytest.approx(100, abs=.1)


def test_coin_is_collected_once(space):
    """The example of add_post_step_callback, with two balls at a time"""
    add_box(space, -5, 50, collision_type=1, group=1)
    add_box(space, 5, 50, collision_type=1, group=1)
    coin = cy.Circle(space.static_body, 10)
    coin.collision_type = 2
    space.add_static(coin)
    answers, removed = [], []

    def remove_coin(space, coin, points):
        removed.append(points)
        space.remove_static(coin)

    def collect(space, arbiter):
        answers.append(space.add_post_step_callback(
            remove_coin, arbiter.shapes[1], points=5))
        return False

    space.add_collision_handler(1, 2, begin=collect)
    run(space, 1)
    assert answers == [True, False]
    assert removed == [5]
    assert space.static_shapes == []


def test_box_stands_on_a_tower(space):
    add_floor(space, friction=1)
    boxes = [add_box(space, 0, 15 + 20 * i, friction=1) for i in range(5)]
    run(space, 5)
    for i, box in enumerate(boxes):
        assert pair(box.body.position) == pytest.approx(
            (0, 15 + 20 * i), abs=1.5)


def test_corners():
    body = cy.Body(1, 1)
    box = cy.Poly.create_box(body, (20, 10), (5, 0))
    local = {(-10, -5), (-10, 5), (10, 5), (10, -5)}
    assert {pair(p) for p in box.get_local_vertices()} == local
    assert pair(box.offset) == (5, 0)
    body.position = 100, 0
    assert {pair(p) for p in box.get_vertices()} == {
        (x + 105, y) for x, y in local}
    body.angle = math.pi
    assert {(round(p.x), round(p.y)) for p in box.get_vertices()} == {
        (95 - x, -y) for x, y in local}


def test_area_and_center():
    square = [(0, 0), (0, 10), (10, 10), (10, 0)]
    assert cy.is_clockwise(square)
    assert not cy.is_clockwise(square[::-1])
    assert cy.calc_area(square) == -100
    assert cy.calc_area(square[::-1]) == 100
    assert cy.calc_center(square) == pytest.approx((5, 5))
    assert cy.calc_center([(0, 0), (0, 9), (9, 0)]) == pytest.approx((3, 3))
