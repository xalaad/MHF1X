package android.database;

public final class Cursor implements AutoCloseable {
    private final java.util.List<Object[]> rows;
    private int at = -1;
    public Cursor(java.util.List<Object[]> rows) { this.rows = rows; }
    public boolean moveToNext() { return ++at < rows.size(); }
    public String getString(int i) { return (String) rows.get(at)[i]; }
    public long getLong(int i) { return (Long) rows.get(at)[i]; }
    @Override public void close() { }
}
