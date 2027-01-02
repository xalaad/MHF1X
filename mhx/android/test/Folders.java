package app.mhf1x.mhx;

import android.content.ContentResolver;
import android.net.Uri;
import java.io.File;
import java.nio.file.StandardCopyOption;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

/** For mhx/android/test.py: making, replacing and deleting games in folders, with a made-up Android. Folders ISO PATCH VERSION WORKFOLDER OPTIONS [OLDER_PATCH] */
final class Folders {
    static int failed;
    static void check(String what, boolean ok) { System.out.println((ok ? "ok    " : "FAIL  ") + what); if (!ok) failed++; }
    static String names(File f) { String[] n = f.list(); Arrays.sort(n); return String.join(" ", n); }
    static Files.Copy find(Files files, String name) { for (Files.Copy c : files.copies) if (c.name.equals(name)) return c; return null; }

    public static void main(String[] a) throws Exception {
        File root = ContentResolver.root = new File(a[3]), games = new File(root, "PSP/GAME");
        games.mkdirs();
        java.nio.file.Files.copy(new File(a[0]).toPath(), new File(games, "Original.iso").toPath()); // the real one is never near what deletes
        byte[] what = java.nio.file.Files.readAllBytes(new File(a[1]).toPath());
        Patch patch = new Patch(); patch.name = a[2];
        String name = patch.file();
        Files files = new Files(new ContentResolver());
        List<Uri> trees = Collections.singletonList(new Uri("primary:PSP", null));
        files.look(trees);
        Files.Copy original = find(files, "Original.iso");
        check("the original is known by what is in it", original != null && original.original && !original.made && original.mod.isEmpty() && Files.place(original.folder).equals("PSP/GAME"));
        long stamp = new File(games, "Original.iso").lastModified();
        List<Files.Copy> none = Collections.emptyList();

        files.make(original, original.folder, patch, what, null, none, s -> { });
        files.look(trees);
        Files.Copy made = find(files, name);
        check("the game is made beside it", names(games).equals(name + " Original.iso") && made.made && made.mod.equals("MHF1X " + a[2]));

        ContentResolver.log.clear();
        files.make(original, original.folder, patch, what, null, none, s -> check1(games, name, s));
        check("patched again: replaced, after the new one was whole", names(games).equals(name + " Original.iso") && ContentResolver.log.equals(Collections.singletonList("delete " + name)) && whole);

        // Made again from itself, with other settings, and back to how the mod comes
        patch.options = Patch.Options.read(new String(java.nio.file.Files.readAllBytes(new File(a[4]).toPath()), "UTF-8"), a[2]);
        String good = sum(new File(games, name));
        check("a game with the mod can be a source", made.again && made.settings == null && !made.original);
        List<Object> mine = new java.util.ArrayList<>(); for (int v : patch.options.values) mine.add((double) v);
        List<Object> normal = new java.util.ArrayList<>(mine);
        mine.set(0, 0.0); mine.set(30, 1.0);
        ContentResolver.log.clear();
        files.make(made, made.folder, patch, what, mine, none, s -> check1(games, name, s));
        int stamp32 = 0x811C9DC5; byte[] block = new byte[72];
        try (java.io.RandomAccessFile f = new java.io.RandomAccessFile(new File(games, name), "r")) { f.seek(patch.options.at); f.readFully(block); }
        boolean same = new String(block, 0, 8, "US-ASCII").equals("SETSMH1X");
        for (int i = 0; i < 60; i++) { int v = ((Double) mine.get(i)).intValue(); same &= block[8 + i] == (byte) v; stamp32 = (stamp32 ^ v) * 0x01000193; }
        stamp32 |= 1;
        for (int i = 0; i < 4; i++) same &= block[68 + i] == (byte) (stamp32 >> 8 * i);
        check("its settings are on the disc", same && whole && names(games).equals(name + " Original.iso") && !sum(new File(games, name)).equals(good));
        files.look(trees); made = find(files, name);
        check("and found again", made.settings != null && made.settings[0] == 0 && made.settings[30] == 1);
        files.make(made, made.folder, patch, what, normal, none, s -> { });
        check("back to how the mod comes: byte for byte the same", sum(new File(games, name)).equals(good));
        mine.set(0, 77.0); mine.set(30, 0.0); mine.set(59, 3.0);
        check("values that there are not are left out", Arrays.equals(patch.options.block(mine), patch.options.block(normal)));
        if (a.length > 5) {
            Patch then = new Patch(); then.name = "1.25.1";
            new File(root, "PSP/Older").mkdirs(); File there = new File(root, "PSP/Older");
            files.make(original, new Uri("primary:PSP", "primary:PSP/Older"), then, java.nio.file.Files.readAllBytes(new File(a[5]).toPath()), null, none, s -> { });
            files.look(trees); Files.Copy last = find(files, then.file());
            android.system.Os.free = 100 << 20; ContentResolver.log.clear();
            try { files.make(last, last.folder, patch, what, null, Collections.singletonList(last), s -> { }); check("no room", false); }
            catch (Patch.Refused e) { check("the source never goes before the new game is whole", names(there).equals(then.file())); }
            android.system.Os.free = Long.MAX_VALUE / 2;
            files.make(last, last.folder, patch, what, null, Collections.singletonList(last), s -> { });
            check("an older version is updated from itself", names(there).equals(name) && sum(new File(there, name)).equals(good));
            new File(there, name).delete();
        }
        files.look(trees);

        // An older version, under its name
        File older = new File(games, "MHF1X_v1.0.0.iso"); new File(games, name).renameTo(older);
        files.look(trees);
        try { files.make(original, original.folder, patch, what, null, Collections.singletonList(find(files, older.getName())), s -> { if (s > .5) throw new Patch.Refused("Stopped"); }); check("stops", false); }
        catch (Patch.Refused e) { check("stopped: the old one is still there, and nothing half", names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        byte[] half = Arrays.copyOf(what, what.length / 2);
        try { files.make(original, original.folder, patch, half, null, Collections.singletonList(find(files, older.getName())), s -> { }); check("a broken patch", false); }
        catch (Patch.Refused e) { check("a broken patch leaves the old one", names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        android.system.Os.free = 1000; ContentResolver.log.clear();
        try { files.make(original, original.folder, patch, what, null, none, s -> { }); check("no room", false); }
        catch (Patch.Refused e) { check("no room: refused, and nothing is deleted but its own part", e.getMessage().contains("free space") && names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        ContentResolver.log.clear(); android.system.Os.free = 100 << 20;
        files.make(original, original.folder, patch, what, null, Collections.singletonList(find(files, older.getName())), s -> { });
        check("room for one only: the old one goes first", names(games).equals(name + " Original.iso") && ContentResolver.log.get(0).equals("delete MHF1X_v1.0.0.iso"));
        android.system.Os.free = Long.MAX_VALUE / 2;

        // Into another folder
        File other = new File(root, "PSP/New"); other.mkdirs();
        files.make(original, new Uri("primary:PSP", "primary:PSP/New"), patch, what, null, none, s -> { });
        check("into another folder", names(other).equals(name) && names(games).equals(name + " Original.iso"));
        new File(other, name).delete();

        files.look(trees);
        try { files.delete(find(files, "Original.iso")); check("the original cannot be deleted", false); } catch (Patch.Refused e) { check("the original cannot be deleted", new File(games, "Original.iso").exists()); }
        files.make(original, original.folder, patch, what, null, Collections.singletonList(original), s -> { });
        check("nor taken for an old version", new File(games, "Original.iso").exists());
        files.look(trees);
        files.delete(find(files, name));
        check("a game with the mod can", names(games).equals("Original.iso"));
        java.nio.file.Files.move(new File(games, "Original.iso").toPath(), new File(games, name).toPath(), StandardCopyOption.ATOMIC_MOVE);
        files.look(trees);
        try { files.make(find(files, name), original.folder, patch, what, null, none, s -> { }); check("an original with the name of the new game", false); }
        catch (Patch.Refused e) { check("an original with the name of the new game is not touched", names(games).equals(name) && new File(games, name).length() == Patch.SIZE); }
        check("the original is unchanged", new File(games, name).lastModified() == stamp);
        System.exit(failed);
    }
    static String sum(File f) throws Exception {
        java.security.MessageDigest d = java.security.MessageDigest.getInstance("MD5"); byte[] b = new byte[1 << 20];
        try (java.io.FileInputStream in = new java.io.FileInputStream(f)) { for (int n; (n = in.read(b)) > 0;) d.update(b, 0, n); }
        return Arrays.toString(d.digest());
    }
    static boolean whole = true;
    static void check1(File games, String name, double s) { whole &= new File(games, name).exists(); }
}
