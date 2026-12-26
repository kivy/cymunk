cdef class BB:
    #: The box in Chipmunk
    cdef cpBB _bb
    cdef float l
    cdef float b
    cdef float r
    cdef float t

cdef class Vec2d:
    #: The vector in Chipmunk
    cdef cpVect v