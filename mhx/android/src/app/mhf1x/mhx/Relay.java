package app.mhf1x.mhx;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.StandardSocketOptions;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.channels.SelectionKey;
import java.nio.channels.Selector;
import java.nio.channels.ServerSocketChannel;
import java.nio.channels.SocketChannel;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * The relay: carries what the hunters' devices send each other during a hunt, on the port behind the server's. Every device only has
 * to reach this phone, so a firewall or a weak way between two others cannot make one hunter stand still for the other. PPSSPP uses it
 * for servers with "Relay server mode". Only guests of the server are served, and only within their hall. Everything runs on one thread.
 *
 * A device opens a connection for each of its data channels, and says first which (24 bytes): u32 kind, its address (6, and 2 empty),
 * u16 port, the other's address and port. 0 and 4 are for packets to anybody: 14 bytes (address, u16 port, u32 size) and the data,
 * with the receiver's address on the way here and the sender's on the way out. 1 waits for others: it is told their address and port.
 * 2 connects to such a one, which then opens a 3. Both get the other's address and port, then u32 size and data go to and fro.
 */
final class Relay {
    private static final int PACKETS = 0, WAITS = 1, CONNECTS = 2, ACCEPTS = 3, PACKETS_TOO = 4, UNKNOWN = -1;
    private static final int FIRST = 24, PACKET_HEAD = 14, STREAM_HEAD = 4, LONGEST_PACKET = 20 * 1024, LONGEST_PIECE = 100 * 1024;
    private static final int MOST = 400, MOST_PER_GUEST = 24, PATIENCE = 5000;
    private static final int LATE = 64 * 1024; // of packets for one who does not keep up: newer ones are dropped, as in the air, or the lag would only grow
    private static final int TOO_MUCH = 512 * 1024;

    /** What the server knows of a player. */
    interface Player { boolean gone(); /** Where he plays, or null. */ Object hall(); }
    interface Finder { /** By the address of the player and of the device, or null. */ Player find(byte[] mac, byte[] ip); }

    private static final class Way {
        SocketChannel channel;
        SelectionKey key;
        byte[] ip, in = new byte[4096], out = new byte[4096], mac, toMac;
        int got, left, kind = UNKNOWN, port, toPort;
        long born = now();
        String name;
        Player who;
        Way other;    // of a connection: null until the other side has accepted
        boolean ends; // the other side has gone: only what waits is still sent
    }

    private final Finder finder;
    private final Selector selector;
    private final List<Way> ways = new ArrayList<>();
    private final Map<String, Way> known = new HashMap<>();
    private final ByteBuffer piece = ByteBuffer.allocate(64 * 1024);
    private volatile Set<String> users = new HashSet<>();
    private volatile boolean over;

    Relay(Finder finder) throws IOException {
        this.finder = finder;
        selector = Selector.open();
        Thread t = new Thread(null, this::run, "relay", 256 * 1024);
        t.setDaemon(true);
        t.setPriority(Thread.MAX_PRIORITY);
        t.start();
    }

    /** Serves whoever comes to this listening channel, until it is closed. */
    void add(ServerSocketChannel listen, Net.Address at) throws IOException {
        listen.configureBlocking(false);
        selector.wakeup();
        listen.register(selector, SelectionKey.OP_ACCEPT, at);
        selector.wakeup();
    }
    void look() { selector.wakeup(); }
    void end() { over = true; selector.wakeup(); }

    /** The addresses of the players who use it now. */
    Set<String> users() { return users; }

    private static long now() { return System.nanoTime() / 1000000L; }

    private void run() {
        long swept = now();
        while (!over) {
            try {
                boolean soon = false;
                for (Way w : ways) soon |= w.kind == UNKNOWN;
                selector.select(soon ? 15 : 200);
                List<SelectionKey> ready = new ArrayList<>(selector.selectedKeys());
                selector.selectedKeys().clear();
                for (SelectionKey k : ready) {
                    if (!k.isValid()) continue;
                    if (k.isAcceptable()) { accept((ServerSocketChannel) k.channel(), (Net.Address) k.attachment()); continue; }
                    Way w = (Way) k.attachment();
                    if (k.isWritable()) flush(w);
                    if (w.channel != null && k.isValid() && k.isReadable()) read(w);
                }
                for (Way w : new ArrayList<>(ways)) if (w.kind == UNKNOWN) know(w);
                if (now() - swept < 1000) continue;
                swept = now();
                Set<String> using = new HashSet<>();
                for (Way w : known.values()) using.add(Net.hex(w.mac));
                users = using;
                for (Way w : new ArrayList<>(ways))
                    if (w.channel != null && (w.kind == UNKNOWN || w.kind == CONNECTS && w.other == null || w.ends ? swept - w.born > PATIENCE : !here(w))) close(w);
            } catch (IOException | RuntimeException e) {
                try { Thread.sleep(5); } catch (InterruptedException x) { break; }
            }
        }
        for (Way w : new ArrayList<>(ways)) close(w);
        try { selector.close(); } catch (IOException e) { /* closed anyway */ }
    }

    private void accept(ServerSocketChannel door, Net.Address at) {
        for (int i = 0; i < 16; i++) {
            SocketChannel c = null;
            try {
                c = door.accept();
                if (c == null) return;
                byte[] ip = ((InetSocketAddress) c.getRemoteAddress()).getAddress().getAddress();
                if (ways.size() >= MOST || ip.length != 4 || !at.near(ip)) { c.close(); continue; }
                c.configureBlocking(false);
                c.setOption(StandardSocketOptions.TCP_NODELAY, true);
                Way w = new Way();
                w.channel = c;
                w.ip = ip;
                w.key = c.register(selector, SelectionKey.OP_READ, w);
                ways.add(w);
            } catch (IOException | RuntimeException e) {
                if (c == null) return;
                try { c.close(); } catch (IOException x) { /* closed anyway */ }
            }
        }
    }

    private static byte[] fit(byte[] b, int size) { return b.length < size ? Arrays.copyOf(b, Math.max(size, b.length * 2)) : b; }

    private void read(Way w) {
        while (w.channel != null) {
            piece.clear();
            int n;
            try { n = w.channel.read(piece); } catch (IOException e) { n = -1; }
            if (n < 0) { close(w); return; }
            if (n == 0) break;
            if (w.kind == WAITS || w.ends) continue;
            if (w.got + n > TOO_MUCH) { close(w); return; }
            w.in = fit(w.in, w.got + n);
            System.arraycopy(piece.array(), 0, w.in, w.got, n);
            w.got += n;
            if (n < piece.capacity()) break;
        }
        take(w);
    }

    private static int u16(byte[] b, int at) { return b[at] & 255 | (b[at + 1] & 255) << 8; }
    private static int i32(byte[] b, int at) { return ByteBuffer.wrap(b).order(ByteOrder.LITTLE_ENDIAN).getInt(at); }
    private static String name(int kind, byte[] mac, int port) { return kind + " " + Net.hex(mac) + " " + port; }
    private static String name(int kind, byte[] mac, int port, byte[] to, int toPort) { return name(kind, mac, port) + " " + Net.hex(to) + " " + toPort; }
    private static byte[] card(byte[] mac, int port) { byte[] b = Arrays.copyOf(mac, 10); b[8] = (byte) port; b[9] = (byte) (port >> 8); return b; }

    /** Is its player still a guest? A player whose connection to the server was renewed is another guest with the same address. */
    private boolean here(Way w) {
        if (!w.who.gone()) return true;
        Player next = finder.find(w.mac, w.ip);
        if (next == null) return false;
        w.who = next;
        return true;
    }
    private boolean together(Way a, Way b) { if (!here(a) || !here(b)) return false; Object hall = a.who.hall(); return hall != null && hall == b.who.hall(); }

    /** What a new connection is for, once it has said so and everybody it needs is there. */
    private void know(Way w) {
        if (w.channel == null || w.kind != UNKNOWN || w.got < FIRST) return;
        int kind = i32(w.in, 0);
        if (kind < PACKETS || kind > PACKETS_TOO) { close(w); return; }
        w.mac = Arrays.copyOfRange(w.in, 4, 10); w.port = u16(w.in, 12); w.toMac = Arrays.copyOfRange(w.in, 14, 20); w.toPort = u16(w.in, 22);
        w.who = finder.find(w.mac, w.ip);
        if (w.who == null) return; // his login may still be on the way
        if (kind == PACKETS_TOO) kind = PACKETS;
        Way other = null;
        if (kind == CONNECTS) {
            other = known.get(name(WAITS, w.toMac, w.toPort));
            if (other == null || !together(w, other)) return;
        }
        if (kind == ACCEPTS) {
            other = known.get(name(CONNECTS, w.toMac, w.toPort, w.mac, w.port));
            if (other == null || other.other != null || !together(w, other)) { close(w); return; }
        }
        String name = kind == PACKETS || kind == WAITS ? name(kind, w.mac, w.port) : name(kind, w.mac, w.port, w.toMac, w.toPort);
        Way old = known.get(name);
        if (old != null) close(old);
        int same = 0;
        for (Way o : known.values()) if (o.who == w.who) same++;
        if (same >= MOST_PER_GUEST) { close(w); return; }
        w.kind = kind; w.name = name; w.born = now();
        known.put(name, w);
        drop(w, FIRST);
        if (kind == CONNECTS) send(other, card(w.mac, w.port));
        if (kind == ACCEPTS) {
            w.other = other; other.other = w;
            send(other, card(w.mac, w.port));
            send(w, card(other.mac, other.port));
            take(other); // what it sent while it waited
        }
        take(w);
    }

    private static void drop(Way w, int n) { w.got -= n; System.arraycopy(w.in, n, w.in, 0, w.got); }

    /** Passes on everything that is complete. */
    private void take(Way w) {
        if (w.kind == WAITS || w.ends) { w.got = 0; return; }
        if (w.kind == UNKNOWN || w.kind != PACKETS && w.other == null) return;
        int at = 0, head = w.kind == PACKETS ? PACKET_HEAD : STREAM_HEAD;
        while (w.channel != null && w.got - at >= head) {
            int size = i32(w.in, at + head - 4);
            if (size < 0 || size > (w.kind == PACKETS ? LONGEST_PACKET : LONGEST_PIECE)) { close(w); return; }
            int all = head + size;
            if (w.got - at < all) break;
            byte[] m = Arrays.copyOfRange(w.in, at, at + all);
            at += all;
            if (w.kind != PACKETS) { send(w.other, m); continue; }
            Way to = known.get(name(PACKETS, Arrays.copyOf(m, 6), u16(m, 8)));
            if (to == null || to.left > LATE || !together(w, to)) continue;
            System.arraycopy(card(w.mac, w.port), 0, m, 0, 10);
            send(to, m);
        }
        if (w.channel != null && at > 0) drop(w, at);
    }

    private void send(Way to, byte[] m) {
        if (to.channel == null || to.ends) return;
        if (to.left + m.length > TOO_MUCH) { close(to); return; }
        to.out = fit(to.out, to.left + m.length);
        System.arraycopy(m, 0, to.out, to.left, m.length);
        to.left += m.length;
        if (to.left == m.length) flush(to);
    }

    private void flush(Way w) {
        int n;
        try { n = w.channel.write(ByteBuffer.wrap(w.out, 0, w.left)); } catch (IOException e) { close(w); return; }
        w.left -= n;
        if (n > 0) System.arraycopy(w.out, n, w.out, 0, w.left);
        if (w.left == 0 && w.ends) { close(w); return; }
        w.key.interestOps(w.left > 0 ? SelectionKey.OP_READ | SelectionKey.OP_WRITE : SelectionKey.OP_READ);
    }

    private void close(Way w) {
        if (w.channel == null) return;
        try { w.channel.close(); } catch (IOException e) { /* closed anyway */ }
        w.channel = null;
        ways.remove(w);
        if (w.name != null && known.get(w.name) == w) known.remove(w.name);
        Way other = w.other;
        if (other == null || other.channel == null) return;
        other.ends = true;
        other.born = now();
        if (other.left == 0) close(other);
    }
}
