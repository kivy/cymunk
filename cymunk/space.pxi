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
    '''
    Spaces are the basic unit of simulation. You add rigid bodies, shapes and
    joints to it and then step them all forward together through time.
    '''

    def __init__(self, int iterations=10):
        '''
        Create a new instace of the Space

        Its usually best to keep the elastic_iterations setting to 0. Only
        change if you have problem with stacking elastic objects on each other.
        If that is the case, try to raise it. However, a value other than 0 will
        affect other parts, most importantly you wont get reliable total_impulse
        readings from the Arbiter object in collsion callbacks!
        '''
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
        '''
        A list of the shapes added to this space
        '''
        return dict(self._shapes)

    @property
    def static_shapes(self):
        '''
        A list of the static shapes added to this space
        '''
        return list(self._static_shapes.values())

    @property
    def bodies(self):
        '''
        A list of the bodies added to this space
        '''
        return list(self._bodies)

    @property
    def constraints(self):
        '''
        A list of the constraints added to this space
        '''
        return self._constraints

    @property
    def static_body(self):
        '''
        A convenience static body already added to the space
        '''
        return self._static_body

    @property
    def iterations(self):
        '''
        Number of iterations to use in the impulse solver to solve contacts.
        '''
        return self._space.iterations

    @iterations.setter
    def iterations(self, int iterations):
        self._space.iterations = iterations

    @property
    def gravity(self):
        '''
        Default gravity to supply when integrating rigid body motions.
        '''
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
        '''
        Damping rate expressed as the fraction of velocity bodies retain each second.
        '''
        return self._space.damping

    @damping.setter
    def damping(self, damping):
        self._space.damping = damping

    @property
    def idle_speed_threshold(self):
        '''
        Speed threshold for a body to be considered idle. The default value of 0
        means to let the space guess a good threshold based on gravity.
        '''
        return self._space.idleSpeedThreshold

    @idle_speed_threshold.setter
    def idle_speed_threshold(self, idle_speed_threshold):
        self._space.idleSpeedThreshold = idle_speed_threshold

    @property
    def sleep_time_threshold(self):
        '''
        Time a group of bodies must remain idle in order to fall asleep.
        '''
        return self._space.sleepTimeThreshold

    @sleep_time_threshold.setter
    def sleep_time_threshold(self, sleep_time_threshold):
        self._space.sleepTimeThreshold = sleep_time_threshold

    @property
    def collision_slop(self):
        '''
        Amount of allowed penetration.
        '''
        return self._space.collisionSlop

    @collision_slop.setter
    def collision_slop(self, collision_slop):
        self._space.collisionSlop = collision_slop

    @property
    def collision_bias(self):
        '''
        Determines how fast overlapping shapes are pushed apart.
        '''
        return self._space.collisionBias

    @collision_bias.setter
    def collision_bias(self, collision_bias):
        self._space.collisionBias = collision_bias

    @property
    def collision_persistence(self):
        '''
        Number of frames that contact information should persist.
        '''
        return self._space.collisionPersistence

    @collision_persistence.setter
    def collision_persistence(self, collision_persistence):
        self._space.collisionPersistence = collision_persistence

    @property
    def enable_contact_graph(self):
        '''
        Rebuild the contact graph during each step.
        '''
        return self._space.enableContactGraph

    @enable_contact_graph.setter
    def enable_contact_graph(self, enable_contact_graph):
        self._space.enableContactGraph = enable_contact_graph
            
    @property
    def contacts(self):
        '''
        All contacts of the currently active arbiters.
        Mainly useful to draw the contacts.
        '''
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
        '''
        Add one or many shapes, bodies or joints to the space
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
        '''
        Add one or many static shapes to the space
        '''
        for o in objs:
            if isinstance(o, Shape):
                self.add_static_shape(o)
            else:
                for oo in o:
                    self.add_static(oo)

    def add_shape(self, Shape shape):
        assert shape._hashid_private not in self._shapes, "shape already added to space"
        if cpShapeGetSpace(shape._shape) != NULL:
            raise ValueError('The shape is already in a space')
        check_unlocked(self._space)
        self._shapes[shape._hashid_private] = shape
        cpSpaceAddShape(self._space, shape._shape)
        return shape

    def add_static_shape(self, Shape static_shape):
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
        assert constraint not in self._constraints, "constraint allready added to space"
        if constraint._constraint.space_private != NULL:
            raise ValueError('The constraint is already in a space')
        check_unlocked(self._space)
        self._constraints.append(constraint)
        cpSpaceAddConstraint(self._space, constraint._constraint)
        return constraint

    def add_body(self, Body body):
        assert body not in self._bodies, "body already added to space"
        if cpBodyGetSpace(body._body) != NULL:
            raise ValueError('The body is already in a space')
        check_unlocked(self._space)
        self._bodies.append(body)
        cpSpaceAddBody(self._space, body._body)
        return body

    def remove(self, *objs):
        '''
        Remove one or many shapes, bodies or constraints from the space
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
        '''
        Remove one or many static shapes from the space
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
        '''
        Update the collision detection info for the static shapes in the space.
        You only need to call this if you move one of the static shapes.
        '''
        check_unlocked(self._space)
        cpSpaceReindexStatic(self._space)

    def reindex_shape(self, Shape shape):
        '''
        Update the collision detection data for a specific shape in the space.
        '''
        check_unlocked(self._space)
        cpSpaceReindexShape(self._space, shape._shape)

    def step(self, dt):
        '''
        Update the space for the given time step. Using a fixed time step is
        highly recommended. Doing so will increase the efficiency of the contact
        persistence, requiring an order of magnitude fewer iterations to resolve
        the collisions in the usual case.
        '''
        cpSpaceStep(self._space, dt)
        # A callback can add new ones, which run after the next step
        callbacks, self._post_step_callbacks = self._post_step_callbacks, {}
        for callback in callbacks.values():
            callback(self)

    def register_bb_query_func(self, func):
        self._set_py_bb_query_func(func)

    def register_segment_query_func(self, func):
        self._set_py_segment_query_func(func)

    def _set_py_bb_query_func(self, func):
        global handlers
        handlers['bb_query_func'] = func

    def _set_py_segment_query_func(self, func):
        global handlers
        handlers['segment_query_func'] = func

    def space_segment_query(self, start_vect, end_vect, layers=1, group=0):
        cpSpaceSegmentQuery(self._space, cpv(start_vect[0], start_vect[1]), cpv(end_vect[0], end_vect[1]), layers, group,
            _call_space_segment_query_func, <void *>self)

    def space_bb_query(self, bb, layers=1, group=0):
        cpSpaceBBQuery(self._space, bb._bb, layers, group, 
            _call_space_bb_query_func, <void *>self)
    
    def bb_query(self, bb, layers=1, group=0):
        self._query_hits = []
        cpSpaceBBQuery(self._space, bb._bb, layers, group, 
            _call_bb_query_func, <void *>self)
        return self._query_hits
    
    def shape_query(self, Shape shape):
        self._query_hits = []
        cpSpaceShapeQuery(self._space, shape._shape, _call_shape_query_func, <void *>self)
        return self._query_hits
    
    def _add_query_hits(self, value):
        self._query_hits.append(value)
        
    def point_query_first(self, Vec2d point, layers=1, group=0):
        cdef cpShape* _shape
        _shape = cpSpacePointQueryFirst(self._space, point.v, layers, group)
        if not _shape:
            return None
        else:
            return self._shapes.get(_shape.hashid_private, None) \
                    or self._static_shapes.get(_shape.hashid_private, None)
    def nearest_point_query_nearest(self, Vec2d point, maxdist=100, layers=1, group=0):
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
        # Chipmunk only borrows the callbacks, so keep them here
        self._handlers[(a, b)] = (begin, pre_solve, post_solve, separate)
        self._add_c_collision_handler(a, b)
        

    def set_default_collision_handler(self, begin=None, pre_solve=None, post_solve=None, separate=None, *args, **kwargs):
        '''
        Register a default collision handler to be used when no specific
        collision handler is found. If you do nothing, the space will be given a
        default handler that accepts all collisions in begin() and pre_solve()
        and does nothing for the post_solve() and separate() callbacks.

        All the callback have the signature: callback(arbiter, *args, **kwargs), and must return True or False.
        None is assumed to be False.
        '''
        self._default_handlers = (begin, pre_solve, post_solve, separate, args, kwargs)
        cpSpaceSetDefaultCollisionHandler(self._space,
            _collision_begin_func,
            _collision_pre_solve_func,
            _collision_post_solve_func,
            _collision_seperate_func,
            <PyObject *>self)

    def UseSpatialHash(self, cpFloat dim, int count):
        cpSpaceUseSpatialHash(self._space, dim, count)

    def add_post_step_callback(self, callback_function, key, *args, **kwargs):
        '''
        Call callback_function(space, key, *args, **kwargs) after this step, or
        after the next one if none is running. Use it to add or remove things in
        a collision callback, where that isn't possible right away.

        Return False if there is already a callback with this key.
        '''
        if key in self._post_step_callbacks:
            return False

        def f(x):
            callback_function(self, key, *args, **kwargs)

        self._post_step_callbacks[key] = f
        return True
