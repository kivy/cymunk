'''Shapes: the outlines of bodies, which decide what bumps into what.'''

from libc.stdlib cimport malloc, free

def is_clockwise(points): 
    '''Check in which order the corners of a polygon go around.

    Args:
        points (list): the corners, such as `[(0, 0), (0, 10), (10, 0)]`.

    Returns:
        bool: True if they go around like the hands of a clock.
    '''
    cdef int a = 0, i = 0, j = 0
    cdef int l_points = len(points)
    for i in range(l_points):
        j = i + 1
        if j == l_points:
            j = 0
        a += points[i][0] * points[j][1] - points[i][1] * points[j][0]
    return a <= 0 #or is it the other way around?

def calc_area(points):
    '''Work out how big a polygon is.

    Args:
        points (list): the corners, as a list of tuples.

    Returns:
        number: the area. It is less than 0 if the corners go around like
        the hands of a clock.
    '''
    
    #ref: http://en.wikipedia.org/wiki/Polygon
    
    if len(points) < 3: return 0

    p1 = points[0]
    a = 0
    for p2 in points[1:] + [points[0]]:       
        a += p1[0] * p2[1] - p2[0] * p1[1]
        p1 = p2
    a = 0.5 * a
    
    return a

def calc_center(points):
    '''Find the middle of a polygon, where you could balance it on a finger.

    Args:
        points (list): the corners, as a list of tuples.

    Returns:
        tuple: x and y.
    '''
    
    #ref: http://en.wikipedia.org/wiki/Polygon
    
    assert len(points) > 0, "need at least 1 points to calculate the center"
    
    area = calc_area(points)
    
    p1 = points[0]
    cx = cy = 0
    for p2 in points[1:] + [points[0]]:       
        tmp = (p1[0] * p2[1] - p2[0] * p1[1])
        cx += (p1[0] + p2[0]) * tmp
        cy += (p1[1] + p2[1]) * tmp
        p1 = p2
    c = 1 / (6. * area) * cx, 1 / (6. * area) * cy
    return c

cdef class Shape:
    '''What all shapes have in common. Don't make one of these. Use `Circle`,
    `Segment`, `BoxShape` or `Poly`.

    A shape belongs to one body and moves with it. A body can have many
    shapes. Add the shape to the space too, or nothing bumps into it.'''

    def __init__(self):
        self._shape = NULL
        self.automanaged = 1

    def __dealloc__(self):
        if self.automanaged:
            cpShapeFree(self._shape)

    @property
    def sensor(self):
        '''bool: True if things go through it. It still calls your collision
        functions, so you find out that something is there. Use it for
        coins and doors.'''
        return self._shape.sensor

    @sensor.setter
    def sensor(self, is_sensor):
        self._shape.sensor = is_sensor

    @property
    def collision_type(self):
        '''number: what kind of thing it is, such as 1 for a ball and 2 for a
        coin. You choose the numbers. `Space.add_collision_handler` uses
        them.'''
        return self._shape.collision_type

    @collision_type.setter
    def collision_type(self, t):
        self._shape.collision_type = t

    @property
    def group(self):
        '''number: shapes with the same group go through each other. Use it
        for the parts of one figure. 0 means no group.'''
        return self._shape.group

    @group.setter
    def group(self, group):
        self._shape.group = group

    @property
    def layers(self):
        '''number: the layers that it is on. Two shapes only bump if they
        share a layer. Every layer has its own number: 1, 2, 4, 8 and so
        on, up to 32 layers. Add them up to use more than one: 1 + 4 is on
        the first and the third layer. It starts on all of them.'''
        return self._shape.layers

    @layers.setter
    def layers(self, layers):
        self._shape.layers = layers % 4294967296

    @property
    def elasticity(self):
        '''number: how bouncy it is. 0 doesn't bounce, and 1 bounces back
        almost fully. The values of the two shapes are multiplied, so if
        one of them is 0, nothing bounces.'''
        return self._shape.e

    @elasticity.setter
    def elasticity(self, e):
        self._shape.e = e

    @property
    def friction(self):
        '''number: how much it grips. 0 is like ice, and 1 is like rubber. It
        can be more than 1. The values of the two shapes are multiplied, so
        if one of them is 0, things slide.

        A few real ones: wood on wood 0.4, steel on steel 0.8, rubber on
        dry concrete 1.0, and rubber on wet concrete 0.3.'''
        return self._shape.u

    @friction.setter
    def friction(self, u):
        self._shape.u = u

    @property
    def surface_velocity(self):
        '''tuple: how fast its surface moves, for things that run or roll. It
        needs friction on both shapes.

        A player with `(50, 0)` runs to the right. A floor pushes the other
        way: to carry things to the right, a conveyor belt needs
        `(-50, 0)`.'''
        return (self._shape.surface_v.x, self._shape.surface_v.y)

    @surface_velocity.setter
    def surface_velocity(self, surf):
        self._shape.surface_v = cpv(surf[0], surf[1])

    @property
    def body(self):
        '''Body: the body that it belongs to.'''
        return self._body

    @property
    def _hashid_private(self):
        return self._shape.hashid_private

    def cache_bb(self):
        '''Work out the box around the shape again, for the place where its
        body is now.

        Returns:
            dict: its left, bottom, right and top, as
            `{'l': -9.0, 'b': -8.0, 'r': 11.0, 't': 12.0}`.
        '''
        return cpShapeCacheBB(self._shape)

    def point_query(self, p):
        '''Check if a point is inside the shape. Call `cache_bb` first if the
        body has moved since the last step.

        Args:
            p (Vec2d): the point in the world. A tuple doesn't work here.

        Returns:
            bool: True if it is inside.
        '''
        return cpShapePointQuery(self._shape, cpv(p.x, p.y))

    def segment_query(self, start, end):
        '''Check if a line hits the shape, like a laser.

        Args:
            start (Vec2d or tuple): where the line starts, in the world.
            end (Vec2d or tuple): where the line ends.

        Returns:
            SegmentQueryInfo: where it hits, or None if it doesn't.
        '''
        cdef cpSegmentQueryInfo info
        if cpShapeSegmentQuery(self._shape, cpv(start[0], start[1]), cpv(end[0], end[1]), &info):
            return SegmentQueryInfo(self, start, end, info.t, Vec2d(info.n.x, info.n.y))
        return None

    cdef void _reindex(self) noexcept:
        # The space keeps the outline of shapes that don't move, so tell it that
        # the outline is new. In a callback the space can't do that.
        cdef cpSpace *space = cpShapeGetSpace(self._shape)
        if space != NULL and not cpSpaceIsLocked(space):
            cpSpaceReindexShape(space, self._shape)


cdef class Circle(Shape):
    '''A round shape. It is the simplest one, and the fastest.

    Args:
        body (Body): the body that it belongs to.
        radius (number): from its middle to its edge.
        offset (tuple): how far its middle is from the middle of the body.
    '''

    def __init__(self, Body body, cpFloat radius, offset=(0, 0)):
        Shape.__init__(self)
        self._body = body
        self.radius = radius
        self.offset = cpv(offset[0], offset[1])
        self._shape = cpCircleShapeNew(body._body, radius, cpv(offset[0], offset[1]))
        #self._cs = ct.cast(self._shape, ct.POINTER(cp.cpCircleShape))

    def unsafe_set_radius(self, r):
        '''Change the radius, but don't tell the space. Set the variable
        `radius` instead, which does both.

        Args:
            r (number): the new radius.
        '''
        self.radius = r
        cpCircleShapeSetRadius(self._shape, r)

    def unsafe_set_offset(self, o):
        '''Move the circle on its body. It is called unsafe because it can
        suddenly be inside something else, and is then pushed out hard. If
        it is a static shape, call `space.reindex_static()` afterwards.

        Args:
            o (Vec2d): how far its middle is from the middle of the body. A
                tuple doesn't work here.
        '''
        self.offset = cpv(o.x, o.y)
        cpCircleShapeSetOffset(self._shape, cpv(o.x, o.y))

    @property
    def offset(self):
        '''Vec2d: how far its middle is from the middle of the body. Change it
        with `unsafe_set_offset`.'''
        return Vec2d(self.offset.x, self.offset.y)

    @property
    def radius(self):
        '''number: from its middle to its edge. If you make it bigger while it
        touches something, it is pushed out.'''
        return self.radius

    @radius.setter
    def radius(self, radius):
        self.radius = radius
        cpCircleShapeSetRadius(self._shape, radius)
        self._reindex()

    def _get_radius(self):
        return self.radius
    #radius = property(_get_radius)

    #def _get_offset (self):
    #    return cp.cpCircleShapeGetOffset(self._shape)
    #offset = property(_get_offset)


cdef class Segment(Shape):
    '''A line with round ends. Use it for floors and walls. Lines don't bump
    into other lines, unless you call
    `enable_segment_to_segment_collisions`.

    Args:
        body (Body): the body that it belongs to. For a floor, use
            `space.static_body`.
        a (Vec2d or tuple): where it starts, seen from the middle of the
            body.
        b (Vec2d or tuple): where it ends.
        radius (number): half of how thick it is. Fast things can go
            through a thin floor, so make it thick.
    '''

    def __init__(self, Body body, a, b, cpFloat radius):
        Shape.__init__(self)
        self._body = body
        self._shape = cpSegmentShapeNew(body._body, cpv(a[0], a[1]), cpv(b[0], b[1]), radius)
        self._segment_shape = <cpSegmentShape *>self._shape

    @property
    def a(self):
        '''Vec2d: where the line starts, seen from the middle of the body.
        Don't turn the line by changing its ends, because it doesn't
        collide properly afterwards. Make a new `Segment` instead.'''
        return Vec2d(self._segment_shape.a.x, self._segment_shape.a.y)

    @a.setter
    def a(self, a):
        self._segment_shape.a = cpv(a[0], a[1])

    @property
    def b(self):
        '''Vec2d: where the line ends, seen from the middle of the body. See
        `a` before you change it.'''
        return Vec2d(self._segment_shape.b.x, self._segment_shape.b.y)

    @b.setter
    def b(self, a):
        self._segment_shape.b = cpv(a[0], a[1])

    @property
    def radius(self):
        '''number: half of how thick the line is. After you change it on a
        static shape, call `space.reindex_static()`.'''
        # TODO
        '''
        The thickness of the segment
        '''
        return self._segment_shape.r

    @radius.setter
    def radius(self, r):
        self._segment_shape.r = r

# FIXME: This class is absent in Pymunk API,
#        so it should be marked as depricated
#        and ridded then. Poly.create_box
#        should be used instead 
#   This class is documented in the chipmunk2d api. I am 
#   more interested in producing a wrapper of chipmunk2d than 
#   compatibility with pymunk. -Kovak

cdef class BoxShape(Poly):
    '''A box, with the middle of the body in its middle.

    Args:
        body (Body): the body that it belongs to.
        width (number): from left to right.
        height (number): from bottom to top.
        offset (tuple): how far its middle is from the middle of the body.
    '''

    def __init__(self, Body body, width, height, offset=(0,0)):
        cdef float x = width  * 0.5
        cdef float y = height * 0.5
        Poly.__init__(self, body, ((-x, -y), (-x, y), (x, y), (x, -y)), offset)
        self.width = width
        self.height = height

    @property
    def width(self):
        '''number: from left to right. It must be more than 0.'''
        return self.width

    @width.setter
    def width(self, width):
        self._set_size(width, self.height)

    @property
    def height(self):
        '''number: from bottom to top. It must be more than 0.'''
        return self.height

    @height.setter
    def height(self, height):
        self._set_size(self.width, height)

    cdef int _set_size(self, width, height) except -1:
        cdef double x = check_positive('width', width) * 0.5
        cdef double y = check_positive('height', height) * 0.5
        self._vertices[0] = cpv(-x, -y)
        self._vertices[1] = cpv(-x, y)
        self._vertices[2] = cpv(x, y)
        self._vertices[3] = cpv(x, -y)
        cpPolyShapeSetVerts(self._shape, 4, self._vertices, self._offset)
        self.width = width
        self.height = height
        self._reindex()
        return 0


cdef class Poly(Shape):
    '''A shape with corners. It can't have a dent: a triangle works, and a
    star doesn't. For a star, put several polygons on the same body.

    .. code-block:: python

        triangle = Poly(body, [(-20, -10), (0, 25), (20, -10)])

    If the polygon is smaller than about 1, list the corners in the
    direction of the hands of a clock, because the order can't be corrected
    for you.

    Args:
        body (Body): the body that it belongs to.
        vertices (list): its corners, seen from the middle of the body.
        offset (tuple): how far to move all corners.
        auto_order_vertices (bool): turn the order of the corners around if
            it is wrong.
    '''

    def __init__(self, Body body, vertices, offset=(0, 0), auto_order_vertices=True):
        Shape.__init__(self)
        self._vertices = NULL
        self._body = body
        self._offset = cpv(offset[0], offset[1])

        if not len(vertices):
            raise Exception('No vertices passed')

        #original: if auto_order_vertices and not u.is_clockwise(vertices):
        self._vertices_count = len(vertices)
        if auto_order_vertices and not is_clockwise(vertices):
            i_vs = zip(range(len(vertices)-1, -1, -1), vertices)
        else:
            i_vs = zip(range(len(vertices)), vertices)

        self._vertices = <cpVect *>malloc(sizeof(cpVect) * self._vertices_count)
        for i, vertex in i_vs:
            self._vertices[i] = cpv(vertex[0], vertex[1])

        if not cpPolyValidate(self._vertices, self._vertices_count):
            raise ValueError(
                'The polygon has a dent, or its vertices are in the wrong order. '
                'Use several polygons without dents on the same body instead')

        self._shape = cpPolyShapeNew(body._body, len(vertices), self._vertices,
                self._offset)

    def __dealloc__(self):
        if self._vertices != NULL:
            free(self._vertices)

    #@staticmethod
    #def create_box(body, size=(10,10)):
    #    x,y = size[0]*.5,size[1]*.5
    #    vs = [(-x,-y),(-x,y),(x,y),(x,-y)]
    #    return Poly(body,vs)

    #def get_points(self):
    #    points = []
    #    rv = self._body.rotation_vector
    #    bp = self._body.position
    #    vs = self.verts
    #    o = self.offset
    #    for i in range(len(vs)):
    #        p = (vs[i]+o).cpvrotate(rv)+bp
    #        points.append(Vec2d(p))
    #    return points

    @staticmethod
    def create_box(body, size=(10, 10), offset=(0, 0)):
        '''Make a box as a `Poly`. `BoxShape` does the same, and you can
        change its size later.

        Args:
            body (Body): the body that it belongs to.
            size (tuple): width and height.
            offset (tuple): how far its middle is from the middle of the
                body.

        Returns:
            Poly: the box.
        '''
        x, y = size[0] * .5, size[1] * .5
        vs = [(-x, -y), (-x, y), (x, y), (x, -y)]
        return Poly(body, vs, offset)

    @property
    def offset(self):
        '''Vec2d: how far all corners are moved from the middle of the body.'''
        return Vec2d(self._offset.x, self._offset.y)

    def get_vertices(self): 
        '''Get the corners where they are in the world now, for example to
        draw them.

        Returns:
            list: the corners, as `Vec2d` objects.
        '''
        cdef int i
        cdef list points = []
        cdef object points_a = points.append
        cdef Body body = self._body
        cdef cpBody* ibody = body._body
        cdef cpVect rv = ibody.rot
        cdef cpVect bp = ibody.p
        cdef cpVect o = self._offset
        cdef cpVect * vertices = self._vertices
        cdef cpVect vert
        cdef cpVect p
        for i in range(self._vertices_count):
            vert = vertices[i]
            p = cpvadd(cpvrotate((cpvadd(vert, o)), rv), bp)
            points_a(Vec2d(p.x, p.y))
            
        return points

    def get_local_vertices(self): 
        '''Get the corners seen from the middle of the body, without the
        `offset`.

        Returns:
            list: the corners, as `Vec2d` objects.
        '''
        cdef int i
        cdef list points = []
        cdef object points_a = points.append
        cdef cpVect * vertices = self._vertices
        cdef cpVect vert
        for i in range(self._vertices_count):
            vert = vertices[i]
            points_a(Vec2d(vert.x, vert.y))
            
        return points


cdef class SegmentQueryInfo:
    '''Where a line hits a shape. You get one from `Shape.segment_query`.

    To find the point, go along the line: `start + (end - start) * info.t`,
    with `start` and `end` as `Vec2d` objects.'''

    cdef object _shape, _start, _end, _t, _n

    def __cinit__(self, shape, start, end, t, n):
        self._shape = shape
        self._t = t
        self._n = n
        self._start = start
        self._end = end

    def __repr__(self):
        return 'SegmentQueryInfo(%r, %r, %r, %r, %r)' % (
            self.shape, self._start, self._end, self.t, self.n)

    @property
    def shape(self):
        '''Shape: the shape that was hit.'''
        return self._shape

    @property
    def t(self):
        '''number: how far along the line the hit is, from 0 at its start to 1
        at its end.'''
        return self._t

    @property
    def n(self):
        '''Vec2d: the direction in which the surface points there, with a
        length of 1.'''
        return self._n

    #def get_hit_point(self):
    #    return Vec2d(self._start).interpolate_to(self._end, self.t)

    #def get_hit_distance(self):
    #    return Vec2d(self._start).get_distance(self._end) * self.t
