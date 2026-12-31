package android.net;

/** For mhx/android/test.py: a document of an open folder, as "tree|file". */
public final class Uri {
    public final String tree, doc;
    public Uri(String tree, String doc) { this.tree = tree; this.doc = doc; }
    public static Uri parse(String s) { String[] p = s.split("\\|", 2); return new Uri(p[0], p.length > 1 ? p[1] : null); }
    public String getAuthority() { return "com.android.externalstorage.documents"; }
    @Override public String toString() { return doc == null ? tree : tree + "|" + doc; }
    @Override public boolean equals(Object o) { return o instanceof Uri && o.toString().equals(toString()); }
    @Override public int hashCode() { return toString().hashCode(); }
}
