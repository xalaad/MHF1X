package app.mhf1x.mhx;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.RandomAccessFile;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;

/** For mhx/android/test.py: the parts of the app that need no Android, asked in lines of JSON. */
final class Say {
    public static void main(String[] args) throws Exception {
        Host host = new Host(27399, () -> { });
        Server probe = new Server();
        List<String> born = java.util.Collections.synchronizedList(new ArrayList<>());
        Sos sos = new Sos(System.getenv("MHX_SOS"), new Sos.Ear() { @Override public void changed() { } @Override public void born(Sos.Flare f) { born.add(f.id); } });
        BufferedReader in = new BufferedReader(new InputStreamReader(System.in, "UTF-8"));
        for (String line; (line = in.readLine()) != null;) {
            Object q = Json.read(line);
            Object a;
            try {
                switch (Json.text(q, "do")) {
                    case "host":
                        List<Net.Address> at = new ArrayList<>();
                        for (Object ip : Json.list(q, "at")) at.add(new Net.Address((Inet4Address) InetAddress.getByName((String) ip), 24, "Test"));
                        host.use(at);
                        a = Json.of("open", host.open(), "problem", host.problem());
                        break;
                    case "sos-listen": sos.listen(Json.get(q, "on") == Boolean.TRUE); a = null; break;
                    case "sos-again": sos.again(); a = null; break;
                    case "sos-hear": sos.take(Json.text(q, "text")); a = flares(sos, born); break;
                    case "sos-come": sos.come(Json.text(q, "id")); a = null; break;
                    case "sos": a = flares(sos, born); break;
                    case "people":
                        List<Object> all = new ArrayList<>();
                        for (Host.Person p : host.people()) all.add(Json.of("name", p.name, "hall", p.hall, "direct", p.direct, "game", p.game == null ? null : p.game.key));
                        a = all;
                        break;
                    case "report": probe.halls = Collections.emptyMap(); probe.take(Json.text(q, "text")); a = probe.show(); break;
                    case "ask": probe.host = Json.text(q, "host"); probe.halls = Collections.emptyMap(); a = Json.of("ok", probe.ask(Game.byKey(Json.text(q, "game")), 27399), "halls", probe.show()); break;
                    case "list": List<Object> l = new ArrayList<>(); for (Server s : Server.fromList(Json.text(q, "text"))) l.add(Json.of("host", s.host, "report", s.report)); a = l; break;
                    case "ini": a = Ini.with(Json.text(q, "text"), Json.text(q, "name"), Json.text(q, "server"), Ini.Hunts.valueOf(Json.text(q, "hunts")), Json.get(q, "general") == Boolean.TRUE); break;
                    case "disc":
                        try (RandomAccessFile f = new RandomAccessFile(Json.text(q, "file"), "r")) {
                            Disc d = new Disc(f.getChannel());
                            byte[] icon = d.inside("PSP_GAME/ICON0.PNG");
                            a = Json.of("id", d.id(), "icon", icon == null ? 0 : icon.length, "mod", Disc.mod(Json.text(q, "file")), "patched", d.patched());
                        }
                        break;
                    case "app":
                        try { String v = Patch.app(Json.text(q, "site")); a = Json.of("newest", v, "later", Patch.later(v, Json.text(q, "own"))); } catch (java.io.IOException | RuntimeException e) { a = Json.of("newest", ""); }
                        break;
                    case "patch":
                        Patch patch = Patch.newest(Json.text(q, "site"));
                        byte[] what = patch.load(Json.text(q, "site"));
                        try (RandomAccessFile f = new RandomAccessFile(Json.text(q, "file"), "r"); java.io.OutputStream out = new java.io.FileOutputStream(Json.text(q, "to"))) {
                            Patch.check(f.getChannel());
                            double[] share = { 0 };
                            if (Json.get(q, "cut") == Boolean.TRUE) what = java.util.Arrays.copyOf(what, what.length / 2);
                            Patch.apply(f.getChannel(), what, out, null, 0, s -> share[0] = s);
                            a = Json.of("version", patch.name, "share", share[0]);
                        } catch (Patch.Refused e) { a = Json.of("refused", e.getMessage()); }
                        break;
                    case "public":
                        List<Object> p = new ArrayList<>();
                        for (Server s : Server.directory()) { s.ms = Net.knock(s.host, Host.PORT, 3000); boolean ok = s.readReport(); int n = 0; for (Game g : Game.ALL) n += s.hunters(g.key); p.add(Json.of("host", s.host, "ms", s.ms, "report", ok, "hunters", n)); }
                        a = p;
                        break;
                    default: a = null;
                }
            } catch (Sos.Refused e) { a = Json.of("refused", e.getMessage()); }
            catch (Exception e) { a = Json.of("error", e.getClass().getSimpleName()); }
            System.out.println(Json.write(a));
            System.out.flush();
        }
        System.exit(0);
    }
    private static Object flares(Sos sos, List<String> born) {
        List<Object> all = new ArrayList<>();
        for (Sos.Flare f : sos.flares) all.add(f.show());
        List<Object> hunts = new ArrayList<>();
        for (Sos.Flare f : sos.hunts) hunts.add(Json.of("id", f.id, "where", f.where, "hunters", f.hunters, "names", f.names, "size", f.size, "ends", f.ends, "open", f.open()));
        return Json.of("live", sos.live, "flares", all, "hunts", hunts, "news", new ArrayList<>(born));
    }
}
