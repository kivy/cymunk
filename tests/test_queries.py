"""Finding shapes: at a point, in a box, along a line and under a shape."""
import cymunk as cy
import pytest

ALL_LAYERS = 0xffffffff


@pytest.fixture
def space():
    return cy.Space()


def add_ball(space, x, y=0, radius=10, **values):
    body = cy.Body(1, 1)
    body.position = x, y
    ball = cy.Circle(body, radius)
    for name, value in values.items():
        setattr(ball, name, value)
    space.add(body, ball)
    return ball


def test_point_query_first(space):
    left, right = add_ball(space, 0), add_ball(space, 100)
    assert space.point_query_first(cy.Vec2d(5, 5)) is left
    assert space.point_query_first(cy.Vec2d(100, 9)) is right
    assert space.point_query_first(cy.Vec2d(50, 0)) is None


def test_nearest_point_query(space):
    left, right = add_ball(space, 0), add_ball(space, 100)
    find = space.nearest_point_query_nearest
    assert find(cy.Vec2d(40, 0)) is left
    assert find(cy.Vec2d(60, 0)) is right
    # 30 away from the edge
    assert find(cy.Vec2d(40, 0), 29) is None
    assert find(cy.Vec2d(40, 0), 31) is left


def test_bb_query(space):
    balls = [add_ball(space, x) for x in (0, 100, 200)]
    assert set(space.bb_query(cy.BB(-5, -5, 105, 5))) == set(balls[:2])
    assert space.bb_query(cy.BB(40, -5, 60, 5)) == []


def test_space_bb_query(space):
    ball = add_ball(space, 0)
    add_ball(space, 100)
    found = []
    space.register_bb_query_func(found.append)
    space.space_bb_query(cy.BB(-5, -5, 5, 5))
    assert found == [ball]


def test_space_segment_query(space):
    near, far = add_ball(space, 100), add_ball(space, 200)
    add_ball(space, 100, 100)
    found = {}
    space.register_segment_query_func(
        lambda shape, t, n: found.update({shape: (t, n['x'], n['y'])}))
    space.space_segment_query((0, 0), (300, 0))
    assert set(found) == {near, far}
    assert found[near] == pytest.approx((90 / 300, -1, 0), abs=1e-5)
    assert found[far] == pytest.approx((190 / 300, -1, 0), abs=1e-5)


def test_shape_query(space):
    """The shape that asks doesn't have to be in the space"""
    ball = add_ball(space, 0)
    body = cy.Body(1, 1)
    test = cy.BoxShape(body, 20, 20)
    body.position = 15, 0
    assert space.shape_query(test) == [ball]
    body.position = 25, 0
    assert space.shape_query(test) == []


def test_layers(space):
    first = add_ball(space, 0, layers=1)
    third = add_ball(space, 0, layers=4)
    box = cy.BB(-5, -5, 5, 5)
    # Without anything, it is the first layer
    assert space.bb_query(box) == [first]
    assert space.bb_query(box, 4) == [third]
    assert space.bb_query(box, 2) == []
    assert set(space.bb_query(box, ALL_LAYERS)) == {first, third}
    assert space.point_query_first(cy.Vec2d(0, 0), 4) is third
    assert space.nearest_point_query_nearest(
        cy.Vec2d(0, 0), 100, 4) is third


def test_groups(space):
    mine = add_ball(space, 0, group=7)
    other = add_ball(space, 0)
    box = cy.BB(-5, -5, 5, 5)
    assert set(space.bb_query(box)) == {mine, other}
    assert space.bb_query(box, 1, 7) == [other]
    assert space.point_query_first(cy.Vec2d(0, 0), 1, 7) is other


def test_sensors(space):
    """A box finds them, and a point doesn't"""
    coin = add_ball(space, 0, sensor=True)
    assert space.bb_query(cy.BB(-5, -5, 5, 5)) == [coin]
    assert space.point_query_first(cy.Vec2d(0, 0)) is None
    assert space.nearest_point_query_nearest(cy.Vec2d(0, 0)) is None


def test_removed_shape_is_not_found(space):
    ball = add_ball(space, 0)
    space.remove(ball, ball.body)
    assert space.bb_query(cy.BB(-5, -5, 5, 5)) == []
    assert space.point_query_first(cy.Vec2d(0, 0)) is None


def test_moved_shape_is_found_after_reindex(space):
    ball = add_ball(space, 0)
    ball.body.position = 500, 0
    space.reindex_shape(ball)
    assert space.point_query_first(cy.Vec2d(500, 0)) is ball
    assert space.point_query_first(cy.Vec2d(0, 0)) is None


def test_spatial_hash_finds_the_same(space):
    balls = [add_ball(space, x) for x in range(0, 500, 50)]
    space.UseSpatialHash(20, 100)
    space.step(1 / 60)
    assert set(space.bb_query(cy.BB(-5, -5, 105, 5))) == set(balls[:3])
    assert space.point_query_first(cy.Vec2d(450, 0)) is balls[-1]


def test_shape_point_query():
    body = cy.Body(1, 1)
    box = cy.BoxShape(body, 20, 10)
    box.cache_bb()
    assert box.point_query(cy.Vec2d(9, 4))
    assert not box.point_query(cy.Vec2d(9, 6))
    body.position = 100, 0
    box.cache_bb()
    assert box.point_query(cy.Vec2d(109, 4))
    assert not box.point_query(cy.Vec2d(9, 4))
