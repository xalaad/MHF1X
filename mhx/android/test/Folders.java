package app.mhf1x.mhx;

import android.content.ContentResolver;
import android.net.Uri;
import java.io.File;
import java.nio.file.StandardCopyOption;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

/** For mhx/android/test.py: making, replacing and deleting games in folders, with a made-up Android. Folders ISO PATCH VERSION WORKFOLDER */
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

        files.make(original, original.folder, patch, what, none, s -> { });
        files.look(trees);
        Files.Copy made = find(files, name);
        check("the game is made beside it", names(games).equals(name + " Original.iso") && made.made && made.mod.equals("MHF1X " + a[2]));

        ContentResolver.log.clear();
        files.make(original, original.folder, patch, what, none, s -> check1(games, name, s));
        check("patched again: replaced, after the new one was whole", names(games).equals(name + " Original.iso") && ContentResolver.log.equals(Collections.singletonList("delete " + name)) && whole);

        // An older version, under its name
        File older = new File(games, "MHF1X_v1.0.0.iso"); new File(games, name).renameTo(older);
        files.look(trees);
        try { files.make(original, original.folder, patch, what, Collections.singletonList(find(files, older.getName())), s -> { if (s > .5) throw new Patch.Refused("Stopped"); }); check("stops", false); }
        catch (Patch.Refused e) { check("stopped: the old one is still there, and nothing half", names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        byte[] half = Arrays.copyOf(what, what.length / 2);
        try { files.make(original, original.folder, patch, half, Collections.singletonList(find(files, older.getName())), s -> { }); check("a broken patch", false); }
        catch (Patch.Refused e) { check("a broken patch leaves the old one", names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        android.system.Os.free = 1000; ContentResolver.log.clear();
        try { files.make(original, original.folder, patch, what, none, s -> { }); check("no room", false); }
        catch (Patch.Refused e) { check("no room: refused, and nothing is deleted but its own part", e.getMessage().contains("free space") && names(games).equals("MHF1X_v1.0.0.iso Original.iso")); }
        ContentResolver.log.clear(); android.system.Os.free = 100 << 20;
        files.make(original, original.folder, patch, what, Collections.singletonList(find(files, older.getName())), s -> { });
        check("room for one only: the old one goes first", names(games).equals(name + " Original.iso") && ContentResolver.log.get(0).equals("delete MHF1X_v1.0.0.iso"));
        android.system.Os.free = Long.MAX_VALUE / 2;

        // Into another folder
        File other = new File(root, "PSP/New"); other.mkdirs();
        files.make(original, new Uri("primary:PSP", "primary:PSP/New"), patch, what, none, s -> { });
        check("into another folder", names(other).equals(name) && names(games).equals(name + " Original.iso"));
        new File(other, name).delete();

        files.look(trees);
        try { files.delete(find(files, "Original.iso")); check("the original cannot be deleted", false); } catch (Patch.Refused e) { check("the original cannot be deleted", new File(games, "Original.iso").exists()); }
        files.make(original, original.folder, patch, what, Collections.singletonList(original), s -> { });
        check("nor taken for an old version", new File(games, "Original.iso").exists());
        files.look(trees);
        files.delete(find(files, name));
        check("a game with the mod can", names(games).equals("Original.iso"));
        java.nio.file.Files.move(new File(games, "Original.iso").toPath(), new File(games, name).toPath(), StandardCopyOption.ATOMIC_MOVE);
        files.look(trees);
        try { files.make(find(files, name), original.folder, patch, what, none, s -> { }); check("an original with the name of the new game", false); }
        catch (Patch.Refused e) { check("an original with the name of the new game is not touched", names(games).equals(name) && new File(games, name).length() == Patch.SIZE); }
        check("the original is unchanged", new File(games, name).lastModified() == stamp);
        System.exit(failed);
    }
    static boolean whole = true;
    static void check1(File games, String name, double s) { whole &= new File(games, name).exists(); }
}
