'''Cymunk is a 2D physics library. It works out how things fall, bounce,
slide, roll and swing. The classes are explained in `cymunk.cymunk`.'''

from .cymunk import *
from os import path

def get_includes():
    '''Get the folder of the C and Cython headers, to build your own Cython
    code with Cymunk.

    Returns:
        list: the folder.
    '''
    return [path.dirname(__file__)]