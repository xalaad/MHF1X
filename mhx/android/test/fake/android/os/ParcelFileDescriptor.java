package android.os;

import java.io.File;
import java.io.FileDescriptor;
import java.io.IOException;
import java.io.RandomAccessFile;

public final class ParcelFileDescriptor implements AutoCloseable {
    private final RandomAccessFile f;
    public ParcelFileDescriptor(File file, String how) throws IOException { f = new RandomAccessFile(file, how.equals("r") ? "r" : "rw"); }
    public FileDescriptor getFileDescriptor() { try { return f.getFD(); } catch (IOException e) { throw new RuntimeException(e); } }
    @Override public void close() throws IOException { f.close(); }
}
