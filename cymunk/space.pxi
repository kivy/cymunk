'''The space: the world that everything is in.'''

from cpython.ref cimport PyObject, Py_INCREF, Py_DECREF, Py_XDECREF


handlers = {}
    
cdef void _call_space_bb_query_func(cpShape *shape, void *data) noexcept:
    global handlers
    cdef Space space = <Space>data
    py_shape = space._get_shape(shape)
    if py_shape is not None:
        handlers['bb_query_func'](py_shape)


cdef void _call_bb_query_func(cpShape *shape, void *data) noexcept:
    cdef Space space = <Space>data
    py_shape = space._get_shape(shape)
    if py_shape is not None:
        space._add_query_hits(py_shape)


cdef void _call_space_segment_query_func(cpShape *shape, cpFloat t, cpVect n, void *data) noexcept:
    global handlers
    cdef Space space = <Space>data
    py_shape = space._get_shape(shape)
    if py_shape is not None:
        handlers['segment_query_func'](py_shape, t, n)


cdef void _call_shape_query_func(cpShape *shape, cpContactPointSet *points, void *data) noexcept:
    cdef Space space = <Space>data
    py_shape = space._get_shape(shape)
    if py_shape is not None:
        space._add_query_hits(py_shape)


cdef bool _call_collision_handler(cpArbiter *_arb, cpSpace *_space, void *data, int index) noexcept:
    # The callbacks come with the arbiter, and aren't looked up by the collision
    # types of its shapes, because a callback can change those.
    cdef object func = (<tuple>data)[index]
    if func is None:
        return True
    cdef Space space = <Space><void *>_space.data
    arbiter = Arbiter(space)
    arbiter._arbiter = _arb
    shape1, shape2 = arbiter.shapes
    if shape1 is None or shape2 is None:
        return True
    return True if func(space, arbiter) else False


cdef bool _call_collision_begin_func(cpArbiter *_arb, cpSpace *_space, void *data) noexcept:
    return _call_collision_handler(_arb, _space, data, 0)


cdef bool _call_collision_pre_solve_func(cpArbiter *_arb, cpSpace *_space, void *data) noexcept:
    return _call_collision_handler(_arb, _space, data, 1)


cdef void _call_collision_post_solve_func(cpArbiter *_arb, cpSpace *_space, void *data) noexcept:
    _call_collision_handler(_arb, _space, data, 2)


cdef void _call_collision_separate_func(cpArbiter *_arb, cpSpace *_space, void *data) noexcept:
    _call_collision_handler(_arb, _space, data, 3)


cdef bool _collision_begin_func(cpArbiter *_arb, cpSpace *_space, void *_data) noexcept:
    cdef PyObject *obj = <PyObject *>_data
    cdef Space space = <Space>obj
    cdef object func
    cdef Arbiter arbiter
    if space._default_handlers is not None:
        func = space._default_handlers[0]
        if func is not None:
            arbiter = Arbiter(space)
            arbiter._arbiter = _arb 
            if not func(arbiter,
                    *space._default_handlers[-2],
                    **space._default_handlers[-1]):
                return False
    return True

cdef bool _collision_pre_solve_func(cpArbiter *_arb, cpSpace *_space, void *_data) noexcept:
    cdef PyObject *obj = <PyObject *>_data
    cdef Space space = <Space>obj
    cdef object func
    cdef Arbiter arbiter
    if space._default_handlers is not None:
        func = space._default_handlers[1]
        if func is not None:
            arbiter = Arbiter(space)
            arbiter._arbiter = _arb
            if not func(arbiter,
                    *space._default_handlers[-2],
                    **space._default_handlers[-1]):
                return False

    return True

cdef void _collision_post_solve_func(cpArbiter *_arb, cpSpace *_space, void *_data) noexcept:
    cdef PyObject *obj = <PyObject *>_data
    cdef Space space = <Space>obj
    cdef object func
    cdef Arbiter arbiter
    if space._default_handlers is not None:
        func = space._default_handlers[2]
        if func is not None:
            arbiter = Arbiter(space)
            arbiter._arbiter = _arb
            func(arbiter,
                 *space._default_handlers[-2],
                 **space._default_handlers[-1])

cdef void _collision_seperate_func(cpArbiter *_arb, cpSpace *_space, void *_data) noexcept:
    cdef PyObject *obj = <PyObject *>_data
    cdef Space space = <Space>obj
    cdef object func
    cdef Arbiter arbiter
    if space._default_handlers is not None:
        func = space._default_handlers[3]
        if func is not None:
            arbiter = Arbiter(space)
            arbiter._arbiter = _arb
            func(arbiter,
                 *space._default_handlers[-2],
                 **space._default_handlers[-1])

cdef class Space:
    '''The world. It holds the bodies, shapes and joints, and moves them
    forward in time.

    .. code-block:: python

        space = Space()
        space.gravity = 0, -900
        space.add(body, shape)
        space.step(1 / 60)      # in every frame

    Args:
        iterations (int): how carefully it works. See the variable
            `iterations`.
    '''

    def __init__(self, int iterations=10):
        self._space = cpSpaceNew()
        self._space.iterations = iterations
        self._static_body = Body()
        self._static_body._body = self._space.staticBody
        self._static_body.automanaged = 0
        self._handlers = {}
        self._default_handlers = None
        self._post_step_callbacks = {}
        self._shapes = {}
        self._static_shapes = {}
        self._bodies = []
        self._constraints = []
        self.set_default_collision_handler()
        self._space.data = <cpDataPointer><void *>self
        self._query_hits = []
        #self._bodies = set()
        #self._constraints = set()

    def __dealloc__(self):
        self._static_body = None
        cpSpaceSetDefaultCollisionHandler(self._space, NULL, NULL, NULL, NULL, NULL)
        cpSpaceFree(self._space)

    @property
    def shapes(self):
        '''dict: the shapes that you added with `add`. The keys are numbers,
        so use `space.shapes.values()`. It is a copy.'''
        return dict(self._shapes)

    @property
    def static_shapes(self):
        '''list: the shapes that you added with `add_static`. It is a copy.'''
        return list(self._static_shapes.values())

    @property
    def bodies(self):
        '''list: the bodies that you added. It is a copy.'''
        return list(self._bodies)

    @property
    def constraints(self):
        '''list: the joints that you added. Don't change this list. Use `add`
        and `remove`.'''
        return self._constraints

    @property
    def static_body(self):
        '''Body: a body that never moves, for floors and walls. It is always
        there, so you don't have to add it.'''
        return self._static_body

    @property
    def iterations(self):
        '''int: how many times the space goes over all collisions in one step.
        It starts as 10. With more, piles of boxes stand better, but it
        takes longer.'''
        return self._space.iterations

    @iterations.setter
    def iterations(self, int iterations):
        self._space.iterations = iterations

    @property
    def gravity(self):
        '''Vec2d: how fast things get faster while they fall.
        `space.gravity = 0, -900` pulls them down. It starts as 0, 0.'''
        gravity = self._space.gravity
        return Vec2d(gravity.x, gravity.y)

    @gravity.setter
    def gravity(self, gravity):
        cdef Vec2d vec
        if isinstance(gravity, Vec2d):
            vec = gravity
            self._space.gravity = vec.v
        else:
            self._space.gravity = cpv(gravity[0], gravity[1])

    @property
    def damping(self):
        '''number: how much of their speed bodies keep every second. It starts
        as 1: they keep all of it. With 0.5 they lose half of it every
        second, as if they were in water.'''
        return self._space.damping

    @damping.setter
    def damping(self, damping):
        self._space.damping = damping

    @property
    def idle_speed_threshold(self):
        '''number: bodies that are slower than this can fall asleep. With 0,
        the space chooses it from the gravity.'''
        return self._space.idleSpeedThreshold

    @idle_speed_threshold.setter
    def idle_speed_threshold(self, idle_speed_threshold):
        self._space.idleSpeedThreshold = idle_speed_threshold

    @property
    def sleep_time_threshold(self):
        '''number: how many seconds bodies have to lie still before they fall
        asleep. Sleeping bodies cost almost no time. It starts without an
        end, so nothing sleeps. Try 0.5.'''
        return self._space.sleepTimeThreshold

    @sleep_time_threshold.setter
    def sleep_time_threshold(self, sleep_time_threshold):
        self._space.sleepTimeThreshold = sleep_time_threshold

    @property
    def collision_slop(self):
        '''number: how far shapes can sink into each other. It starts as 0.1.
        A little is good, because then things that lie on each other don't
        shake.'''
        return self._space.collisionSlop

    @collision_slop.setter
    def collision_slop(self, collision_slop):
        self._space.collisionSlop = collision_slop

    @property
    def collision_bias(self):
        '''number: how much of an overlap is left after one second. A smaller
        number pushes shapes apart faster. It starts as 0.0018.'''
        return self._space.collisionBias

    @collision_bias.setter
    def collision_bias(self, collision_bias):
        self._space.collisionBias = collision_bias

    @property
    def collision_persistence(self):
        '''int: how many steps the space remembers where two shapes touched.
        It starts as 3, and you rarely have to change it.'''
        return self._space.collisionPersistence

    @collision_persistence.setter
    def collision_persistence(self, collision_persistence):
        self._space.collisionPersistence = collision_persistence

    @property
    def enable_contact_graph(self):
        '''bool: remember which bodies touch, also when nothing can sleep. It
        starts turned off, and nothing in Cymunk needs it.'''
        return self._space.enableContactGraph

    @enable_contact_graph.setter
    def enable_contact_graph(self, enable_contact_graph):
        self._space.enableContactGraph = enable_contact_graph
            
    @property
    def contacts(self):
        '''list: all points where shapes touch right now, as `Contact`
        objects. Use it to draw them while you look for a mistake.'''
        if self._space.arbiters_private == NULL:
            return []
        cdef list ret = []
        cdef cpArray *arr = <cpArray *>self._space.arbiters_private
        cdef unsigned int i, j, n = arr[0].num
        cdef cpArbiter **data = <cpArbiter**>arr[0].arr
        cdef cpArbiter *cp_arbiter
        cdef cpContactPointSet point_set
        cdef cpVect point, normal
        for i in range(n):
            cp_arbiter = data[i]
            # just to be sure
            if cp_arbiter == NULL:
                continue
            point_set = cpArbiterGetContactPointSet(cp_arbiter)
            for j in range(point_set.count):
                point = cpArbiterGetPoint(cp_arbiter, j)
                normal = cpArbiterGetNormal(cp_arbiter, j)
                ret.append(Contact(
                    Vec2d(point.x, point.y),
                    Vec2d(normal.x, normal.y),
                    cpArbiterGetDepth(cp_arbiter, j)))
        return ret

    def add(self, *objs):
        '''Add bodies, shapes and joints. Not possible in a callback: see
        `add_post_step_callback`.

        Args:
            objs (Body, Shape or Constraint): what to add. You can also
                give lists.
        '''
        for o in objs:
            if isinstance(o, Body):
                if o.is_static:
                    raise Exception('Cannot add a static Body in Space')
                self.add_body(o)
            elif isinstance(o, Shape):
                self.add_shape(o)
            elif isinstance(o, Constraint):
                self.add_constraint(o)
            else:
                for oo in o:
                    self.add(oo)

    def add_static(self, *objs):
        '''Add shapes that never move, such as floors and walls. Their body
        must not be in the space. Use `space.static_body`.

        Args:
            objs (Shape): what to add. You can also give lists.
        '''
        for o in objs:
            if isinstance(o, Shape):
                self.add_static_shape(o)
            else:
                for oo in o:
                    self.add_static(oo)

    def add_shape(self, Shape shape):
        '''Add one shape. `add` does this for you.

        Args:
            shape (Shape): what to add.

        Returns:
            Shape: the same shape.
        '''
        assert shape._hashid_private not in self._shapes, "shape already added to space"
        if cpShapeGetSpace(shape._shape) != NULL:
            raise ValueError('The shape is already in a space')
        check_unlocked(self._space)
        self._shapes[shape._hashid_private] = shape
        cpSpaceAddShape(self._space, shape._shape)
        return shape

    def add_static_shape(self, Shape static_shape):
        '''Add one shape that never moves. `add_static` does this for you.

        Args:
            static_shape (Shape): what to add.

        Returns:
            Shape: the same shape.
        '''
        assert static_shape._hashid_private not in self._static_shapes, "shape already added to space"
        if cpShapeGetSpace(static_shape._shape) != NULL:
            raise ValueError('The shape is already in a space')
        check_unlocked(self._space)
        if not cpBodyIsRogue(static_shape._body._body):
            raise ValueError(
                'A static shape needs a body that is not in the space, such as '
                'space.static_body')
        self._static_shapes[static_shape._hashid_private] = static_shape
        cpSpaceAddStaticShape(self._space, static_shape._shape)
        return static_shape
    
    def add_constraint(self, Constraint constraint):
        '''Add one joint. `add` does this for you.

        Args:
            constraint (Constraint): what to add.

        Returns:
            Constraint: the same joint.
        '''
        assert constraint not in self._constraints, "constraint allready added to space"
        if constraint._constraint.space_private != NULL:
            raise ValueError('The constraint is already in a space')
        check_unlocked(self._space)
        self._constraints.append(constraint)
        cpSpaceAddConstraint(self._space, constraint._constraint)
        return constraint

    def add_body(self, Body body):
        '''Add one body. `add` does this for you.

        Args:
            body (Body): what to add.

        Returns:
            Body: the same body.
        '''
        assert body not in self._bodies, "body already added to space"
        if cpBodyGetSpace(body._body) != NULL:
            raise ValueError('The body is already in a space')
        check_unlocked(self._space)
        self._bodies.append(body)
        cpSpaceAddBody(self._space, body._body)
        return body

    def remove(self, *objs):
        '''Take bodies, shapes and joints out again. If you remove a body,
        also remove its shapes and joints, because they stay in the space
        otherwise. Not possible in a callback: see
        `add_post_step_callback`.

        Args:
            objs (Body, Shape or Constraint): what to remove. You can also
                give lists.
        '''
        for o in objs:
            if isinstance(o, Body):
                self._remove_body(o)
            elif isinstance(o, Shape):
                self._remove_shape(o)
            elif isinstance(o, Constraint):
                self._remove_constraint(o)

            else:
                for oo in o:
                    self.remove(oo)

    def remove_static(self, *objs):
        '''Take shapes out that you added with `add_static`.

        Args:
            objs (Shape): what to remove. You can also give lists.
        '''
        for o in objs:
            if isinstance(o, Shape):
                self._remove_static_shape(o)
            else:
                for oo in o:
                    self.remove_static(oo)

    def _remove_shape(self, Shape shape):
        check_unlocked(self._space)
        del self._shapes[shape._hashid_private]
        cpSpaceRemoveShape(self._space, shape._shape)

    def _remove_static_shape(self, Shape static_shape):
        check_unlocked(self._space)
        del self._static_shapes[static_shape._hashid_private]
        cpSpaceRemoveStaticShape(self._space, static_shape._shape)

    def _remove_body(self, Body body):
        check_unlocked(self._space)
        self._bodies.remove(body)
        cpSpaceRemoveBody(self._space, body._body)

    def _remove_constraint(self, Constraint constraint):
        check_unlocked(self._space)
        self._constraints.remove(constraint)
        cpSpaceRemoveConstraint(self._space, constraint._constraint)


    cdef object _get_shape(self, cpShape *_shape):
        hashid_private = _shape.hashid_private
        if hashid_private in self._shapes:
            return self._shapes[hashid_private]
        elif hashid_private in self._static_shapes:
            return self._static_shapes[hashid_private]
        return None


    def reindex_static(self):
        '''Tell the space that you moved shapes that never move by themselves.
        Otherwise things bump into the place where they were.'''
        check_unlocked(self._space)
        cpSpaceReindexStatic(self._space)

    def reindex_shape(self, Shape shape):
        '''Tell the space that you moved or changed one shape. This is faster
        than `reindex_static` if there are many.

        Args:
            shape (Shape): the shape that is different now.
        '''
        check_unlocked(self._space)
        cpSpaceReindexShape(self._space, shape._shape)

    def step(self, dt):
        '''Move everything forward in time. Always use the same small number,
        such as `1 / 60`. With big or uneven steps, fast things go through
        walls, and piles fall over.

        Args:
            dt (number): how many seconds.
        '''
        cpSpaceStep(self._space, dt)
        # A callback can add new ones, which run after the next step
        callbacks, self._post_step_callbacks = self._post_step_callbacks, {}
        for callback in callbacks.values():
            callback(self)

    def register_bb_query_func(self, func):
        '''Choose the function for `space_bb_query`. There is only one for all
        spaces.

        Args:
            func (function): is called as `func(shape)`, for every shape
                that is found.
        '''
        self._set_py_bb_query_func(func)

    def register_segment_query_func(self, func):
        '''Choose the function for `space_segment_query`. There is only one
        for all spaces.

        Args:
            func (function): is called as `func(shape, t, n)`, for every
                shape that is hit. `t` is how far along the line it is,
                from 0 to 1. `n` is the direction in which the surface
                points, as `{'x': 0.0, 'y': 1.0}`.
        '''
        self._set_py_segment_query_func(func)

    def _set_py_bb_query_func(self, func):
        global handlers
        handlers['bb_query_func'] = func

    def _set_py_segment_query_func(self, func):
        global handlers
        handlers['segment_query_func'] = func

    def space_segment_query(self, start_vect, end_vect, layers=1, group=0):
        '''Find all shapes that a line hits, like a laser. First choose a
        function with `register_segment_query_func`. The shapes don't come
        in the order of the line.

        Args:
            start_vect (tuple): where the line starts.
            end_vect (tuple): where the line ends.
            layers (int): only find shapes on these layers. It is 1 if you
                don't say anything. `0xffffffff` means all of them.
            group (int): skip the shapes of this group.
        '''
        cpSpaceSegmentQuery(self._space, cpv(start_vect[0], start_vect[1]), cpv(end_vect[0], end_vect[1]), layers, group,
            _call_space_segment_query_func, <void *>self)

    def space_bb_query(self, bb, layers=1, group=0):
        '''Find all shapes whose box touches this box, and call a function for
        each. First choose it with `register_bb_query_func`. `bb_query` is
        easier.

        Args:
            bb (BB): where to look.
            layers (int): only find shapes on these layers. It is 1 if you
                don't say anything. `0xffffffff` means all of them.
            group (int): skip the shapes of this group.
        '''
        cpSpaceBBQuery(self._space, bb._bb, layers, group, 
            _call_space_bb_query_func, <void *>self)
    
    def bb_query(self, bb, layers=1, group=0):
        '''Find all shapes whose box touches this box.

        Args:
            bb (BB): where to look.
            layers (int): only find shapes on these layers. It is 1 if you
                don't say anything. `0xffffffff` means all of them.
            group (int): skip the shapes of this group.

        Returns:
            list: the shapes. It also finds sensors.
        '''
        self._query_hits = []
        cpSpaceBBQuery(self._space, bb._bb, layers, group, 
            _call_bb_query_func, <void *>self)
        return self._query_hits
    
    def shape_query(self, Shape shape):
        '''Find all shapes that touch this one. It doesn't have to be in the
        space, so you can check if there is room before you add something.

        Args:
            shape (Shape): the shape to try.

        Returns:
            list: the shapes that it touches. It also finds sensors.
        '''
        self._query_hits = []
        cpSpaceShapeQuery(self._space, shape._shape, _call_shape_query_func, <void *>self)
        return self._query_hits
    
    def _add_query_hits(self, value):
        self._query_hits.append(value)
        
    def point_query_first(self, Vec2d point, layers=1, group=0):
        '''Find a shape at a point, such as under a finger. If there are
        several, you get one of them.

        Args:
            point (Vec2d): where to look. A tuple doesn't work here.
            layers (int): only find shapes on these layers. It is 1 if you
                don't say anything. `0xffffffff` means all of them.
            group (int): skip the shapes of this group.

        Returns:
            Shape: the shape, or None. It doesn't find sensors.
        '''
        cdef cpShape* _shape
        _shape = cpSpacePointQueryFirst(self._space, point.v, layers, group)
        if not _shape:
            return None
        else:
            return self._shapes.get(_shape.hashid_private, None) \
                    or self._static_shapes.get(_shape.hashid_private, None)
    def nearest_point_query_nearest(self, Vec2d point, maxdist=100, layers=1, group=0):
        '''Find the shape that is closest to a point.

        Args:
            point (Vec2d): where to look. A tuple doesn't work here.
            maxdist (number): how far away it can be.
            layers (int): only find shapes on these layers. It is 1 if you
                don't say anything. `0xffffffff` means all of them.
            group (int): skip the shapes of this group.

        Returns:
            Shape: the shape, or None. It doesn't find sensors.
        '''
        cdef cpShape* _shape
        #cdef cpNearestPointQueryInfo* info
        _shape = cpSpaceNearestPointQueryNearest(self._space, point.v, maxdist, layers, group, NULL)
        if not _shape:
            return None
        else:
            return self._shapes.get(_shape.hashid_private, None) \
                    or self._static_shapes.get(_shape.hashid_private, None)

    cdef void _add_c_collision_handler(self, a, b):
        cpSpaceAddCollisionHandler(self._space, a, b, _call_collision_begin_func, _call_collision_pre_solve_func, _call_collision_post_solve_func, _call_collision_separate_func, <void *>self._handlers[(a, b)])

    def add_collision_handler(self, a, b, begin=None, pre_solve=None, post_solve=None, separate=None, *args, **kwargs):
        '''Choose what happens when two kinds of shapes touch. Give the shapes
        a `Shape.collision_type` first.

        .. code-block:: python

            def collect(space, arbiter):
                ball, coin = arbiter.shapes
                return False    # go through it

            space.add_collision_handler(BALL, COIN, begin=collect)

        Every function is called as `function(space, arbiter)`. You can't
        add or remove things in it: use `add_post_step_callback`.

        Args:
            a (int): the first collision type.
            b (int): the second collision type.
            begin (function): runs when they start to touch. Return True if
                they should bump, or False to let them go through each
                other.
            pre_solve (function): runs in every step while they touch.
                Return True if they should bump in this step.
            post_solve (function): runs in every step after they bumped.
                Here you can find out how hard: see
                `Arbiter.total_impulse`.
            separate (function): runs when they let go.
            args (object): not used.
            kwargs (object): not used.
        '''
        # Chipmunk only borrows the callbacks, so keep them here
        self._handlers[(a, b)] = (begin, pre_solve, post_solve, separate)
        self._add_c_collision_handler(a, b)
        

    def set_default_collision_handler(self, begin=None, pre_solve=None, post_solve=None, separate=None, *args, **kwargs):
        '''Choose what happens when two shapes touch and there is no other
        function for their types. The functions do the same as in
        `add_collision_handler`, but are called as
        `function(arbiter, *args, **kwargs)`, without the space.

        Args:
            begin (function): runs when they start to touch. Return True if
                they should bump.
            pre_solve (function): runs in every step while they touch.
                Return True if they should bump in this step.
            post_solve (function): runs in every step after they bumped.
            separate (function): runs when they let go.
            args (object): is given to every function.
            kwargs (object): is given to every function.
        '''
        self._default_handlers = (begin, pre_solve, post_solve, separate, args, kwargs)
        cpSpaceSetDefaultCollisionHandler(self._space,
            _collision_begin_func,
            _collision_pre_solve_func,
            _collision_post_solve_func,
            _collision_seperate_func,
            <PyObject *>self)

    def UseSpatialHash(self, cpFloat dim, int count):
        '''Change how the space looks for collisions. This can be faster if
        there are very many things of about the same size. Measure it,
        because it can also be slower.

        Args:
            dim (number): about as big as most of your shapes.
            count (int): about ten times as many as there are shapes.
        '''
        cpSpaceUseSpatialHash(self._space, dim, count)

    def add_post_step_callback(self, callback_function, key, *args, **kwargs):
        '''Call a function when the step is done. Use it in a collision
        function to add or remove things, because that isn't possible
        there:

        .. code-block:: python

            def collect(space, arbiter):
                ball, coin = arbiter.shapes
                space.add_post_step_callback(remove_coin, coin)
                return False

            def remove_coin(space, coin):
                space.remove(coin, coin.body)

        Outside of a step, it runs after the next one.

        Args:
            callback_function (function): is called as
                `callback_function(space, key, *args, **kwargs)`.
            key (object): what this is about. There is only one call for
                each key, so a coin isn't removed twice if two balls touch
                it.
            args (object): is given to the function.
            kwargs (object): is given to the function.

        Returns:
            bool: False if there is already a call for this key.
        '''
        if key in self._post_step_callbacks:
            return False

        def f(x):
            callback_function(self, key, *args, **kwargs)

        self._post_step_callbacks[key] = f
        return True
