package app.mhf1x.mhx;

import java.io.IOException;
import java.io.InputStream;
import java.net.Inet4Address;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.net.SocketTimeoutException;
import java.nio.channels.ServerSocketChannel;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.BlockingQueue;

/**
 * The ad hoc server of this phone for its own networks: who is in which hall. What the hunters send each other goes through Relay.
 * It listens only at the addresses it is given, takes only devices of the same network, and checks everything they send.
 */
final class Host {
    static final int PORT = 27312;
    private static final int MOST = 32, MOST_PER_DEVICE = 6, LOGIN_TIME = 5000, SILENT_TIME = 30000, MOST_PER_SECOND = 60;
    private static final int NAME = 128, CHAT = 64;
    private static final int[] SIZES = { 1, 0, 9, 1, 1, 0, 0, 1 + CHAT }; // of what a guest sends after the login: ping, join, leave, list, chat
    private static final byte[] END = {};

    static final class Person {
        String name, ip, hall;
        Game game; // null = another one than Monster Hunter
        boolean direct; // does not use the relay, so nobody can hunt with him
    }

    private static final class Guest implements Relay.Player {
        Socket socket;
        Net.Address at; // the own address it came to
        byte[] ip, mac, name;
        byte[] alias; // goes instead of ip in this hall, see known
        String game, title;
        volatile Group group;
        volatile boolean gone;
        long since; // in the hall
        @Override public boolean gone() { return gone; }
        @Override public Object hall() { return group; }
        // What waits to be sent. Whoever does not read it is dropped, instead of holding up the others
        final BlockingQueue<byte[]> out = new ArrayBlockingQueue<>(400);
    }

    private static final class Group {
        String game, name;
        byte[] bssid = new byte[6];
        final List<Guest> guests = new ArrayList<>();
        /** Who had an address first. A game is told only the address of somebody who leaves, and takes the first hunter it finds with it:
         * with two behind one address the wrong one goes, whom nobody sees any more, and a ghost stays. So the second gets another one.
         * The relay does not need the true address. */
        final java.util.Map<String, byte[]> known = new java.util.HashMap<>();
    }
    private int aliases;

    private final int port;
    private final Runnable changed;
    private final List<Guest> guests = new ArrayList<>();
    private final List<Group> groups = new ArrayList<>();
    private final Map<String, ServerSocket> open = new LinkedHashMap<>();
    private final Map<String, ServerSocketChannel> relays = new LinkedHashMap<>();
    private Relay relay;
    private String problem = "";

    Host(int port, Runnable changed) { this.port = port; this.changed = changed; }

    synchronized List<String> open() { return new ArrayList<>(open.keySet()); }
    synchronized String problem() { return problem; }

    /** Listens at exactly these addresses. Guests at the others stay. */
    synchronized void use(List<Net.Address> addresses) {
        Map<String, Net.Address> wanted = new LinkedHashMap<>();
        for (Net.Address a : addresses) wanted.put(a.toString(), a);
        for (String gone : open()) {
            if (wanted.containsKey(gone)) continue;
            close(open.remove(gone));
            close(relays.remove(gone));
            if (relay != null) relay.look();
            for (Guest g : new ArrayList<>(guests)) if (g.at.toString().equals(gone)) drop(g);
        }
        problem = "";
        for (Net.Address at : wanted.values()) {
            if (open.containsKey(at.toString())) continue;
            ServerSocket next = null;
            ServerSocketChannel hunts = null;
            try {
                next = new ServerSocket();
                next.setReuseAddress(true);
                next.bind(new InetSocketAddress(at.ip, port), 8);
                hunts = ServerSocketChannel.open();
                hunts.socket().setReuseAddress(true);
                for (int tries = 0;; tries++) // one that was just closed is free only when the relay has seen it
                    try { hunts.socket().bind(new InetSocketAddress(at.ip, port + 1), 16); break; }
                    catch (IOException e) { if (tries == 10) throw e; try { wait(50); } catch (InterruptedException x) { throw e; } }
                if (relay == null) relay = new Relay(this::find);
                relay.add(hunts, at);
            } catch (IOException e) {
                close(next);
                close(hunts);
                problem = "Another server runs on this phone, most likely PPSSPP's own. Close PPSSPP, and this one starts.";
                continue;
            }
            open.put(at.toString(), next);
            relays.put(at.toString(), hunts);
            ServerSocket from = next;
            start("accept", () -> accept(from, at));
        }
        if (open.isEmpty() && relay != null) { relay.end(); relay = null; }
    }

    private synchronized Relay.Player find(byte[] mac, byte[] ip) {
        for (int i = guests.size() - 1; i >= 0; i--) if (Arrays.equals(guests.get(i).mac, mac) && Arrays.equals(guests.get(i).ip, ip)) return guests.get(i);
        return null;
    }

    private static void start(String name, Runnable what) { Thread t = new Thread(null, what, name, 256 * 1024); t.setDaemon(true); t.start(); }
    private static void close(java.io.Closeable c) { if (c != null) try { c.close(); } catch (IOException e) { /* closed anyway */ } }

    private void accept(ServerSocket from, Net.Address at) {
        while (true) {
            Socket socket;
            try { socket = from.accept(); }
            catch (IOException e) {
                synchronized (this) { if (!open.containsValue(from)) return; }
                try { Thread.sleep(50); } catch (InterruptedException x) { return; }
                continue;
            }
            Guest guest = new Guest();
            guest.socket = socket;
            guest.at = at;
            guest.ip = socket.getInetAddress().getAddress();
            synchronized (this) {
                int same = 0;
                for (Guest g : guests) if (Arrays.equals(g.ip, guest.ip)) same++;
                if (!open.containsValue(from) || guests.size() >= MOST || same >= MOST_PER_DEVICE || !(socket.getInetAddress() instanceof Inet4Address) || !at.near(guest.ip)) { close(socket); continue; }
                guests.add(guest);
            }
            start("send", () -> speak(guest));
            start("listen", () -> listen(guest));
        }
    }

    private void speak(Guest guest) {
        try {
            guest.socket.setTcpNoDelay(true);
            for (byte[] m; (m = guest.out.take()) != END;) guest.socket.getOutputStream().write(m);
        } catch (IOException | InterruptedException e) { /* its other thread takes it out */ }
        close(guest.socket);
    }

    private void listen(Guest guest) {
        try {
            byte[] login = new byte[1 + 6 + NAME + 9];
            if (!fill(guest.socket, login, 0, LOGIN_TIME) || login[0] != 1 || !login(guest, login)) return;
            changed.run();
            long second = System.nanoTime();
            int messages = 0;
            byte[] op = new byte[1];
            while (fill(guest.socket, op, 0, SILENT_TIME)) {
                if (op[0] < 0 || op[0] >= SIZES.length || SIZES[op[0]] == 0) return;
                byte[] m = new byte[SIZES[op[0]]];
                m[0] = op[0];
                if (!fill(guest.socket, m, 1, LOGIN_TIME)) return;
                if (System.nanoTime() - second >= 1000000000L) { second = System.nanoTime(); messages = 0; }
                if (++messages > MOST_PER_SECOND) return;
                synchronized (this) { if (!take(guest, m)) return; }
                if (m[0] == 2 || m[0] == 3) changed.run();
            }
        } catch (IOException e) { /* gone */ }
        finally {
            synchronized (this) { drop(guest); }
            changed.run();
        }
    }

    /** Reads until the message is full. false = gone, or it took too long. */
    private static boolean fill(Socket socket, byte[] into, int at, int patience) throws IOException {
        long end = System.nanoTime() + patience * 1000000L;
        InputStream in = socket.getInputStream();
        while (at < into.length) {
            long left = (end - System.nanoTime()) / 1000000L;
            if (left <= 0) return false;
            socket.setSoTimeout((int) left);
            int n;
            try { n = in.read(into, at, into.length - at); } catch (SocketTimeoutException e) { return false; }
            if (n <= 0) return false;
            at += n;
        }
        return true;
    }

    private static int zero(byte[] b, int from, int to) { for (int i = from; i < to; i++) if (b[i] == 0) return i; return -1; }
    private static boolean all(byte[] b, int v) { for (byte x : b) if (x != (byte) v) return false; return true; }
    private static byte[] join(byte[]... parts) {
        int size = 0, at = 0;
        for (byte[] p : parts) size += p.length;
        byte[] all = new byte[size];
        for (byte[] p : parts) { System.arraycopy(p, 0, all, at, p.length); at += p.length; }
        return all;
    }

    private boolean login(Guest guest, byte[] m) {
        byte[] mac = Arrays.copyOfRange(m, 1, 7);
        String game = new String(m, 1 + 6 + NAME, 9, StandardCharsets.US_ASCII);
        int end = zero(m, 7, 7 + NAME), size = end < 0 ? NAME - 1 : end - 7;
        if (size == 0 || all(mac, 0) || all(mac, 255) || !game.matches("[A-Z0-9]{9}")) return false;
        synchronized (this) {
            // The same device again: its old connection is dead, and would later tell everybody that the new one left
            for (Guest old : new ArrayList<>(guests)) if (old != guest && old.mac != null && Arrays.equals(old.mac, mac) && Arrays.equals(old.ip, guest.ip)) drop(old);
            guest.mac = mac;
            guest.name = Arrays.copyOf(Arrays.copyOfRange(m, 7, 7 + size), NAME); // without what may stand behind its end
            guest.title = Server.clean(new String(guest.name, 0, size, StandardCharsets.UTF_8), 24);
            Game known = Game.byId(game);
            guest.game = known == null ? game : known.ids.get(0); // all regions of a game play together
        }
        return true;
    }

    private boolean take(Guest guest, byte[] m) {
        if (!guests.contains(guest)) return false;
        switch (m[0]) {
            case 0: return true;
            case 2: return guest.group == null && enter(guest, m);
            case 3:
                if (guest.group == null) return false;
                leave(guest);
                return true;
            case 4:
                if (guest.group != null) return false;
                for (Group g : groups) if (g.game.equals(guest.game)) send(guest, join(new byte[] { 4 }, Arrays.copyOf(g.name.getBytes(StandardCharsets.US_ASCII), 8), g.bssid));
                send(guest, new byte[] { 5 });
                return true;
            default:
                if (guest.group == null) return false;
                m[CHAT] = 0;
                byte[] chat = new byte[1 + CHAT + NAME];
                System.arraycopy(m, 0, chat, 0, zero(m, 1, m.length));
                System.arraycopy(guest.name, 0, chat, 1 + CHAT, NAME);
                for (Guest o : guest.group.guests) if (o != guest) send(o, chat);
                return true;
        }
    }

    private boolean here(byte[] ip) { for (String s : open.keySet()) if (s.equals(Net.text(ip))) return true; return false; }
    /** Where the other one finds this guest. Somebody on this very phone has another address in every network. */
    private byte[] way(Guest to, Guest guest) { return guest.alias != null ? guest.alias : here(guest.ip) && !here(to.ip) ? to.at.ip.getAddress() : guest.ip; }
    private byte[] card(Guest to, Guest g) { return join(new byte[] { 2 }, g.name, g.mac, way(to, g)); }

    private boolean enter(Guest guest, byte[] m) {
        int end = zero(m, 1, 9);
        String name = new String(m, 1, (end < 0 ? 9 : end) - 1, StandardCharsets.ISO_8859_1);
        if (!name.matches("[A-Za-z0-9]{0,8}")) return false;
        Group group = null;
        for (Group g : groups) if (g.game.equals(guest.game) && g.name.equals(name)) group = g;
        if (group == null) {
            group = new Group();
            group.game = guest.game;
            group.name = name;
            new SecureRandom().nextBytes(group.bssid);
            group.bssid[0] = (byte) (group.bssid[0] & 0xFC | 2);
            groups.add(group);
        }
        byte[] first = group.known.get(Net.text(guest.ip));
        guest.alias = null;
        if (first == null) group.known.put(Net.text(guest.ip), guest.mac);
        else if (!Arrays.equals(first, guest.mac)) {
            aliases = (aliases + 1) % 65000;
            guest.alias = new byte[] { 10, (byte) 213, (byte) (aliases / 250), (byte) (aliases % 250 + 1) };
        }
        for (Guest other : group.guests) {
            send(other, card(other, guest));
            send(guest, card(guest, other));
        }
        group.guests.add(guest);
        guest.group = group;
        guest.since = System.nanoTime();
        send(guest, join(new byte[] { 6 }, group.bssid)); // after everybody who is there
        return true;
    }

    private void leave(Guest guest) {
        Group group = guest.group;
        if (group == null) return;
        guest.group = null;
        group.guests.remove(guest);
        if (group.guests.isEmpty()) groups.remove(group);
        for (Guest other : group.guests) send(other, join(new byte[] { 3 }, way(other, guest)));
    }

    private void send(Guest to, byte[] m) { if (!to.out.offer(m)) close(to.socket); }

    private void drop(Guest guest) {
        if (!guests.remove(guest)) return;
        guest.gone = true;
        leave(guest);
        guest.out.clear();
        guest.out.offer(END);
        close(guest.socket);
    }

    /** Who is here. */
    synchronized List<Person> people() {
        List<Person> all = new ArrayList<>();
        for (Guest g : guests) {
            if (g.title == null || Server.isVisitor(g.title)) continue;
            Person p = new Person();
            p.name = g.title;
            p.ip = Net.text(g.ip);
            p.game = Game.byId(g.game);
            String hall = p.game == null || g.group == null ? null : p.game.hall(g.group.name);
            p.hall = p.game == null ? "Another game" : g.group == null ? "Choosing a hall" : hall == null ? "Private hall" : hall;
            p.direct = g.group != null && relay != null && System.nanoTime() - g.since > 15000000000L && !relay.users().contains(Net.hex(g.mac));
            all.add(p);
        }
        return all;
    }
}
