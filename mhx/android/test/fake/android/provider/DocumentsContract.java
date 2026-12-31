package android.provider;

import android.content.ContentResolver;
import android.net.Uri;
import java.io.File;
import java.io.IOException;

/** Ids are "primary:" and the way below ContentResolver.root, as on a phone. A name that is taken gets "(1)", as there. */
public final class DocumentsContract {
    public static final class Document { public static final String COLUMN_DOCUMENT_ID = "i", COLUMN_DISPLAY_NAME = "n", COLUMN_MIME_TYPE = "m", COLUMN_LAST_MODIFIED = "t", MIME_TYPE_DIR = "dir"; }
    public static File file(Uri u) { return new File(ContentResolver.root, u.doc.substring("primary:".length())); }
    public static String getTreeDocumentId(Uri u) { return u.tree; }
    public static String getDocumentId(Uri u) { return u.doc; }
    public static Uri buildDocumentUriUsingTree(Uri tree, String id) { return new Uri(tree.tree, id); }
    public static Uri buildChildDocumentsUriUsingTree(Uri tree, String id) { return new Uri(tree.tree, id); }
    private static File free(File folder, String name) { File f = new File(folder, name); for (int i = 1; f.exists(); i++) f = new File(folder, name.replaceFirst("(\\.[^.]*)?$", " (" + i + ")$1")); return f; }
    private static Uri of(Uri like, File f) { return new Uri(like.tree, "primary:" + ContentResolver.root.toPath().relativize(f.toPath()).toString().replace('\\', '/')); }
    public static Uri createDocument(ContentResolver r, Uri folder, String type, String name) throws IOException { File f = free(file(folder), name); return f.createNewFile() ? of(folder, f) : null; }
    public static boolean deleteDocument(ContentResolver r, Uri u) throws IOException { ContentResolver.log.add("delete " + file(u).getName()); return file(u).delete(); }
    public static Uri renameDocument(ContentResolver r, Uri u, String name) { File to = free(file(u).getParentFile(), name); return file(u).renameTo(to) ? of(u, to) : null; }
}
