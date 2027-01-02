package app.mhf1x.mhx;

import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.UriPermission;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

/** Everything the app knows: the hunter, the games, the servers. The screen shows its state and sends what is pressed. */
final class Core {
    private static final String SELF = "self"; // in place of an address: this phone
    private static final String[] PPSSPP = { "org.ppsspp.ppssppgold", "org.ppsspp.ppsspp" };
    private static Core one;
    static synchronized Core get(Context c) { return one == null ? one = new Core(c.getApplicationContext()) : one; }

    interface Screen { void show(String what, Object value); }

    private final Context app;
    private final SharedPreferences kept;
    private final Files files;
    private final Host host = new Host(Host.PORT, this::tell);
    private final ExecutorService work = Executors.newCachedThreadPool(), inTurn = Executors.newSingleThreadExecutor();
    private final Handler clock = new Handler(Looper.getMainLooper());
    private volatile Screen screen;
    private volatile boolean serving, asking, searching;
    private volatile List<Server> servers = Collections.emptyList(), around = Collections.emptyList();
    private volatile List<Net.Address> networks = Collections.emptyList();
    private long askedAt, searchedAt, newestAt;
    private volatile Patch newest;      // null = the website did not say yet
    private volatile String newestApp = ""; // the newest MHX, in the same way
    private volatile boolean checking, silent; // the website is asked for it, and it did not answer
    private volatile int making = -1;   // percent of the new game. -1 = none is made
    private volatile String doing = "";
    private volatile boolean stop;
    final Sos sos;
    private final List<?> quests;       // that can be played with others
    private volatile boolean watching;  // FlareService runs
    private long toldAt;
    private volatile Sos.Flare going;   // whom the hunter said they would help
    volatile String asked = "";         // a flare from a notification, or "join " and the flare
    private volatile Object ended;      // how it went, while nobody looked

    private Core(Context app) {
        this.app = app;
        kept = app.getSharedPreferences("mhx", Context.MODE_PRIVATE);
        files = new Files(app.getContentResolver());
        List<?> all = Collections.emptyList();
        try (java.io.InputStream in = app.getAssets().open("quests.json")) {
            java.io.ByteArrayOutputStream text = new java.io.ByteArrayOutputStream();
            byte[] b = new byte[8192];
            for (int n; (n = in.read(b)) > 0;) text.write(b, 0, n);
            all = (List<?>) Json.read(new String(text.toByteArray(), StandardCharsets.UTF_8));
        } catch (IOException | RuntimeException e) { /* quests are shown as numbers */ }
        quests = all;
        sos = new Sos(Sos.SERVICE, new Sos.Ear() {
            @Override public void changed() { flares(); }
            @Override public void born(Sos.Flare f) { news(f); }
        });
    }

    private String kept(String key, String otherwise) { return kept.getString(key, otherwise); }
    private void keep(String key, String value) { kept.edit().putString(key, value).apply(); }
    private Game game() { Game g = Game.byKey(kept("game", "F1")); return g == null ? Game.ALL[0] : g; }

    // ---- While the screen is seen

    private final Runnable tick = new Runnable() {
        @Override public void run() {
            work.execute(Core.this::networks);
            long now = System.currentTimeMillis();
            if (screen != null && now - askedAt > 45000) ask();
            if (screen != null && now - searchedAt > 25000) search();
            if (screen != null && now - newestAt > (newest == null || silent ? 60000 : 30 * 60000)) askPatch(false);
            if (screen != null || serving) clock.postDelayed(this, 4000);
        }
    };

    /** The MHX that is out when it is newer than this one, or "". */
    private String newerApp() { return !newestApp.isEmpty() && Patch.later(newestApp, version()) ? newestApp : ""; }

    /** Is there a newer patch, or a newer MHX? told = the hunter asked, so they hear the answer. */
    private void askPatch(boolean told) {
        if (checking) return;
        checking = true;
        newestAt = System.currentTimeMillis();
        tell();
        work.execute(() -> {
            Patch had = newest;
            try { newest = Patch.newest(Patch.SITE); silent = false; } catch (IOException | RuntimeException e) { silent = true; }
            if (!silent) try { newestApp = Patch.app(Patch.APPS); } catch (IOException | RuntimeException e) { /* the patch is what counts */ }
            checking = false;
            options();
            tell();
            if (told) note(silent ? "The website does not answer. Is this phone online?" : (newerApp().isEmpty() ? "" : "New: MHX " + newerApp() + ". ") + (had != null && !had.name.equals(newest.name) ? "New: MHF1X " + newest.name + "." : "The newest mod is MHF1X " + newest.name + "."), silent);
        });
    }

    void seen(Screen s) {
        screen = s;
        sos.listen(s != null || watching);
        if (s != null) { FlareService.quiet(app); if (wantsWatch() && !watching) runWatch(true); }
        clock.removeCallbacks(tick);
        if (s == null) { if (serving) clock.postDelayed(tick, 4000); return; }
        clock.post(tick);
        look();
        Object how = ended;
        if (how != null) { ended = null; s.show("made", how); }
    }

    private void networks() {
        List<Net.Address> now = Net.all();
        boolean other = !now.toString().equals(networks.toString());
        networks = now;
        if (serving) host.use(now);
        if (other) { searchedAt = 0; sos.again(); tell(); }
    }

    private void note(String text, boolean bad) { Screen s = screen; if (s != null) s.show("note", Json.of("text", text, "bad", bad)); }

    // ---- SOS flares

    /** Is there a reason to go on without the screen? */
    boolean wantsWatch() { return kept("tell", "").equals("yes"); }
    private void runWatch(boolean on) { try { FlareService.run(app, on); } catch (RuntimeException e) { note("Android did not allow MHX to watch for flares. Open MHX and try again.", true); } }

    /** From the service. */
    void watch(boolean on) {
        watching = on;
        sos.listen(on || screen != null);
        if (on && !wantsWatch()) runWatch(false);
    }

    private void flares() {
        clock.post(() -> { if (watching) { if (wantsWatch()) FlareService.tell(app, this); else runWatch(false); } });
        tell();
    }
    private Object quest(int id) { for (Object q : quests) if (Json.number(Json.get(q, "id")) == id) return q; return null; }

    private void news(Sos.Flare f) {
        String rank = kept("tellRank", "");
        long now = System.currentTimeMillis();
        if (screen != null || !kept("tell", "").equals("yes") || !rank.isEmpty() && !f.rank.isEmpty() && !f.rank.equals(rank) || f.name.equals(kept("name", "")) || now - toldAt < 20000) return; // the hunter's own, fired in the game on this phone, is no news
        toldAt = now;
        FlareService.news(app, f, quest(f.quest));
    }

    /** Chooses the server of a flare and tells its hunter. The start is left to the hunter here. */
    private void join(String id) {
        Sos.Flare f = sos.byId(id);
        if (f == null) { note("That hunt is over.", true); return; }
        if (!f.open()) { note("You cannot join that hunt any more.", true); return; }
        keep("game", "F1");
        keep("server", f.server);
        going = f;
        Screen s = screen;
        if (s != null) s.show("go", "play");
        tell();
        note((f.size > 0 ? "The hunt is in " : f.name + " waits in ") + f.where + ". Press Play, then enter that hall.", false);
        if (f.size == 0) work.execute(() -> { try { sos.come(id); } catch (Sos.Refused e) { /* only a courtesy */ } });
    }

    // ---- The own server

    void host(boolean on) { try { HostService.run(app, on); } catch (RuntimeException e) { note("Android did not allow the server to start. Open MHX and try again.", true); } }

    /** From the service, which is what keeps it alive. */
    void serve(boolean on) {
        serving = on;
        inTurn.execute(() -> { networks = Net.all(); host.use(serving ? networks : Collections.emptyList()); tell(); });
        clock.removeCallbacks(tick);
        clock.post(tick);
    }

    // ---- The others

    void ask() {
        askedAt = System.currentTimeMillis();
        if (asking) return;
        asking = true;
        work.execute(() -> {
            try {
                Map<String, Server> had = new LinkedHashMap<>(), all = new LinkedHashMap<>();
                for (Server s : servers) had.put(s.host, s);
                for (Object o : customs()) { Server s = Server.of(Json.text(o, "host"), Json.text(o, "name"), "Added by you", Json.text(o, "report")); s.custom = true; all.put(s.host, s); }
                for (Server s : Server.directory()) if (!all.containsKey(s.host)) all.put(s.host, s); else { Server mine = all.get(s.host); mine.place = s.place; if (mine.report.isEmpty()) mine.report = s.report; }
                List<Future<?>> asks = new ArrayList<>();
                for (Server s : all.values()) {
                    if (had.containsKey(s.host)) s.halls = had.get(s.host).halls; // until the new ones are here
                    asks.add(work.submit(() -> { s.ms = Net.knock(s.host, Host.PORT, 3000); if (s.ms >= 0 && !s.readReport() && s.custom) for (Game g : Game.ALL) if (!s.ask(g, Host.PORT)) break; }));
                }
                if (servers.isEmpty()) servers = new ArrayList<>(all.values());
                for (Future<?> f : asks) try { f.get(); } catch (Exception e) { /* that one stays without an answer */ }
                servers = new ArrayList<>(all.values());
            } finally { asking = false; tell(); }
        });
    }

    void search() {
        searchedAt = System.currentTimeMillis();
        if (searching) return;
        searching = true;
        work.execute(() -> {
            try {
                List<Server> found = new ArrayList<>();
                for (String ip : Net.search(Net.all(), Host.PORT)) {
                    Server s = Server.of(ip, "Hunters around you", "In your network", "");
                    s.local = true;
                    s.ms = Net.knock(ip, Host.PORT, 1500);
                    boolean answers = false;
                    for (Game g : Game.ALL) { if (!s.ask(g, Host.PORT)) break; answers = true; }
                    if (answers) found.add(s);
                }
                around = found;
            } finally { searching = false; tell(); }
        });
    }

    private List<Object> customs() { try { return new ArrayList<>((List<?>) Json.read(kept("custom", "[]"))); } catch (RuntimeException e) { return new ArrayList<>(); } }

    private void add(String text) {
        String at = text.trim().toLowerCase(java.util.Locale.ROOT).replaceFirst("^[a-z]+://", "").replaceFirst("[/:].*$", "");
        if (!Server.isHost(at)) { note("That is not an address. It looks like play.example.com or 192.168.1.20.", true); return; }
        if (Net.knock(at, Host.PORT, 4000) < 0) { note(at + " does not answer as a server for PPSSPP.", true); return; }
        String report = "";
        for (String way : new String[] { "https://" + at + "/data.json", "http://" + at + "/data.json", "http://" + at + ":27315/data.json", "https://" + at + "/status.xml" }) {
            Server s = Server.of(at, at, "", way);
            if (s.readReport()) { report = way; break; }
        }
        List<Object> all = customs();
        for (Object o : new ArrayList<>(all)) if (Json.text(o, "host").equals(at)) all.remove(o);
        all.add(Json.of("host", at, "name", at, "report", report));
        keep("custom", Json.write(all));
        keep("server", at);
        note(at + " answers, and is now your server.", false);
        askedAt = 0;
        ask();
        tell();
    }

    private void remove(String at) {
        List<Object> all = customs();
        for (Object o : new ArrayList<>(all)) if (Json.text(o, "host").equals(at)) all.remove(o);
        keep("custom", Json.write(all));
        if (kept("server", "").equals(at)) keep("server", "");
        List<Server> left = new ArrayList<>();
        for (Server s : servers) if (!s.host.equals(at) || !s.custom) left.add(s);
        servers = left;
        tell();
    }

    // ---- PPSSPP and the games

    private List<Uri> trees() {
        List<Uri> all = new ArrayList<>();
        for (UriPermission p : app.getContentResolver().getPersistedUriPermissions()) if (p.isReadPermission()) all.add(p.getUri());
        return all;
    }

    private static final int FLAGS = Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION;

    void opened(Uri tree) {
        inTurn.execute(() -> {
            try { app.getContentResolver().takePersistableUriPermission(tree, FLAGS); } catch (SecurityException e) { note("Android did not open that folder.", true); return; }
            int games = files.copies.size();
            boolean had = !files.settings.isEmpty();
            files.look(trees());
            if (!had && !files.settings.isEmpty()) note("Found PPSSPP's settings" + (files.copies.size() > games ? " and your games." : "."), false);
            else if (files.copies.size() > games) note("Found " + (files.copies.size() - games) + (files.copies.size() - games == 1 ? " game." : " games."), false);
            else note("Neither PPSSPP's settings nor a Monster Hunter are in that folder.", true);
            tell();
        });
    }

    private void close(String tree) {
        try { app.getContentResolver().releasePersistableUriPermission(Uri.parse(tree), FLAGS); } catch (RuntimeException e) { /* it was gone */ }
        look();
    }

    private void look() {
        inTurn.execute(() -> {
            files.look(trees());
            tell();
            // PPSSPP writes its settings when it ends. If it was open while they were changed, the change is gone
            String[] saved = kept("saved", "").split("\\|");
            if (saved.length == 2 && !files.settings.isEmpty()) try {
                String text = new String(files.read(files.settings.get(0).uri), StandardCharsets.UTF_8);
                if (!saved[1].equals(Ini.value(text, "Network", "proAdhocServer"))) { keep("saved", ""); note("PPSSPP has another server again. It was open when the settings changed: close it, then press Play here.", true); }
            } catch (IOException e) { /* the next look tells */ }
        });
    }

    private Files.Copy chosen(Game g) {
        Files.Copy first = null;
        String wanted = kept("copy " + g.key, "");
        for (Files.Copy c : files.copies) if (c.game == g) { if (c.uri.equals(wanted)) return c; if (first == null) first = c; }
        return first;
    }

    private String program() {
        for (String p : PPSSPP) try { app.getPackageManager().getPackageInfo(p, 0); return p; } catch (PackageManager.NameNotFoundException e) { /* the next one */ }
        return null;
    }

    private String version() { try { return app.getPackageManager().getPackageInfo(app.getPackageName(), 0).versionName; } catch (PackageManager.NameNotFoundException e) { return ""; } }

    private String address() {
        String s = kept("server", "");
        if (!s.equals(SELF)) return s;
        List<String> open = host.open();
        return open.isEmpty() ? "" : open.get(0);
    }

    /** Writes the name and the server into PPSSPP's settings and starts the game. PPSSPP has to be closed for that, if anything changes. */
    private void play(boolean closed) {
        Game g = game();
        Files.Copy copy = chosen(g);
        String name = kept("name", ""), at = address(), program = program();
        if (program == null) { note("PPSSPP is not on this phone yet. Get it first.", true); return; }
        if (files.settings.isEmpty()) { note("Open PPSSPP's folder first.", true); return; }
        if (copy == null) { note(g.name + " was not found. Open the folder with your games.", true); return; }
        if (!Ini.isName(name)) { note("A name has 3 to 16 letters, digits, - or _.", true); return; }
        if (kept("server", "").equals(SELF) && at.isEmpty()) { note(serving ? "This phone is in no network. Join a Wi-Fi or switch the hotspot on." : "Your server is off. Switch it on under Nearby.", true); return; }
        if (!Server.isHost(at)) { note("Choose a server first.", true); return; }
        try {
            boolean near = at.matches("[0-9.]+") && Net.isPrivate(java.net.InetAddress.getByName(at).getAddress());
            Ini.Hunts hunts = !near ? Ini.Hunts.AS_LISTED : Net.knock(at, Host.PORT + 1, 1500) >= 0 ? Ini.Hunts.RELAY : Ini.Hunts.DIRECT;
            Map<Files.Entry, String[]> changes = new LinkedHashMap<>();
            for (Files.Entry e : files.settings) {
                boolean general = e == files.settings.get(0);
                if (!general && !g.ids.contains(e.name.substring(0, 9).toUpperCase(java.util.Locale.ROOT))) continue;
                String was = new String(files.read(e.uri), StandardCharsets.UTF_8), now = Ini.with(was, name, at, hunts, general);
                if (!was.equals(now)) changes.put(e, new String[] { was, now });
            }
            if (!changes.isEmpty() && !closed) { Screen s = screen; if (s != null) s.show("close", at); return; }
            for (Map.Entry<Files.Entry, String[]> c : changes.entrySet()) {
                files.keep(c.getKey(), c.getValue()[0].getBytes(StandardCharsets.UTF_8));
                files.write(c.getKey().uri, c.getValue()[1].getBytes(StandardCharsets.UTF_8));
            }
            keep("saved", name + "|" + at);
        } catch (IOException | RuntimeException e) { note("PPSSPP's settings could not be written: " + e.getMessage() + ". Open its folder again.", true); return; }
        Uri disc = Uri.parse(copy.uri);
        Screen shown = screen;
        if (shown != null) shown.show("depart", null);
        Intent go = new Intent(Intent.ACTION_VIEW).setDataAndType(disc, "application/octet-stream").setClassName(program, "org.ppsspp.ppsspp.PpssppActivity")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_GRANT_READ_URI_PERMISSION);
        go.setClipData(ClipData.newRawUri("", disc));
        Sos.Flare to = going;
        if (to != null && to.server.equals(at)) { going = null; clock.post(() -> android.widget.Toast.makeText(app, "Enter " + to.where + ". " + to.name + " waits there.", android.widget.Toast.LENGTH_LONG).show()); }
        try { app.startActivity(go); } catch (ActivityNotFoundException | SecurityException e) { note("PPSSPP could not be started. Open it and choose the game there: name and server are set.", true); }
    }

    private Files.Copy original() { for (Files.Copy c : files.copies) if (c.original) return c; return null; }
    /** What the new game is made from, if nothing else is chosen: the original, or the newest game with the mod. */
    private Files.Copy source() { Files.Copy o = original(); if (o == null) for (Files.Copy c : files.copies) if (c.again) return c; return o; }
    private Files.Copy copy(String uri) { for (Files.Copy c : files.copies) if (c.uri.equals(uri)) return c; return null; }

    /** The open folder that new games go to, or null for the one of the original. */
    private Uri into() { String kept = kept("into", ""); for (Uri t : trees()) if (t.toString().equals(kept)) return android.provider.DocumentsContract.buildDocumentUriUsingTree(t, android.provider.DocumentsContract.getTreeDocumentId(t)); return null; }

    private void step(String name, int percent) { making = percent; doing = name; Screen s = screen; if (s != null) s.show("making", Json.of("step", name, "percent", percent)); }

    /** The game with the newest mod, from a game in one of the folders. old = the version it takes the place of, or "". settings: every one by its number, or null. */
    private void make(String old, String source, List<?> settings) {
        Patch patch = newest;
        Files.Copy from = copy(source), before = copy(old);
        if (making >= 0) return;
        if (patch == null) { over(false, "The website does not answer. Is this phone online?"); return; }
        if (from == null || !from.original && !from.again) { over(false, "Open the folder with Monster Hunter Freedom, USA, as an ISO: the original, or one with MHF1X."); return; }
        stop = false;
        step("load", 0);
        tell();
        work.execute(() -> {
            String said;
            boolean good = false;
            try {
                byte[] what = patch.load(Patch.SITE);
                Uri chosen = into();
                files.make(from, chosen == null ? from.folder : chosen, patch, what, settings, before == null ? Collections.emptyList() : Collections.singletonList(before), share -> {
                    if (stop) throw new Patch.Refused("Stopped. Your own file is as it was.");
                    int now = (int) (share * 100);
                    if (now != making || !doing.equals("write")) step("write", now);
                });
                step("end", 100);
                said = patch.file();
                good = true;
            } catch (Patch.Refused e) { said = e.getMessage(); }
            catch (IOException | RuntimeException e) { said = "The game could not be made. Is there 750 MB of free space, and is the folder still open to MHX?"; }
            files.look(trees());
            if (good) for (Files.Copy c : files.copies) if (c.name.equals(patch.file())) { keep("copy F1", c.uri); keep("game", "F1"); }
            making = -1;
            over(good, said);
            tell();
        });
    }

    private void over(boolean good, String said) { Screen s = screen; ended = Json.of("good", good, "text", said); if (s != null) { s.show("made", ended); ended = null; } }

    private void delete(String uri) {
        Files.Copy c = copy(uri);
        if (c == null || making >= 0) return;
        try { files.delete(c); note(c.name + " is deleted.", false); } catch (Patch.Refused e) { note(e.getMessage(), true); } catch (IOException | RuntimeException e) { note("Android did not delete it.", true); }
        files.look(trees());
        tell();
    }

    String ppsspp() { String p = program(); return p == null ? PPSSPP[1] : p; }

    // ---- To and from the screen

    /** What was pressed. */
    void take(Object q) {
        String v = Json.text(q, "value");
        switch (Json.text(q, "do")) {
            case "name": keep("name", v.trim()); break;
            case "game": if (Game.byKey(v) != null) keep("game", v); tell(); break;
            case "copy": keep("copy " + game().key, v); tell(); break;
            case "server": keep("server", v); tell(); break;
            case "host": host(Json.get(q, "on") == Boolean.TRUE); break;
            case "refresh": askedAt = 0; ask(); search(); look(); tell(); break;
            case "check": askPatch(true); break;
            case "hunts": sos.again(); break;
            case "add": work.execute(() -> add(v)); break;
            case "remove": remove(v); break;
            case "forget": close(v); break;
            case "make": { Object all = Json.get(q, "settings"); inTurn.execute(() -> make(v, Json.text(q, "from"), all instanceof List ? (List<?>) all : null)); break; }
            case "stop": stop = true; break;
            case "delete": inTurn.execute(() -> delete(v)); break;
            case "into": keep("into", v); tell(); break;
            case "play": inTurn.execute(() -> play(Json.get(q, "closed") == Boolean.TRUE)); break;
            case "tell": keep("tell", Json.get(q, "on") == Boolean.TRUE ? "yes" : ""); if (wantsWatch() != watching) runWatch(wantsWatch()); tell(); break;
            case "tellRank": keep("tellRank", v); tell(); break;
            case "join": inTurn.execute(() -> join(v)); break;
            default:
                Screen page = screen;
                if (page != null) { page.show("quests", quests); options(); }
                tell();
                String flare = asked;
                asked = "";
                if (flare.startsWith("join ")) inTurn.execute(() -> join(flare.substring(5)));
                else if (page != null && !flare.isEmpty()) inTurn.execute(() -> page.show("flare", flare));
        }
    }

    /** The settings that can be chosen before a game is made, once the website has told them. */
    private void options() { Screen s = screen; Patch p = newest; if (s != null && p != null) s.show("options", p.options == null ? null : p.options.shown); }
    private static List<Object> list(int[] values) { List<Object> all = new ArrayList<>(); for (int v : values) all.add(v); return all; }

    private void tell() {
        if (screen == null) return;
        inTurn.execute(() -> {
            Screen s = screen;
            if (s == null) return;
            Game chosen = game();
            List<Object> games = new ArrayList<>(), all = new ArrayList<>(), people = new ArrayList<>(), nets = new ArrayList<>(), folders = new ArrayList<>();
            for (Game g : Game.ALL) {
                Files.Copy c = chosen(g);
                List<Object> copies = new ArrayList<>();
                for (Files.Copy o : files.copies) if (o.game == g) copies.add(Json.of("uri", o.uri, "title", o.mod.isEmpty() ? "Original" : o.mod, "file", o.name, "place", Files.place(o.folder), "original", o.original, "made", o.made, "again", o.again, "settings", o.settings == null ? null : list(o.settings)));
                games.add(Json.of("key", g.key, "name", g.name, "title", g.title, "copies", copies, "copy", c == null ? null : c.uri));
            }
            for (List<Server> some : new List[] { around, servers }) for (Server o : some) all.add(Json.of("host", o.host, "name", o.name, "place", o.place, "ms", o.ms, "local", o.local, "custom", o.custom, "halls", o.show()));
            for (Host.Person p : host.people()) people.add(Json.of("name", p.name, "game", p.game == null ? "" : p.game.name, "hall", p.hall, "direct", p.direct));
            for (Net.Address a : networks) nets.add(Json.of("name", a.name, "ip", a.toString(), "open", host.open().contains(a.toString())));
            for (Uri t : trees()) { String[] way = String.valueOf(t.getLastPathSegment()).split(":"); folders.add(Json.of("uri", t.toString(), "name", way.length > 1 ? way[1] : "The whole storage")); }
            Files.Copy original = original(), source = source();
            Uri into = into();
            List<Object> burning = new ArrayList<>();
            for (Sos.Flare f : sos.flares) burning.add(f.show());
            List<Object> hunts = new ArrayList<>();
            for (Sos.Flare f : sos.hunts) hunts.add(f.show());
            Object calls = Json.of("live", sos.live, "flares", burning, "hunts", hunts, "tell", kept("tell", "").equals("yes"), "rank", kept("tellRank", ""));
            s.show("state", Json.of("sos", calls, "newest", newest == null ? "" : newest.name, "checking", checking, "original", original == null ? "" : original.uri, "source", source == null ? "" : source.uri, "into", into == null ? "" : kept("into", ""), "making", making, "step", doing, "name", kept("name", ""), "game", chosen.key, "server", kept("server", ""), "games", games, "servers", all, "asking", asking, "searching", searching,
                "hosting", serving, "problem", host.problem(), "networks", nets, "people", people, "folders", folders, "ppsspp", program() != null, "settings", !files.settings.isEmpty(), "version", version(), "app", newerApp()));
        });
    }
}
