"""Measure and evict a file's pages from the macOS/Linux page cache (no sudo): mincore + msync(MS_INVALIDATE).

    python streaming/evict.py <file> [--evict]
Used to benchmark true SSD streaming: otherwise reads of a recently used model are served from RAM.
"""
import ctypes, ctypes.util, mmap, os, sys

libc = ctypes.CDLL(ctypes.util.find_library("c"), use_errno=True)
libc.mmap.restype = ctypes.c_void_p
libc.mmap.argtypes = [ctypes.c_void_p, ctypes.c_size_t, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_long]
libc.munmap.argtypes = [ctypes.c_void_p, ctypes.c_size_t]
libc.mincore.argtypes = [ctypes.c_void_p, ctypes.c_size_t, ctypes.c_char_p]
libc.msync.argtypes = [ctypes.c_void_p, ctypes.c_size_t, ctypes.c_int]
MS_INVALIDATE = 0x0002 if sys.platform == "darwin" else 2


def resident_fraction(path: str, evict: bool = False) -> float:
    fd = os.open(path, os.O_RDONLY)
    size = os.fstat(fd).st_size
    addr = libc.mmap(None, size, mmap.PROT_READ, mmap.MAP_SHARED, fd, 0)
    if evict:
        libc.msync(ctypes.c_void_p(addr), size, MS_INVALIDATE)
    pages = (size + mmap.PAGESIZE - 1) // mmap.PAGESIZE
    vec = ctypes.create_string_buffer(pages)
    libc.mincore(ctypes.c_void_p(addr), size, vec)
    frac = sum(b & 1 for b in vec.raw) / pages
    libc.munmap(ctypes.c_void_p(addr), size)
    os.close(fd)
    return frac


if __name__ == "__main__":
    f = sys.argv[1]
    print(f"resident before: {resident_fraction(f):.1%}")
    if "--evict" in sys.argv:
        print(f"resident after evict: {resident_fraction(f, evict=True):.1%}")
