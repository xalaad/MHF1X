package app.mhf1x.mhx;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** PPSSPP's settings as a text. Only what is asked for changes, everything else stays as it was. */
final class Ini {
    static boolean isName(String name) { return name.matches("[A-Za-z0-9_\\-]{3,16}"); }

    private static boolean isKey(String line, String key) { return line.startsWith(key) && line.substring(key.length()).trim().startsWith("="); }

    static String value(String text, String section, String key) {
        String now = "";
        for (String raw : text.split("\n")) {
            String line = raw.trim();
            if (line.startsWith("[") && line.endsWith("]")) now = line.substring(1, line.length() - 1);
            else if (now.equals(section) && isKey(line, key)) return line.substring(line.indexOf('=') + 1).trim();
        }
        return null;
    }

    static String with(String text, String section, String key, String value) {
        String end = text.contains("\r\n") ? "\r\n" : "\n";
        List<String> lines = new ArrayList<>(Arrays.asList(text.split(end, -1)));
        int at = -1;
        for (int i = 0; i < lines.size() && at < 0; i++) if (lines.get(i).replace("\ufeff", "").trim().equals("[" + section + "]")) at = i;
        if (at < 0) {
            while (!lines.isEmpty() && lines.get(lines.size() - 1).isEmpty()) lines.remove(lines.size() - 1);
            lines.addAll(Arrays.asList("[" + section + "]", key + " = " + value, ""));
            return String.join(end, lines);
        }
        for (int i = at + 1; i < lines.size() && !lines.get(i).trim().startsWith("["); i++)
            if (isKey(lines.get(i).trim(), key)) { lines.set(i, key + " = " + value); return String.join(end, lines); }
        lines.add(at + 1, key + " = " + value);
        return String.join(end, lines);
    }

    private static List<String> list(String text, String key) {
        List<String> all = new ArrayList<>();
        String v = value(text, "Network", key);
        for (String s : (v == null ? "" : v).split(",")) if (!s.trim().isEmpty()) all.add(s.trim());
        return all;
    }

    /**
     * The hunter's name and the server. Near = in the own network, where everybody plays directly: with a relay on one side only,
     * hunters meet in the hall and cannot hunt together. The lists are only in the general settings, not in those of one game.
     */
    static String with(String text, String name, String server, boolean near, boolean general) {
        text = with(text, "SystemParam", "NickName", name);
        text = with(text, "Network", "EnableWlan", "True");
        text = with(text, "Network", "EnableAdhocServer", "False"); // the server is this app, or another one
        text = with(text, "Network", "proAdhocServer", server);
        if (!near) return text;
        if ("1".equals(value(text, "Network", "AdhocServerRelayMode"))) text = with(text, "Network", "AdhocServerRelayMode", "0"); // always -> by the lists
        List<String> relay = list(text, "RelayAdhocServerList"), direct = list(text, "proAdhocServerList");
        if (!general || !relay.remove(server)) return text;
        while (relay.remove(server)) { }
        text = with(text, "Network", "RelayAdhocServerList", String.join(",", relay));
        if (!direct.contains(server)) direct.add(0, server);
        return with(text, "Network", "proAdhocServerList", String.join(",", direct));
    }
}
