package android.system;

public final class Os {
    /** What is free, and what deleting a file would give back: set by the test. */
    public static long free = Long.MAX_VALUE / 2;
    public static StructStatVfs fstatvfs(java.io.FileDescriptor f) throws ErrnoException { StructStatVfs s = new StructStatVfs(); s.f_frsize = 1; s.f_bavail = free + android.content.ContentResolver.log.size() * 741277696L; return s; }
}
