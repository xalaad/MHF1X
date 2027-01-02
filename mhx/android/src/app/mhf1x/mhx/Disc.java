package app.mhf1x.mhx;

import java.io.EOFException;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.channels.FileChannel;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.zip.DataFormatException;
import java.util.zip.Inflater;

/** Looks into an ISO or CSO: which game it is, and the game's own pictures. */
final class Disc {
    private static final Pattern MOD = Pattern.compile("MHF1X(?:[_ ]?v?([0-9]+(?:\\.[0-9]+)+))?", Pattern.CASE_INSENSITIVE);
    private final FileChannel file;
    private final int block, shift; // block 0 = not packed
    private byte[] program;         // once patched() has looked

    Disc(FileChannel file) throws IOException {
        this.file = file;
        ByteBuffer head = read(0, 24);
        boolean packed = head.getInt(0) == 0x4F534943; // CISO
        block = packed ? head.getInt(16) : 0;
        shift = packed ? head.get(21) : 0;
        if (packed && (block < 2048 || block > 1 << 20 || block % 2048 != 0 || shift < 0 || shift > 16)) throw new IOException("Not a CSO");
    }

    /** The game by the code on the disc, or for a CHD, which is not looked into, by its name. null = none of them. */
    static Game game(String id, String name) {
        if (!id.isEmpty() || !name.toLowerCase(java.util.Locale.ROOT).endsWith(".chd")) return Game.byId(id);
        String flat = name.toLowerCase(java.util.Locale.ROOT).replaceAll("[^a-z0-9]", "");
        return Game.byKey(flat.matches(".*(freedomunite|2ndg|mhfu|mhp2g).*") ? "FU" : flat.matches(".*(portable3|3rd|mhp3).*") ? "P3"
            : flat.matches(".*(freedom2|portable2|mhf2).*") ? "F2" : flat.matches(".*(monsterhunterfreedom|mhf1).*") ? "F1" : "");
    }

    /** "MHF1X 1.21.5" from the name of the file, or "". */
    static String mod(String name) {
        Matcher m = MOD.matcher(name);
        return m.find() ? ("MHF1X " + (m.group(1) == null ? "" : m.group(1))).trim() : "";
    }

    String id() throws IOException {
        byte[] b = inside("UMD_DATA.BIN");
        return b == null ? "" : new String(b, 0, Math.min(10, b.length), StandardCharsets.US_ASCII).replace("-", "").trim();
    }

    private ByteBuffer read(long at, int size) throws IOException {
        ByteBuffer b = ByteBuffer.allocate(size).order(ByteOrder.LITTLE_ENDIAN);
        while (b.hasRemaining()) if (file.read(b, at + b.position()) <= 0) throw new EOFException();
        return b;
    }

    private byte[] sector(int n) throws IOException {
        if (n < 0) throw new EOFException();
        if (block == 0) return read(n * 2048L, 2048).array();
        long inside = n * 2048L, at = inside / block;
        ByteBuffer index = read(24 + at * 4, 8);
        long from = (index.getInt(0) & 0x7FFFFFFFL) << shift, to = (index.getInt(4) & 0x7FFFFFFFL) << shift;
        if (to < from || to - from > 2L * block + 4096) throw new IOException("Not a CSO");
        byte[] whole = read(from, (int) (to - from)).array();
        if (index.getInt(0) >= 0) {
            Inflater z = new Inflater(true);
            byte[] out = new byte[block];
            try {
                z.setInput(whole);
                for (int got = 0, m; got < block && (m = z.inflate(out, got, block - got)) > 0;) got += m;
            } catch (DataFormatException e) { throw new IOException(e); } finally { z.end(); }
            whole = out;
        }
        int o = (int) (inside % block);
        return Arrays.copyOfRange(whole, o, o + 2048);
    }

    private byte[] sectors(int at, int size) throws IOException {
        byte[] all = new byte[size];
        for (int got = 0; got < size; got += 2048) System.arraycopy(sector(at + got / 2048), 0, all, got, Math.min(2048, size - got));
        return all;
    }

    private static final Pattern INSIDE = Pattern.compile("MHF1X [0-9]+(?:\\.[0-9]+)+");

    /** What is in the game's program: null = the original one, which is encrypted; "MHF1X 1.22.1"; or "" for another change. */
    String patched() throws IOException {
        byte[] b = program = inside("PSP_GAME/SYSDIR/EBOOT.BIN");
        if (b == null || b.length < 4) return "";
        if (b[1] != 'E' || b[2] != 'L' || b[3] != 'F') return null;
        Matcher m = INSIDE.matcher(new String(b, StandardCharsets.ISO_8859_1));
        return m.find() ? m.group() : "";
    }

    boolean packed() { return block != 0; }

    /** The settings that were chosen for a game with the mod, after patched(). null = none. */
    int[] chosen() { return program == null ? null : Patch.Options.chosen(program); }

    /** A file of the disc, at most 2 MB. null = not there. */
    byte[] inside(String way) throws IOException { int[] f = find(way); return f == null || f[1] < 0 || f[1] > 2 << 20 ? null : sectors(f[0], f[1]); }

    /** Where a file of the disc is, by its way through the folders, and its size. */
    private int[] find(String way) throws IOException {
        ByteBuffer top = ByteBuffer.wrap(sector(16)).order(ByteOrder.LITTLE_ENDIAN);
        int at = top.getInt(158), size = top.getInt(166);
        for (String name : way.split("/")) {
            if (size < 0) return null;
            ByteBuffer folder = ByteBuffer.wrap(sectors(at, Math.min(size, 1 << 16))).order(ByteOrder.LITTLE_ENDIAN);
            at = -1;
            for (int i = 0; i + 33 < folder.capacity();) {
                int length = folder.get(i) & 255, letters = folder.get(i + 32) & 255;
                if (length < 34) { i = (i / 2048 + 1) * 2048; continue; } // a record never crosses into the next sector
                if (i + 33 + letters <= folder.capacity() && new String(folder.array(), i + 33, letters, StandardCharsets.US_ASCII).split(";")[0].equals(name)) { at = folder.getInt(i + 2); size = folder.getInt(i + 10); break; }
                i += length;
            }
            if (at < 0) return null;
        }
        return new int[] { at, size };
    }
}
