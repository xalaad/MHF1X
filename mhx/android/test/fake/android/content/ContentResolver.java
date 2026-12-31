package android.content;

import android.database.Cursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.DocumentsContract;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

public final class ContentResolver {
    public static File root;
    public static final List<String> log = new ArrayList<>();
    public Cursor query(Uri u, String[] what, String a, String[] b, String c) {
        List<Object[]> rows = new ArrayList<>();
        File[] all = DocumentsContract.file(u).listFiles();
        if (all != null) for (File f : all) rows.add(new Object[] { (u.doc.endsWith(":") ? u.doc : u.doc + "/") + f.getName(), f.getName(), f.isDirectory() ? "dir" : "file", f.lastModified() });
        return new Cursor(rows);
    }
    public ParcelFileDescriptor openFileDescriptor(Uri u, String how) throws IOException { return new ParcelFileDescriptor(DocumentsContract.file(u), how); }
    public FileInputStream openInputStream(Uri u) throws IOException { return new FileInputStream(DocumentsContract.file(u)); }
    public FileOutputStream openOutputStream(Uri u, String how) throws IOException { return new FileOutputStream(DocumentsContract.file(u)); }
}
