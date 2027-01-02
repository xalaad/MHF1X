package app.mhf1x.mhx;

import android.content.ContentResolver;
import android.database.Cursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.DocumentsContract;
import android.provider.DocumentsContract.Document;
import java.io.ByteArrayOutputStream;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** What is in the folders the hunter opened for this app: PPSSPP's settings, and the games. */
final class Files {
    static final class Entry { Uri uri, folder; String name; long time; boolean isFolder; }
    static final class Copy { String uri, name, id, mod; Uri folder; Game game; long time; boolean original, made, again; int[] settings; } // original: untouched. made: it is the game with the mod, by what is in it. again: that one can be patched again. settings: chosen for it, or null

    private static final int DEEPEST = 4, MOST = 4000;
    private static final String NOT_IN = "SAVEDATA|PPSSPP_STATE|TEXTURES|SCREENSHOT|CHEATS|PLUGINS|FLASH0|DCIM|ANDROID";
    private final ContentResolver from;
    private final Map<String, Copy> known = new HashMap<>();

    List<Entry> settings = Collections.emptyList();   // ppsspp.ini first, then those of single games
    List<Copy> copies = Collections.emptyList();      // newest mod first, the original last

    Files(ContentResolver from) { this.from = from; }

    synchronized void look(List<Uri> trees) {
        List<Entry> inis = new ArrayList<>();
        Map<String, Copy> games = new HashMap<>();
        for (Uri tree : trees) {
            List<Entry> folders = new ArrayList<>(), next;
            Entry top = new Entry();
            try { top.uri = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree)); } catch (RuntimeException e) { continue; }
            folders.add(top);
            int seen = 0;
            for (int deep = 0; deep <= DEEPEST && !folders.isEmpty(); deep++, folders = next) {
                next = new ArrayList<>();
                for (Entry folder : folders) {
                    if (seen > MOST) break;
                    for (Entry e : inside(folder.uri)) {
                        seen++;
                        String name = e.name.toLowerCase(java.util.Locale.ROOT);
                        if (e.isFolder) { if (!e.name.startsWith(".") && !e.name.toUpperCase(java.util.Locale.ROOT).matches(NOT_IN)) next.add(e); }
                        else if (name.equals("ppsspp.ini") || name.matches("[a-z]{4}[0-9]{5}_ppsspp\\.ini")) inis.add(e);
                        else if (name.matches(".*\\.(iso|cso|chd)")) { Copy c = copy(e); if (c != null) games.put(c.uri, c); }
                    }
                }
            }
        }
        // Several memory sticks: the one that was used last, with the games' own settings beside it
        Entry main = null;
        for (Entry e : inis) if (e.name.equalsIgnoreCase("ppsspp.ini") && (main == null || e.time > main.time)) main = e;
        List<Entry> now = new ArrayList<>();
        if (main != null) { now.add(main); for (Entry e : inis) if (e != main && e.folder.equals(main.folder) && !e.name.equalsIgnoreCase("ppsspp.ini")) now.add(e); }
        settings = now;
        List<Copy> all = new ArrayList<>(games.values());
        Collections.sort(all, (a, b) -> { int m = number(b.mod) - number(a.mod); return m != 0 ? m : a.name.compareToIgnoreCase(b.name); });
        copies = all;
    }

    private static int number(String mod) {
        int n = 0;
        if (mod.isEmpty()) return 0;
        String[] p = mod.replace("MHF1X", "").trim().split("\\.");
        for (int i = 0; i < 3; i++) n = n * 1000 + (i < p.length && p[i].matches("[0-9]{1,3}") ? Integer.parseInt(p[i]) : 0);
        return Math.max(n, 1);
    }

    private List<Entry> inside(Uri folder) {
        List<Entry> all = new ArrayList<>();
        Uri ask = DocumentsContract.buildChildDocumentsUriUsingTree(folder, DocumentsContract.getDocumentId(folder));
        try (Cursor c = from.query(ask, new String[] { Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE, Document.COLUMN_LAST_MODIFIED }, null, null, null)) {
            while (c != null && c.moveToNext() && all.size() < MOST) {
                Entry e = new Entry();
                e.uri = DocumentsContract.buildDocumentUriUsingTree(folder, c.getString(0));
                e.folder = folder;
                e.name = c.getString(1) == null ? "" : c.getString(1);
                e.isFolder = Document.MIME_TYPE_DIR.equals(c.getString(2));
                e.time = c.getLong(3);
                all.add(e);
            }
        } catch (RuntimeException e) { /* a folder that is gone */ }
        return all;
    }

    private Copy copy(Entry e) {
        String key = e.uri + "|" + e.time;
        if (known.containsKey(key)) return known.get(key);
        Copy c = new Copy();
        c.uri = e.uri.toString();
        c.name = e.name;
        c.time = e.time;
        c.id = "";
        c.folder = e.folder;
        try (ParcelFileDescriptor f = from.openFileDescriptor(e.uri, "r"); FileInputStream in = new FileInputStream(f.getFileDescriptor())) {
            if (!e.name.toLowerCase(java.util.Locale.ROOT).endsWith(".chd")) {
                c.id = new Disc(in.getChannel()).id();
                if (c.id.equals("ULUS10084")) {
                    Disc d = new Disc(in.getChannel());
                    String mod = d.patched();
                    if (mod != null && !mod.isEmpty()) { c.made = true; c.mod = mod; c.settings = d.chosen(); }
                    try { c.original = Patch.check(in.getChannel()); c.again = !c.original; } catch (Patch.Refused x) { /* to play only */ }
                }
            }
        } catch (IOException | RuntimeException x) { /* not a disc, or one that is being written */ }
        c.game = Disc.game(c.id, e.name);
        if (!c.made) c.mod = c.game != null && c.game.key.equals("F1") && !c.original ? Disc.mod(e.name) : "";
        if (c.game == null) c = null;
        known.put(key, c);
        return c;
    }

    private static final long ROOM = Patch.SIZE + (16 << 20);

    /** Where a file is, to read: "PSP/GAME". */
    static String place(Uri folder) {
        String id = DocumentsContract.getDocumentId(folder);
        int at = id.indexOf(':');
        if (!"com.android.externalstorage.documents".equals(folder.getAuthority()) || at < 0) return "An open folder";
        return at == id.length() - 1 ? "The whole storage" : id.substring(at + 1);
    }

    /**
     * Makes the game with the mod in a folder. It gets its name when every part of it is checked, and only then the old ones go.
     * Only if there is no room for both, they go before. The source can be one of them if it is a game with the mod, but it always goes last.
     * settings: every one by its number, or null.
     */
    void make(Copy source, Uri into, Patch patch, byte[] what, List<?> settings, List<Copy> old, Patch.Progress progress) throws IOException {
        String name = patch.file(), part = name + ".part";
        Map<String, Uri> away = new java.util.LinkedHashMap<>();
        for (Copy c : old) if (c.made && !c.original) away.put(DocumentsContract.getDocumentId(Uri.parse(c.uri)), Uri.parse(c.uri));
        for (Entry e : inside(into)) {
            if (e.uri.toString().equals(source.uri) && !source.made) { if (e.name.equals(name)) throw new Patch.Refused("Your original has the name of the new game. Give it another one first."); continue; }
            if (e.name.equals(name)) away.put(DocumentsContract.getDocumentId(e.uri), e.uri);
            if (e.name.equals(part)) DocumentsContract.deleteDocument(from, e.uri); // left behind when the app was closed
        }
        String own = DocumentsContract.getDocumentId(Uri.parse(source.uri));
        Map<String, Uri> early = new java.util.LinkedHashMap<>(away);
        if (early.remove(own) != null) away.put(own, away.remove(own)); // the last one
        Uri made;
        try (ParcelFileDescriptor iso = from.openFileDescriptor(Uri.parse(source.uri), "r"); FileInputStream in = new FileInputStream(iso.getFileDescriptor())) {
            Patch.check(in.getChannel());
            made = DocumentsContract.createDocument(from, into, "application/octet-stream", part);
            if (made == null) throw new IOException("Android made no file");
            try {
                try (ParcelFileDescriptor f = from.openFileDescriptor(made, "w"); OutputStream out = new java.io.FileOutputStream(f.getFileDescriptor())) {
                    long free = free(f);
                    if (free < ROOM && free + early.size() * Patch.SIZE >= ROOM) { remove(early); away.keySet().retainAll(java.util.Collections.singleton(own)); free = free(f); }
                    if (free < ROOM) throw new Patch.Refused("There is not enough free space. The new game needs 750 MB.");
                    Patch.apply(in.getChannel(), what, out, patch.options == null || settings == null ? null : patch.options.block(settings), patch.options == null ? 0 : patch.options.at, progress);
                }
            } catch (IOException | RuntimeException e) { drop(made); throw e; }
        }
        try { remove(away); } catch (IOException | RuntimeException e) { drop(made); throw e; }
        if (DocumentsContract.renameDocument(from, made, name) == null) throw new Patch.Refused("The game is ready, but Android did not give it its name. Rename " + part + " to " + name + ".");
    }

    private void drop(Uri made) { try { DocumentsContract.deleteDocument(from, made); } catch (IOException | RuntimeException x) { /* the next time */ } }

    private static long free(ParcelFileDescriptor f) throws IOException {
        try { android.system.StructStatVfs s = android.system.Os.fstatvfs(f.getFileDescriptor()); return s.f_bavail * s.f_frsize; } catch (android.system.ErrnoException e) { return Long.MAX_VALUE; } // it shows while writing
    }

    private void remove(Map<String, Uri> away) throws IOException {
        for (Uri u : away.values()) if (!DocumentsContract.deleteDocument(from, u)) throw new Patch.Refused("The old game could not be deleted. Close PPSSPP and try again.");
        away.clear();
    }

    /** Deletes a game with the mod. Never an original, and nothing that is not certain to be the mod. */
    void delete(Copy c) throws IOException {
        if (!c.made || c.original) throw new Patch.Refused("MHX deletes only games with MHF1X.");
        if (!DocumentsContract.deleteDocument(from, Uri.parse(c.uri))) throw new Patch.Refused("Android did not delete it. Close PPSSPP and try again.");
    }

    byte[] read(Uri file) throws IOException {
        try (InputStream in = from.openInputStream(file)) {
            if (in == null) throw new IOException("Not there");
            ByteArrayOutputStream all = new ByteArrayOutputStream();
            byte[] b = new byte[16384];
            for (int n; (n = in.read(b)) > 0;) { all.write(b, 0, n); if (all.size() > 4 << 20) throw new IOException("Too big"); }
            return all.toByteArray();
        }
    }

    void write(Uri file, byte[] what) throws IOException {
        try (OutputStream out = from.openOutputStream(file, "wt")) { if (out == null) throw new IOException("Not there"); out.write(what); }
        if (!java.util.Arrays.equals(read(file), what)) throw new IOException("Not all was written");
    }

    /** A copy beside the file from before the first change. */
    void keep(Entry e, byte[] was) throws IOException {
        String name = e.name + ".before-mhx";
        for (Entry o : inside(e.folder)) if (o.name.startsWith(name)) return;
        Uri copy = DocumentsContract.createDocument(from, e.folder, "application/octet-stream", name);
        if (copy == null) throw new IOException("No copy");
        write(copy, was);
    }
}
