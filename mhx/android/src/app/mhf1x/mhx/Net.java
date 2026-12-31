package app.mhf1x.mhx;

import java.io.IOException;
import java.net.Inet4Address;
import java.net.InetSocketAddress;
import java.net.InterfaceAddress;
import java.net.NetworkInterface;
import java.net.Socket;
import java.net.SocketException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

/** The networks of this phone, and the search for servers in them. */
final class Net {
    static final class Address {
        final Inet4Address ip;
        final int prefix;
        final String name;
        Address(Inet4Address ip, int prefix, String name) { this.ip = ip; this.prefix = prefix; this.name = name; }
        @Override public String toString() { return text(ip.getAddress()); }
        boolean near(byte[] other) {
            if (other.length != 4 || prefix < 1) return false;
            int mask = -1 << (32 - Math.min(prefix, 32));
            return (number(ip.getAddress()) & mask) == (number(other) & mask);
        }
    }

    private static int number(byte[] b) { return (b[0] & 255) << 24 | (b[1] & 255) << 16 | (b[2] & 255) << 8 | b[3] & 255; }
    static String text(byte[] b) { return (b[0] & 255) + "." + (b[1] & 255) + "." + (b[2] & 255) + "." + (b[3] & 255); }
    static boolean isPrivate(byte[] b) {
        int a = b[0] & 255, c = b[1] & 255;
        return a == 10 || a == 192 && c == 168 || a == 172 && c >= 16 && c < 32 || a == 169 && c == 254;
    }

    /** Wi-Fi, hotspot, cable. Not the phone's internet and not a VPN: nobody around is in those. */
    static List<Address> all() {
        List<Address> all = new ArrayList<>();
        try {
            for (NetworkInterface n : Collections.list(NetworkInterface.getNetworkInterfaces())) {
                String name = n.getName();
                if (!n.isUp() || n.isLoopback() || name.matches("(rmnet|ccmni|pdp|dummy|clat|v4-|tun|ppp|r_rmnet|ipsec).*")) continue;
                for (InterfaceAddress a : n.getInterfaceAddresses())
                    if (a.getAddress() instanceof Inet4Address && isPrivate(a.getAddress().getAddress()))
                        all.add(new Address((Inet4Address) a.getAddress(), a.getNetworkPrefixLength(), called(name)));
            }
        } catch (SocketException | NullPointerException e) { /* no network at all */ }
        Collections.sort(all, (a, b) -> a.name.compareTo(b.name) * -1); // Wi-Fi, USB, hotspot, cable
        return all;
    }

    private static String called(String name) {
        return name.matches("(ap|swlan|softap|wlan[1-9]).*") ? "Hotspot" : name.startsWith("wlan") ? "Wi-Fi" : name.matches("(rndis|usb|ncm).*") ? "USB" : name.startsWith("bt") ? "Bluetooth" : "Cable";
    }

    /** Everybody around these addresses who takes a connection at the port. */
    static Set<String> search(List<Address> around, int port) {
        Set<String> own = new LinkedHashSet<>(), asks = new LinkedHashSet<>(), found = Collections.synchronizedSet(new LinkedHashSet<>());
        for (Address a : around) own.add(a.toString());
        for (Address a : around) {
            byte[] b = a.ip.getAddress();
            for (int i = 1; i < 255; i++) { b[3] = (byte) i; if (a.near(b) && !own.contains(text(b))) asks.add(text(b)); }
        }
        if (asks.isEmpty()) return found;
        ExecutorService many = Executors.newFixedThreadPool(64);
        for (String ip : asks) many.execute(() -> { if (knock(ip, port, 800) >= 0) found.add(ip); });
        many.shutdown();
        try { many.awaitTermination(12, TimeUnit.SECONDS); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        many.shutdownNow();
        return found;
    }

    static String hex(byte[] b) { StringBuilder s = new StringBuilder(); for (byte x : b) s.append(Character.forDigit(x >> 4 & 15, 16)).append(Character.forDigit(x & 15, 16)); return s.toString(); }

    /** Milliseconds until the connection stood. -1 = nobody there. */
    static int knock(String host, int port, int patience) {
        try (Socket s = new Socket()) {
            InetSocketAddress to = new InetSocketAddress(host, port); // looks the name up first, which does not count
            if (to.isUnresolved()) return -1;
            long from = System.nanoTime();
            s.connect(to, patience);
            return (int) ((System.nanoTime() - from) / 1000000L);
        } catch (IOException | RuntimeException e) { return -1; }
    }
}
