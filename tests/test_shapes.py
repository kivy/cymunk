import cymunk as cy
import pytest


def make_space():
    space = cy.Space()
    space.gravity = 0, -900
    floor = cy.Segment(space.static_body, (-500, 0), (500, 0), 5)
    space.add_static(floor)
    return space, floor


def rest(space, body):
    """Let it fall, and return how high it is at the end"""
    for _ in range(600):
        space.step(1 / 60)
    return body.position.y


def width_and_height(shape):
    bb = shape.cache_bb()
    return bb['r'] - bb['l'], bb['t'] - bb['b']


@pytest.mark.parametrize('point', [tuple, lambda p: cy.Vec2d(*p)])
def test_segment_query(point):
    circle = cy.Circle(cy.Body(1, 1), 10)
    circle.cache_bb()
    hit = circle.segment_query(point((-30, 0)), point((30, 0)))
    assert hit.shape is circle
    assert hit.t == pytest.approx(1 / 3)
    assert (hit.n.x, hit.n.y) == pytest.approx((-1, 0))
    assert 'SegmentQueryInfo' in repr(hit)
    assert circle.segment_query(point((-30, 50)), point((30, 50))) is None


def test_queries_find_static_shapes(capsys):
    space, floor = make_space()
    body = cy.Body(1, 1)
    body.position = 0, 20
    ball = cy.Circle(body, 10)
    space.add(body, ball)
    space.step(1e-6)
    both = {floor, ball}

    bb = cy.BB(-50, -50, 50, 50)
    assert set(space.bb_query(bb)) == both

    found = []
    space.register_bb_query_func(found.append)
    space.space_bb_query(bb)
    assert set(found) == both

    found = []
    space.register_segment_query_func(lambda shape, t, n: found.append(shape))
    space.space_segment_query((0, 100), (0, -100))
    assert set(found) == both

    other = cy.Circle(cy.Body(1, 1), 15)
    assert set(space.shape_query(other)) == both
    assert capsys.readouterr().err == ''


def test_circle_radius():
    space, _ = make_space()
    body = cy.Body(1, 1000)
    body.position = 0, 100
    circle = cy.Circle(body, 10)
    space.add(body, circle)
    circle.radius = 50
    assert circle.radius == 50
    assert width_and_height(circle) == pytest.approx((100, 100))
    assert rest(space, body) == pytest.approx(55, abs=.5)
    circle.unsafe_set_radius(20)
    circle.unsafe_set_offset(cy.Vec2d(1, 2))
    assert (circle.radius, circle.offset.x, circle.offset.y) == (20, 1, 2)


def test_box_size():
    space, _ = make_space()
    body = cy.Body(1, 'inf')
    body.position = 0, 100
    box = cy.BoxShape(body, 10, 10)
    space.add(body, box)
    box.width = 60
    box.height = 40
    assert (box.width, box.height) == (60, 40)
    assert width_and_height(box) == pytest.approx((60, 40))
    assert {(abs(v.x), abs(v.y)) for v in box.get_local_vertices()} == {(30, 20)}
    assert rest(space, body) == pytest.approx(25, abs=.5)
    with pytest.raises(ValueError):
        box.width = 0
    assert box.width == 60


def test_static_shape_gets_bigger():
    space, _ = make_space()
    ground = cy.BoxShape(space.static_body, 100, 20)
    space.add_static(ground)
    ground.height = 200
    body = cy.Body(1, 'inf')
    body.position = 0, 300
    space.add(body, cy.Circle(body, 10))
    assert rest(space, body) == pytest.approx(110, abs=.5)


def test_joint_callback_can_be_removed(capsys):
    space, calls = cy.Space(), []
    a, b = cy.Body(1, 1), cy.Body(1, 1)
    joint = cy.PinJoint(a, b, (0, 0), (5, 0))
    space.add(a, b, joint)
    for name in ('pre_solve', 'post_solve'):
        setattr(joint, name, lambda joint, space: calls.append(1))
        space.step(1 / 60)
        setattr(joint, name, None)
        assert getattr(joint, name) is None
        space.step(1 / 60)
    assert len(calls) == 2
    assert capsys.readouterr().err == ''


@pytest.mark.parametrize('static', [True, False])
def test_segment_can_be_turned(static):
    space = cy.Space()
    space.gravity = 0, -100
    holder = space.static_body if static else cy.Body('INF', 'INF')
    floor = cy.Segment(holder, (0, -50), (0, 50), 1)
    (space.add_static if static else space.add)(floor)
    floor.a = -50, 0
    floor.b = 50, 0
    info = floor.segment_query((20, 40), (20, -40))
    assert (info.n.x, abs(info.n.y)) == pytest.approx((0, 1))
    body = cy.Body(1, 'inf')
    body.position = 20, 30
    space.add(body, cy.Circle(body, 5))
    assert rest(space, body) == pytest.approx(6, abs=.5)


def test_segment_gets_thicker():
    space = cy.Space()
    space.gravity = 0, -100
    floor = cy.Segment(space.static_body, (-50, 0), (50, 0), 1)
    space.add_static(floor)
    floor.radius = 40
    body = cy.Body(1, 'inf')
    body.position = 0, 90
    space.add(body, cy.Circle(body, 5))
    assert rest(space, body) == pytest.approx(45, abs=.5)


@pytest.mark.parametrize('size', [1e-3, .1, .7, 1, 10.5, 1e5])
@pytest.mark.parametrize('turned', [False, True])
def test_polygon_of_any_size(size, turned):
    corners = [(0, 0), (0, size), (size, size), (size, 0)]
    assert cy.is_clockwise(corners)
    assert not cy.is_clockwise(corners[::-1])
    poly = cy.Poly(cy.Body(1, 1), corners[::-1] if turned else corners)
    assert len(poly.get_vertices()) == 4
