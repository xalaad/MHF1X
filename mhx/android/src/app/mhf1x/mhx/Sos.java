package app.mhf1x.mhx;

import java.io.ByteArrayOutputStream;
import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.net.URI;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import javax.net.ssl.SSLParameters;
import javax.net.ssl.SSLSocket;
import javax.net.ssl.SSLSocketFactory;

/** SOS flares: hunters who want help now, from every public server. The service and its contract are in sos/README.md. */
final class Sos {
    static final String SERVICE = "https://sos.mhf1x.workers.dev";
    private static final int PING = 45000, DEAD = 100000, MOST = 1 << 20;
    private static final SecureRandom DICE = new SecureRandom();

    interface Ear { void changed(); void born(Flare f); }
    static final class Refused extends Exception { final boolean gone; Refused(String text, boolean gone) { super(text); this.gone = gone; } }

    static final class Flare {
        // Only of a quest that is simply there, without a call for help. Its hunters' game reports it
        int hunters, size;
        List<String> names = new ArrayList<>(); // those whose names are known, the host first
        long ends; // 0 before they leave
        static Flare hunt(Object o) {
            Flare f = new Flare();
            f.id = Json.text(o, "id"); f.server = Json.text(o, "server"); f.hall = Json.text(o, "hall"); f.stage = Json.text(o, "stage"); f.rank = f.name = "";
            f.quest = Json.number(Json.get(o, "quest")); f.hunters = Json.number(Json.get(o, "hunters")); f.size = Json.number(Json.get(o, "size"));
            f.ends = Json.get(o, "ends") instanceof Double ? ((Double) Json.get(o, "ends")).longValue() : 0;
            if (f.id.isEmpty() || !Json.text(o, "game").equals("F1") || !Server.isHost(f.server) || f.quest == 0 || f.size < 1 || f.size > 4 || f.hunters < 1 || f.hunters > f.size) return null;
            for (Object n : Json.list(o, "names")) if (n instanceof String && f.names.size() < f.hunters) f.names.add(Server.clean((String) n, 16));
            f.where = placeOf(f.hall);
            return f;
        }
        /** Nobody may enter in the last ten minutes of a quest. */
        boolean open() { return size == 0 || hunters < size && (ends == 0 || ends - System.currentTimeMillis() > 600000); }
        String id, server, hall, rank, stage, name, where;
        int quest, free, coming; // quest 0 = any
        long since;

        /** null = nothing this app can show. */
        static Flare of(Object o) {
            Flare f = new Flare();
            f.id = Json.text(o, "id"); f.server = Json.text(o, "server"); f.hall = Json.text(o, "hall"); f.rank = Json.text(o, "rank"); f.stage = Json.text(o, "stage");
            f.quest = Json.number(Json.get(o, "quest")); f.free = Json.number(Json.get(o, "free")); f.coming = Json.number(Json.get(o, "coming"));
            f.since = Json.get(o, "since") instanceof Double ? ((Double) Json.get(o, "since")).longValue() : 0;
            if (f.id.isEmpty() || !Json.text(o, "game").equals("F1") || !Server.isHost(f.server) || Json.text(o, "name").isEmpty() || f.free < 1 || f.free > 3) return null;
            f.name = Server.clean(Json.text(o, "name"), 16);
            f.where = placeOf(f.hall);
            return f;
        }
        private static String placeOf(String group) { String hall = Game.ALL[0].hall(group); return hall == null ? "A hall" : hall; }
        Object show() { return Json.of("id", id, "server", server, "where", where, "rank", rank, "stage", stage, "name", name, "quest", quest, "free", free, "coming", coming, "since", since, "hunters", hunters, "names", names, "size", size, "ends", ends); }
    }

    private final String service;
    private final Ear ear;
    volatile List<Flare> flares = Collections.emptyList(); // newest first
    volatile List<Flare> hunts = Collections.emptyList(); // quests with hunters, with or without a flare
    volatile boolean live;
    private volatile Socket line;
    private Thread listener;

    Sos(String service, Ear ear) { this.service = service; this.ear = ear; }

    // ---- Hearing of flares

    /** Listens as long as somebody wants to know. */
    synchronized void listen(boolean on) {
        if (on == (listener != null)) return;
        if (!on) { listener = null; hang(); return; }
        Thread t = new Thread(this::stay, "sos");
        t.setDaemon(true);
        listener = t;
        t.start();
    }
    /** The network is another one: do not wait until the old connection is found dead. */
    void again() { Thread t; synchronized (this) { t = listener; } hang(); if (t != null) t.interrupt(); }
    private void hang() { Socket s = line; if (s != null) try { s.close(); } catch (IOException e) { /* it is closed */ } }
    private synchronized boolean wanted() { return Thread.currentThread() == listener; }

    private void stay() {
        int tries = 0;
        while (wanted()) {
            try { hear(); } catch (IOException | RuntimeException e) { /* again soon */ }
            if (!wanted()) break;
            if (live) tries = 0;
            live = false;
            ear.changed();
            long wait = Math.min(60000, 1000L << Math.min(tries++, 6));
            try { Thread.sleep(wait / 2 + (long) (DICE.nextDouble() * wait / 2)); } catch (InterruptedException e) { tries = 0; } // never all players at once
        }
        synchronized (this) { if (listener == null) live = false; }
    }

    private void hear() throws IOException {
        URI at = URI.create(service);
        boolean safe = "https".equals(at.getScheme());
        int port = at.getPort() > 0 ? at.getPort() : safe ? 443 : 80;
        try (Socket plain = new Socket()) {
            line = plain;
            if (!wanted()) return;
            plain.connect(new InetSocketAddress(at.getHost(), port), 10000);
            plain.setSoTimeout(15000);
            Socket s = plain;
            if (safe) {
                SSLSocket t = (SSLSocket) ((SSLSocketFactory) SSLSocketFactory.getDefault()).createSocket(plain, at.getHost(), port, true);
                SSLParameters p = t.getSSLParameters();
                p.setEndpointIdentificationAlgorithm("HTTPS"); // the certificate has to be the one of this host
                t.setSSLParameters(p);
                t.startHandshake();
                s = t;
            }
            byte[] word = new byte[16];
            DICE.nextBytes(word);
            OutputStream out = s.getOutputStream();
            out.write(("GET /v1/live?game=F1 HTTP/1.1\r\nHost: " + at.getHost() + (at.getPort() > 0 ? ":" + port : "") + "\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Version: 13\r\nUser-Agent: MHX\r\nSec-WebSocket-Key: "
                + Base64.getEncoder().encodeToString(word) + "\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
            out.flush();
            DataInputStream in = new DataInputStream(new java.io.BufferedInputStream(s.getInputStream()));
            StringBuilder head = new StringBuilder();
            while (head.indexOf("\r\n\r\n") < 0) { head.append((char) in.readUnsignedByte()); if (head.length() > 8192) throw new IOException("Too much"); }
            if (!head.toString().startsWith("HTTP/1.1 101")) throw new IOException("No live line");
            plain.setSoTimeout(DEAD);
            Thread pings = new Thread(() -> { try { while (true) { Thread.sleep(PING); send(out, 1, "ping".getBytes(StandardCharsets.US_ASCII)); } } catch (InterruptedException | IOException e) { /* the reader notices */ } });
            pings.setDaemon(true);
            pings.start();
            try { read(in, out); } finally { pings.interrupt(); }
        } finally { line = null; }
    }

    private void read(DataInputStream in, OutputStream out) throws IOException {
        ByteArrayOutputStream all = new ByteArrayOutputStream();
        while (wanted()) {
            int a = in.readUnsignedByte(), b = in.readUnsignedByte(), op = a & 15;
            long size = b & 127;
            if (size == 126) size = in.readUnsignedShort(); else if (size == 127) size = in.readLong();
            if ((b & 128) != 0 || size < 0 || size + all.size() > MOST) throw new IOException("Not what a server says");
            byte[] part = new byte[(int) size];
            in.readFully(part);
            if (op == 8) return;
            if (op == 9) { send(out, 10, part); continue; }
            if (op > 2) continue;
            all.write(part);
            if ((a & 128) == 0) continue;
            take(new String(all.toByteArray(), StandardCharsets.UTF_8));
            all.reset();
        }
    }

    /** A short message. Those of a client are covered with four bytes. */
    private static void send(OutputStream out, int op, byte[] text) throws IOException {
        if (text.length > 125) return;
        byte[] all = new byte[6 + text.length], cover = new byte[4];
        DICE.nextBytes(cover);
        all[0] = (byte) (128 | op); all[1] = (byte) (128 | text.length);
        System.arraycopy(cover, 0, all, 2, 4);
        for (int i = 0; i < text.length; i++) all[6 + i] = (byte) (text[i] ^ cover[i & 3]);
        synchronized (out) { out.write(all); out.flush(); }
    }

    synchronized void take(String text) {
        if (text.equals("pong")) return;
        Object note = Json.read(text);
        Flare fresh = null;
        List<Flare> now = new ArrayList<>(), there = new ArrayList<>();
        switch (Json.text(note, "type")) {
            case "all":
                for (Object o : Json.list(note, "calls")) { Flare f = Flare.of(o); if (f != null) now.add(f); }
                for (Object o : Json.list(note, "hunts")) { Flare f = Flare.hunt(o); if (f != null) there.add(f); }
                hunts = there;
                live = true;
                break;
            case "hunt":
            case "hunt-over":
                Flare h = Json.text(note, "type").equals("hunt") ? Flare.hunt(Json.get(note, "hunt")) : null;
                String which = h == null ? Json.text(note, "id") : h.id;
                boolean known = false;
                for (Flare o : hunts) if (!o.id.equals(which)) there.add(o); else if (h != null) { known = true; there.add(h); }
                if (h != null && !known) there.add(0, h);
                hunts = there;
                ear.changed();
                return;
            case "call":
                Flare f = Flare.of(Json.get(note, "call"));
                if (f == null) return;
                boolean had = false;
                for (Flare o : flares) { had |= o.id.equals(f.id); now.add(o.id.equals(f.id) ? f : o); }
                if (!had) now.add(0, f);
                if (!had) fresh = f;
                break;
            case "gone":
                String id = Json.text(note, "id");
                for (Flare o : flares) if (!o.id.equals(id)) now.add(o);
                break;
            default: return;
        }
        flares = now;
        ear.changed();
        if (fresh != null) ear.born(fresh);
    }

    Flare byId(String id) { for (Flare f : flares) if (f.id.equals(id)) return f; for (Flare f : hunts) if (f.id.equals(id)) return f; return null; }

    // ---- Answering. A flare is fired in the game alone: it knows the hall, the quest and the free places

    void come(String id) throws Refused { ask("POST", "/v1/calls/" + id + "/coming", "{}"); }

    private Object ask(String how, String path, String body) throws Refused {
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(service + path).openConnection();
            c.setRequestMethod(how);
            c.setConnectTimeout(8000);
            c.setReadTimeout(8000);
            c.setInstanceFollowRedirects(false);
            c.setRequestProperty("User-Agent", "MHX");
            if (body != null) {
                c.setDoOutput(true);
                c.setRequestProperty("Content-Type", "application/json");
                try (OutputStream out = c.getOutputStream()) { out.write(body.getBytes(StandardCharsets.UTF_8)); }
            }
            int code = c.getResponseCode();
            ByteArrayOutputStream all = new ByteArrayOutputStream();
            try (InputStream in = code < 400 ? c.getInputStream() : c.getErrorStream()) {
                byte[] b = new byte[4096];
                for (int n; in != null && (n = in.read(b)) > 0 && all.size() < 1 << 16;) all.write(b, 0, n);
            }
            Object a = null;
            try { a = Json.read(new String(all.toByteArray(), StandardCharsets.UTF_8)); } catch (RuntimeException e) { /* nothing is said */ }
            if (code == 404) throw new Refused("This flare has gone out.", true);
            if (code >= 400) throw new Refused(Json.text(a, "text").isEmpty() ? "That did not work. Try again soon." : Json.text(a, "text"), false);
            return a;
        } catch (IOException e) { throw new Refused("The SOS service does not answer. Is this phone online?", false); }
        finally { if (c != null) c.disconnect(); }
    }
}
