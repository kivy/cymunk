# Chipmunk ends the whole program when it gets something wrong. These functions
# find it first, and raise an error instead.
cdef double check_positive(str name, value) except? -1:
    cdef double number = float(value)
    if not number > 0:
        raise ValueError(f'{name} must be more than 0, not {value}')
    return number


cdef int check_unlocked(cpSpace *space) except -1:
    if cpSpaceIsLocked(space):
        raise RuntimeError(
            'This is not possible in a callback of a collision or a query. '
            'Do it after space.step(), for example with '
            'space.add_post_step_callback()')
    return 0


cdef class Body:
    '''
    A rigid body

    Use forces to modify the rigid bodies if possible. This is likely to be the most stable.
    Modifying a body's velocity shouldn't necessarily be avoided, but applying large changes can cause strange results in the simulation. Experiment freely, but be warned.
    Don't modify a body's position every step unless you really know what you are doing. Otherwise you're likely to get the position/velocity badly out of sync.
    '''

    def __cinit__(self, mass=None, moment=None):
        self._data = None
        self._constraints = []
        if mass is None and moment is None:
            self._body = cpBodyNewStatic()
        elif mass == 'INF' and moment == 'INF':
            self._body = cpBodyNew(INFINITY, INFINITY)
        else:
            self._body = cpBodyNew(check_positive('mass', mass),
                                   check_positive('moment', moment))
        self.automanaged = 1
        #self._position_callback = None
        #self._velocity_callback = None

    def __dealloc__(self):
        if self.automanaged:
            cpBodyFree(self._body)

    @property
    def mass(self):
        '''
        Mass of the body
        '''
        return self._body.m

    @mass.setter
    def mass(self, mass):
        cpBodySetMass(self._body, check_positive('mass', mass))

    @property
    def moment(self):
        '''
        Moment of the body
        '''
        return self._body.i

    @moment.setter
    def moment(self, moment):
        cpBodySetMoment(self._body, check_positive('moment', moment))

    @property
    def speed(self):
        return cpvlength(self._body.v)

    @property
    def angle(self):
        '''
        The rotation of the body
        '''
        return self._body.a

    @angle.setter
    def angle(self, angle):
        cpBodySetAngle(self._body, angle)

    @property
    def rotation_vector(self):
        '''
        The rotation vector of the body as a unit vector
        '''
        rot = self._body.rot
        return Vec2d(rot.x, rot.y)

    @property
    def torque(self):
        return self._body.t

    @torque.setter
    def torque(self, t):
        self._body.t = t

    @property
    def position(self):
        p = self._body.p
        return Vec2d(p.x, p.y)

    @position.setter
    def position(self, pos):
        self._body.p = cpv(pos[0], pos[1])

    @property
    def velocity(self):
        v = self._body.v
        return Vec2d(v.x, v.y)

    @velocity.setter
    def velocity(self, vel):
        self._body.v = cpv(vel[0], vel[1])

    @property
    def velocity_limit(self):
        return self._body.v_limit

    @velocity_limit.setter
    def velocity_limit(self, vel):
        self._body.v_limit = vel

    @property
    def angular_velocity(self):
        return self._body.w

    @angular_velocity.setter
    def angular_velocity(self, w):
        self._body.w = w

    @property
    def angular_velocity_limit(self):
        return self._body.w_limit

    @angular_velocity_limit.setter
    def angular_velocity_limit(self, w):
        self._body.w_limit = w

    @property
    def force(self):
        return self._body.f

    @force.setter
    def force(self, f):
        self._body.f = cpv(f.x, f.y)

    @property
    def data(self):
        return self._data

    @data.setter
    def data(self, data):
        self._data = data

    @property
    def is_sleeping(self):
        '''
        Returns true if the body is sleeping.
        '''
        return cpBodyIsSleeping(self._body)

    @property
    def is_rogue(self):
        '''
        Returns true if the body has not been added to a space.
        '''
        return cpBodyIsRogue(self._body)

    @property
    def is_static(self):
        '''
        Returns true if the body is a static body
        '''
        return cpBodyIsStatic(self._body)

    def apply_impulse(self, j, r=(0, 0)):
        '''
        Apply the impulse j to body at a relative offset (important!) r from
        the center of gravity. Both r and j are in world coordinates.
        '''
        cpBodyApplyImpulse(self._body, cpv(j[0], j[1]), cpv(r[0], r[1]))

    def reset_forces(self):
        '''
        Zero both the forces and torques accumulated on body
        '''
        cpBodyResetForces(self._body)

    def apply_force(self, f, r=(0, 0)):
        '''
        Apply (accumulate) the force f on body at a relative offset
        (important!) r from the center of gravity.
        '''
        cpBodyApplyForce(self._body, cpv(f[0], f[1]), cpv(r[0], r[1]))

    def activate(self):
        '''
        Wake up a sleeping or idle body.
        '''
        cpBodyActivate(self._body)

    def sleep(self):
        '''
        Force a body to fall asleep immediately. It has to be in a space.
        '''
        if cpBodyIsRogue(self._body):
            raise ValueError('Only a body that is in a space can sleep')
        check_unlocked(cpBodyGetSpace(self._body))
        if cpBodyIsSleeping(self._body):
            return
        cpBodySleep(self._body)

    def local_to_world(self, v):
        '''
        Convert body local coordinates to world space coordinates
        '''
        return cpBodyLocal2World(self._body, cpv(v.x, v.y))

    def world_to_local(self, v):
        '''
        Convert world space coordinates to body local coordinates
        '''
        return cpBodyWorld2Local(self._body, cpv(v[0], v[1]))

    #def apply_damped_spring(self, b, anchor1, anchor2, rlen, k, dmp, dt):
    #    cpApplyDampedSpring(self._body, b._body, anchor1, anchor2, rlen, k, dmp, dt)

    #def sleep_with_group(self, body):
    #    cpBodySleepWithGroup(self._body, body._body)

    #def _set_velocity_func(self, func):
    #    def _impl(_, gravity, damping, dt):
    #        return func(self, gravity, damping, dt)

    #    self._velocity_callback = cpBodyVelocityFunc(_impl)
    #    self._bodycontents.velocity_func = self._velocity_callback
    #velocity_func = property(fset=_set_velocity_func)
    #
    # def _set_position_func(self, func):
    #
    # def _set_position_func(self, func):
    #

    #@staticmethod
    #@classmethod
    #def update_velocity(body, gravity, damping, dt):
    #    cpBodyUpdateVelocity(body._body, cpv(gravity.x, gravity.y), damping, dt)

    #@staticmethod
    #@classmethod
    #def update_position(body, dt):
    #    cpBodyUpdatePosition(body._body, dt)

