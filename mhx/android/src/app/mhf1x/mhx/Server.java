package app.mhf1x.mhx;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.EOFException;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Element;
import org.w3c.dom.Node;

/** An ad hoc server: the public ones by what they publish about themselves, those around us by asking them. */
final class Server {
    static final class Hall {
        final String name;          // as players know it, null = private
        final int count;
        final List<String> hunters;
        Hall(String name, int count, List<String> hunters) { this.name = name; this.count = count; this.hunters = hunters; }
    }

    String host = "", name = "", place = "", report = "";
    boolean local, custom;
    int ms = -1;                    // -1 = no answer
    Map<String, List<Hall>> halls = Collections.emptyMap(); // by game

    int hunters(String game) { int n = 0; for (Hall h : halls.getOrDefault(game, Collections.emptyList())) n += h.count; return n; }

    /** The halls for the screen, by game. */
    Map<String, Object> show() {
        Map<String, Object> all = new LinkedHashMap<>();
        for (Map.Entry<String, List<Hall>> e : halls.entrySet()) {
            List<Object> list = new ArrayList<>();
            for (Hall h : e.getValue()) list.add(Json.of("name", h.name, "count", h.count, "hunters", h.hunters));
            all.put(e.getKey(), list);
        }
        return all;
    }

    // ---- The list that PPSSPP uses too

    private static final String LIST = "https://report.ppsspp.org/api/v1/adhoc-servers";
    private static final String[] ALWAYS = { // if the list cannot be had
        "socom.cc|Socom Adhoc Server|France|https://www.socom.cc/status.xml", "psp.mgn.pub|Madness Gaming Network|Alaska USA|https://po.mgn.pub/",
        "eahub.eu|EA Nation Hub|France|https://adhoc.eahub.eu/data.json", "psi-hate.com|Psi-Hate|Minnesota USA|http://psi-hate.com:27315/data.json",
        "jpa36a7.glddns.com|Relay Brasileiro|S\u00e3o Paulo Brazil|http://jpa36a7.glddns.com/data.json", "sayaakanlawan.my.id|SayaAkanLawan!|Indonesia|http://sayaakanlawan.my.id/data.json",
        "adhoc.gamesnexus.ovh|Games Nexus|Milan Italy|https://adhoc.gamesnexus.ovh/data.json" };

    static List<Server> directory() {
        try { List<Server> found = fromList(fetch(LIST)); if (!found.isEmpty()) return found; } catch (Exception e) { /* the ones we know */ }
        List<Server> all = new ArrayList<>();
        for (String line : ALWAYS) { String[] l = line.split("\\|"); all.add(of(l[0], l[1], l[2], l[3])); }
        return all;
    }

    static Server of(String host, String name, String place, String report) { Server s = new Server(); s.host = host; s.name = name; s.place = place; s.report = report; return s; }

    static List<Server> fromList(String text) {
        Map<String, Server> all = new LinkedHashMap<>();
        for (Object s : Json.list(Json.read(text), "servers")) {
            String host = Json.text(s, "host").toLowerCase(java.util.Locale.ROOT), report = "";
            if (Boolean.TRUE.equals(Json.get(s, "hidden")) || !isHost(host) || all.containsKey(host) || all.size() >= 60) continue;
            for (String key : new String[] { "status_xml", "status_data_json_2", "status_data_json" }) if (isWeb(Json.text(s, key))) report = Json.text(s, key);
            all.put(host, of(host, clean(Json.text(s, "name"), 40), Json.text(s, "location").isEmpty() ? "" : clean(Json.text(s, "location"), 30).replace("Unknown", ""), report));
        }
        return new ArrayList<>(all.values());
    }

    static boolean isHost(String host) { return host.length() < 254 && host.matches("[A-Za-z0-9]([A-Za-z0-9\\-]*[A-Za-z0-9])?(\\.[A-Za-z0-9]([A-Za-z0-9\\-]*[A-Za-z0-9])?)+"); }
    private static boolean isWeb(String address) { return address.matches("https?://[^\\s/]+.*"); }

    /** What the server publishes: games, halls and names. Nobody's hall is entered for it. */
    boolean readReport() {
        if (report.isEmpty()) return false;
        try { take(fetch(report)); return true; } catch (Exception e) { return false; } // what was known stays
    }

    void take(String text) throws Exception {
        String start = text.replaceFirst("^[\\ufeff\\s]+", "");
        Map<String, List<Hall>> all = new LinkedHashMap<>();
        if (start.startsWith("<")) {
            if (start.contains("<!DOCTYPE") || start.contains("<!ENTITY")) throw new IOException("Not a report");
            Element root = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(new ByteArrayInputStream(start.replaceFirst("^<\\?xml[^>]*\\?>", "").getBytes(StandardCharsets.UTF_8))).getDocumentElement();
            if (!root.getTagName().equals("prometheus")) throw new IOException("Not a report");
            for (Element g : children(root, "game")) {
                List<Hall> halls = new ArrayList<>();
                for (Element h : children(g, "group")) {
                    List<String> who = new ArrayList<>();
                    for (Element u : children(h, "user")) if (who.size() < 32) who.add(clean(u.getTextContent(), 24));
                    halls.add(new Hall(group(h.getAttribute("name")), Json.number(h.getAttribute("usercount")), who));
                }
                add(all, g.getAttribute("name"), Collections.emptyList(), halls);
            }
        } else {
            Object root = Json.read(start);
            if (!(Json.get(root, "games") instanceof List)) throw new IOException("Not a report");
            for (Object g : Json.list(root, "games")) {
                List<Hall> halls = new ArrayList<>();
                List<String> ids = new ArrayList<>();
                for (Object id : Json.list(g, "game_ids")) if (id instanceof String) ids.add((String) id);
                for (Object h : Json.list(g, "groups")) {
                    List<String> who = new ArrayList<>();
                    for (Object u : Json.list(h, "users")) if (who.size() < 32) who.add(clean(Json.text(u, "name"), 24));
                    halls.add(new Hall(group(Json.text(h, "name")), Json.number(Json.get(h, "usercount")), who));
                }
                add(all, Json.text(g, "name"), ids, halls);
            }
        }
        halls = all;
    }

    private static List<Element> children(Element of, String name) {
        List<Element> all = new ArrayList<>();
        for (Node n = of.getFirstChild(); n != null && all.size() < 500; n = n.getNextSibling()) if (n instanceof Element && ((Element) n).getTagName().equals(name)) all.add((Element) n);
        return all;
    }

    private static void add(Map<String, List<Hall>> all, String name, List<String> ids, List<Hall> halls) {
        List<String> groups = new ArrayList<>();
        for (Hall h : halls) groups.add(h.name);
        Game game = Game.meant(name, ids, groups);
        if (game == null) return;
        List<Hall> now = all.computeIfAbsent(game.key, k -> new ArrayList<>());
        for (Hall h : halls) {
            if (h.count < 1 || now.size() >= 300) continue;
            String hall = game.hall(h.name);
            now.add(new Hall(hall, h.count, hall == null ? Collections.emptyList() : h.hunters));
        }
    }

    static String fetch(String address) throws IOException { return new String(load(address, 3 << 20), StandardCharsets.UTF_8); }

    static byte[] load(String address, int most) throws IOException {
        for (int hops = 0; hops < 4; hops++) {
            if (!isWeb(address)) throw new IOException("Not a web address");
            HttpURLConnection c = (HttpURLConnection) new URL(address).openConnection();
            c.setConnectTimeout(8000);
            c.setReadTimeout(8000);
            c.setInstanceFollowRedirects(false); // Java does not go from http to https by itself
            c.setRequestProperty("User-Agent", "MHX");
            try {
                int code = c.getResponseCode();
                if (code >= 301 && code <= 308 && c.getHeaderField("Location") != null) { address = new URL(new URL(address), c.getHeaderField("Location")).toString(); continue; }
                if (code != 200) throw new IOException("Answer " + code);
                ByteArrayOutputStream all = new ByteArrayOutputStream();
                byte[] b = new byte[16384];
                long end = System.nanoTime() + (most > 4 << 20 ? 90000000000L : 15000000000L);
                try (InputStream in = c.getInputStream()) {
                    for (int n; (n = in.read(b)) > 0;) { all.write(b, 0, n); if (all.size() > most || System.nanoTime() > end) throw new IOException("Too much"); }
                }
                return all.toByteArray();
            } finally { c.disconnect(); }
        }
        throw new IOException("Too many redirects");
    }

    private static String group(String name) { return name.trim().isEmpty() ? "" : clean(name, 12); }
    static String clean(String name, int most) {
        name = name.replaceAll("[\\p{C}\\uFFFD]", "").trim();
        return name.isEmpty() ? "?" : name.length() > most ? name.substring(0, most) : name;
    }

    // ---- A server that publishes nothing: ask it like a game does, and look into each hall for a moment

    private static final String VISITOR = "MHX";
    static boolean isVisitor(String name) { return name.equals(VISITOR) || name.equals("MHF1X"); } // the second is the mod's own screen

    boolean ask(Game game, int port) {
        try (Socket c = new Socket()) {
            c.connect(new InetSocketAddress(host, port), 3000);
            c.setTcpNoDelay(true);
            c.setSoTimeout(2500);
            OutputStream out = c.getOutputStream();
            InputStream in = c.getInputStream();
            byte[] login = new byte[1 + 6 + 128 + 9], mac = new byte[6];
            new Random().nextBytes(mac);
            login[0] = 1;
            System.arraycopy(mac, 0, login, 1, 6);
            login[1] = 2;
            put(login, 7, VISITOR);
            put(login, 135, game.ids.get(0));
            out.write(login);
            out.write(4);
            List<String> groups = new ArrayList<>();
            for (byte[] m; (m = message(in))[0] != 5;) if (m[0] == 4 && groups.size() < 60) groups.add(text(m, 1, 9));
            List<Hall> now = new ArrayList<>();
            for (String group : groups) {
                String hall = game.hall(group);
                if (hall == null || !game.owns(group)) { now.add(new Hall(hall, 1, Collections.emptyList())); continue; }
                byte[] join = new byte[9];
                join[0] = 2;
                put(join, 1, group);
                out.write(join);
                List<String> who = new ArrayList<>();
                for (byte[] m; (m = message(in))[0] != 6;) if (m[0] == 2 && !isVisitor(clean(text(m, 1, 129), 24))) who.add(clean(text(m, 1, 129), 24));
                out.write(3);
                if (!who.isEmpty()) now.add(new Hall(hall, who.size(), who));
            }
            Map<String, List<Hall>> all = new LinkedHashMap<>(halls);
            all.put(game.key, now);
            halls = all;
            return true;
        } catch (IOException | RuntimeException e) { return false; }
    }

    private static void put(byte[] into, int at, String text) { byte[] b = text.getBytes(StandardCharsets.US_ASCII); System.arraycopy(b, 0, into, at, b.length); }
    private static String text(byte[] m, int from, int to) { int end = from; while (end < to && m[end] != 0) end++; return new String(m, from, end - from, StandardCharsets.UTF_8); }

    private static byte[] message(InputStream in) throws IOException {
        int op = in.read();
        int size = op < 0 || op > 7 ? 0 : new int[] { 0, 1, 139, 5, 15, 1, 7, 193 }[op];
        if (size == 0) throw new EOFException();
        byte[] m = new byte[size];
        m[0] = (byte) op;
        for (int at = 1, n; at < size; at += n) if ((n = in.read(m, at, size - at)) <= 0) throw new EOFException();
        return m;
    }
}
