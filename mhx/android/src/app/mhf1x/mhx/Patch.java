package app.mhf1x.mhx;

import java.io.IOException;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.channels.FileChannel;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.util.List;
import java.util.zip.Adler32;

/** Makes the game with the mod from the hunter's own ISO, the original or one with the mod, and the patch of the website. That ISO is only read. */
final class Patch {
    static final String SITE = "https://mhf1x.vercel.app/patch/", APPS = "https://mhf1x.vercel.app/download/";
    static final long SIZE = 741277696; // of the one ISO it fits
    private static final int MOST = 16 << 20, PIECE = 1 << 20;

    /** Its message tells the hunter what is wrong. */
    static final class Refused extends IOException { Refused(String why) { super(why); } }
    /** May throw, to stop. */
    interface Progress { void at(double share) throws IOException; }

    /** The settings of the mod, which can be chosen before the game is made: scripts/options.py says how they stand on the disc. */
    static final class Options {
        static final String SIGN = "SETSMH1X";
        static final int ROOM = 60, SIZE = 8 + ROOM + 4;
        int at;                 // where they are in the finished game
        int[] values;           // as the mod comes
        private int[] choices;  // how many each one has. 0 = not a setting
        Object shown;           // for the screen

        static Options read(String text, String version) throws IOException {
            Object said = Json.read(text);
            Options o = new Options();
            Object at = Json.get(said, "at");
            o.at = at instanceof Double ? ((Double) at).intValue() : -1;
            List<?> values = Json.list(said, "values"), groups = Json.list(said, "groups");
            if (!Json.text(said, "version").equals(version) || o.at < 0 || o.at > Patch.SIZE - SIZE || values.size() != ROOM || groups.isEmpty()) throw new IOException("Not the settings");
            o.values = new int[ROOM];
            o.choices = new int[ROOM];
            for (int i = 0; i < ROOM; i++) { o.values[i] = Json.number(values.get(i)); if (o.values[i] > 255) throw new IOException("Not a value"); }
            for (Object g : groups) for (Object s : Json.list(g, "settings")) {
                int id = Json.number(Json.get(s, "id"));
                if (id >= ROOM || o.values[id] >= Json.list(s, "options").size()) throw new IOException("Not a setting");
                o.choices[id] = Json.list(s, "options").size();
            }
            o.shown = Json.of("values", values, "groups", groups);
            return o;
        }

        /** What is in a game's program: the settings that somebody has chosen for it, or null. */
        static int[] chosen(byte[] program) {
            int at = new String(program, StandardCharsets.ISO_8859_1).indexOf(SIGN);
            if (at < 0 || at + SIZE > program.length || ByteBuffer.wrap(program).getInt(at + 8 + ROOM) == 0) return null;
            int[] values = new int[ROOM];
            for (int i = 0; i < ROOM; i++) values[i] = program[at + 8 + i] & 255;
            return values;
        }

        /** The block for the disc. Its stamp tells the game that these are newer than what it has kept. 0 = as the mod comes. Values that there are not become the mod's own. */
        byte[] block(List<?> wanted) {
            byte[] b = new byte[SIZE];
            System.arraycopy(SIGN.getBytes(StandardCharsets.US_ASCII), 0, b, 0, 8);
            int stamp = 0x811C9DC5;
            boolean changed = false;
            for (int i = 0; i < ROOM; i++) {
                int v = i < wanted.size() && choices[i] > 0 ? Json.number(wanted.get(i)) : values[i];
                if (choices[i] > 0 && v >= choices[i]) v = values[i];
                changed |= v != values[i];
                b[8 + i] = (byte) v;
                stamp = (stamp ^ v) * 0x01000193;
            }
            if (changed) ByteBuffer.wrap(b).order(ByteOrder.LITTLE_ENDIAN).putInt(8 + ROOM, stamp | 1);
            return b;
        }
    }

    String name; // 1.22.0
    Options options; // null = the website does not have them
    private int size;
    private String sum;

    String file() { return "MHF1X_v" + name + ".iso"; }

    /** The newest patch, as the website says it. */
    static Patch newest(String site) throws IOException {
        Object said = Json.read(new String(Server.load(site + "latest.json", 4096), StandardCharsets.UTF_8));
        Patch p = new Patch();
        p.name = Json.text(said, "version");
        p.sum = Json.text(said, "sha256");
        Object size = Json.get(said, "size");
        p.size = size instanceof Number ? ((Number) size).intValue() : 0;
        if (!p.name.matches("[0-9]{1,3}(\\.[0-9]{1,3}){2}") || p.size < 1 || p.size > MOST) throw new IOException("Not a patch");
        try { p.options = Options.read(new String(Server.load(site + "options.json", 1 << 16), StandardCharsets.UTF_8), p.name); } catch (IOException | RuntimeException e) { /* the game can be made without */ }
        return p;
    }

    /** The newest MHX for Android, as the website says it. */
    static String app(String site) throws IOException {
        String version = Json.text(Json.get(Json.read(new String(Server.load(site + "latest.json", 4096), StandardCharsets.UTF_8)), "android"), "version");
        if (!version.matches("[0-9]{1,3}\\.[0-9]{1,3}")) throw new IOException("Not a version");
        return version;
    }

    /** Is a a later version than b? 1.10 is later than 1.9. */
    static boolean later(String a, String b) {
        String[] x = a.split("\\."), y = b.split("\\.");
        for (int i = 0; i < Math.min(x.length, y.length); i++) if (!x[i].equals(y[i])) return Integer.parseInt(x[i]) > Integer.parseInt(y[i]);
        return x.length > y.length;
    }

    byte[] load(String site) throws IOException {
        byte[] all;
        try { all = Server.load(site + "mhf1x.xdelta", MOST); } catch (IOException e) { throw new Refused("The patch could not be loaded. Is this phone online?"); }
        StringBuilder is = new StringBuilder();
        try { for (byte b : MessageDigest.getInstance("SHA-256").digest(all)) is.append(String.format("%02x", b)); } catch (GeneralSecurityException e) { throw new IOException(e); }
        if (all.length != size || !is.toString().equals(sum)) throw broken();
        return all;
    }

    private static Refused broken() { return new Refused("The patch did not arrive in one piece. Try again."); }

    /** Says what is wrong with an ISO, if anything. true = the original, false = a game with the mod, which can be patched again. */
    static boolean check(FileChannel iso) throws IOException {
        String id;
        Disc d;
        try { d = new Disc(iso); id = d.id(); } catch (IOException | RuntimeException e) { throw new Refused("That is not a PSP game."); }
        if (d.packed()) throw new Refused("That is a packed copy. Turn it into an ISO first.");
        if (id.equals("ULES00318") || id.equals("ULJM05066")) throw new Refused("That is the version of " + (id.startsWith("ULE") ? "Europe" : "Japan") + ". The mod needs the USA version, ULUS-10084.");
        if (!id.equals("ULUS10084")) throw new Refused("That is not Monster Hunter Freedom. The mod needs the USA version, ULUS-10084.");
        String mod = d.patched(); // null = encrypted, as on the original disc
        if (mod != null && mod.isEmpty()) throw new Refused("That ISO has another change in it, not MHF1X. Choose your original, or a game with MHF1X.");
        if (iso.size() != SIZE) throw new Refused("That is the right game, but not a complete copy: its size is different.");
        return mod == null;
    }

    /** xdelta (VCDIFF, RFC 3284), the part of it that scripts/vcdiff.py writes, like web/src/lib/patcher.ts. Every part is checked. block: other bytes for one place of the result, whose first 8 have to be there already, or null. */
    static void apply(FileChannel iso, byte[] patch, OutputStream to, byte[] block, long place, Progress progress) throws IOException {
        try { write(iso, patch, to, block, place, progress); } catch (IndexOutOfBoundsException e) { throw broken(); }
    }

    private static final class Reader {
        final byte[] from;
        int at;
        Reader(byte[] from, long at) { if (at < 0 || at > from.length) throw new IndexOutOfBoundsException(); this.from = from; this.at = (int) at; }
        int next() { return from[at++] & 255; }
        long number() {
            long v = 0;
            for (int i = 0; i < 7; i++) { int b = next(); v = v * 128 + (b & 127); if (b < 128) return v; }
            throw new IndexOutOfBoundsException();
        }
    }

    private static void write(FileChannel iso, byte[] patch, OutputStream to, byte[] block, long place, Progress progress) throws IOException {
        if ((patch[0] & 255) != 0xD6 || (patch[1] & 255) != 0xC3 || (patch[2] & 255) != 0xC4 || patch[3] != 0 || patch[4] != 0) throw broken();
        Reader window = new Reader(patch, 5);
        byte[] piece = new byte[PIECE];
        long done = 0;
        while (window.at < patch.length) {
            int flags = window.next();
            if (flags != 4 && flags != 5) throw broken();
            long segment = flags == 5 ? window.number() : 0, start = flags == 5 ? window.number() : 0;
            window.number(); // the length of the rest
            long total = window.number();
            if (window.next() != 0) throw broken();
            long dataSize = window.number(), codeSize = window.number(), addressSize = window.number(), expected = 0;
            for (int i = 0; i < 4; i++) expected = expected << 8 | window.next();
            Reader data = new Reader(patch, window.at), code = new Reader(patch, data.at + dataSize), address = new Reader(patch, code.at + codeSize);
            int codes = code.at, end = address.at;
            window = new Reader(patch, end + addressSize);
            Adler32 sum = new Adler32();
            long made = 0;
            while (code.at < end) {
                int what = code.next();
                long left = code.number(), from = 0;
                if (what != 0 && what != 1 && what != 19 || made + left > total || done + total > SIZE) throw broken();
                if (what == 19) { long offset = address.number(); if (offset + left > segment) throw broken(); from = start + offset; }
                else if (data.at + (what == 1 ? left : 1) > codes) throw broken();
                if (what == 0) java.util.Arrays.fill(piece, (byte) data.next());
                while (left > 0) {
                    int n = (int) Math.min(left, PIECE);
                    if (what == 19) { n = iso.read(ByteBuffer.wrap(piece, 0, n), from); if (n < 1) throw new Refused("The ISO ends too early. Make a new one from your disc."); from += n; }
                    else if (what == 1) { System.arraycopy(patch, data.at, piece, 0, n); data.at += n; }
                    sum.update(piece, 0, n);
                    long first = place - done - made; // of the block, in this piece
                    if (block != null && first < n && first + block.length > 0)
                        for (int i = (int) Math.max(0, -first); i < block.length && first + i < n; i++) { int p = (int) first + i; if (i < 8 && piece[p] != block[i]) throw broken(); piece[p] = block[i]; }
                    to.write(piece, 0, n);
                    left -= n;
                    made += n;
                    progress.at((done + made) / (double) SIZE);
                }
            }
            if (made != total || sum.getValue() != expected) throw new Refused("That is the right game, but some of its data is different from the original and from MHF1X. Choose another copy, or make a new ISO from your disc.");
            done += total;
        }
        if (done != SIZE) throw broken();
    }
}
