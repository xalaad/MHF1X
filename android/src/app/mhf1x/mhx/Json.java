package app.mhf1x.mhx;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Reads and writes JSON as Map, List, String, Double, Boolean and null. What comes from elsewhere may be anything. */
final class Json {
    private static final int DEEPEST = 20;
    private final String s;
    private int at;

    private Json(String s) { this.s = s; }

    static Object read(String text) {
        Json j = new Json(text);
        Object v = j.value(0);
        j.space();
        if (j.at != text.length()) throw j.bad();
        return v;
    }

    private IllegalArgumentException bad() { return new IllegalArgumentException("Not JSON at " + at); }
    private void space() { while (at < s.length() && " \t\r\n\ufeff".indexOf(s.charAt(at)) >= 0) at++; }
    private char next() { if (at >= s.length()) throw bad(); return s.charAt(at++); }
    private boolean take(char c) { space(); if (at < s.length() && s.charAt(at) == c) { at++; return true; } return false; }

    private Object value(int deep) {
        if (deep > DEEPEST) throw bad();
        space();
        if (at >= s.length()) throw bad();
        char c = s.charAt(at);
        if (c == '"') return string();
        if (c == '{') {
            at++;
            Map<String, Object> m = new LinkedHashMap<>();
            if (take('}')) return m;
            do { space(); String key = string(); if (!take(':')) throw bad(); m.put(key, value(deep + 1)); } while (take(','));
            if (!take('}')) throw bad();
            return m;
        }
        if (c == '[') {
            at++;
            List<Object> l = new ArrayList<>();
            if (take(']')) return l;
            do l.add(value(deep + 1)); while (take(','));
            if (!take(']')) throw bad();
            return l;
        }
        for (String word : new String[] { "true", "false", "null" })
            if (s.startsWith(word, at)) { at += word.length(); return word.equals("null") ? null : (Object) word.equals("true"); }
        int from = at;
        while (at < s.length() && "+-0123456789.eE".indexOf(s.charAt(at)) >= 0) at++;
        try { return Double.valueOf(s.substring(from, at)); } catch (NumberFormatException e) { throw bad(); }
    }

    private String string() {
        if (next() != '"') throw bad();
        StringBuilder b = new StringBuilder();
        for (char c; (c = next()) != '"';) {
            if (c != '\\') { b.append(c); continue; }
            c = next();
            int plain = "nrtbf".indexOf(c);
            if (c == 'u') {
                if (at + 4 > s.length()) throw bad();
                try { b.append((char) Integer.parseInt(s.substring(at, at + 4), 16)); } catch (NumberFormatException e) { throw bad(); }
                at += 4;
            } else b.append(plain < 0 ? c : "\n\r\t\b\f".charAt(plain));
        }
        return b.toString();
    }

    static String write(Object v) { StringBuilder b = new StringBuilder(); write(v, b); return b.toString(); }

    private static void write(Object v, StringBuilder b) {
        if (v == null || v instanceof Boolean || v instanceof Integer || v instanceof Long) b.append(v);
        else if (v instanceof Double) { double d = (Double) v; b.append(d == Math.rint(d) && Math.abs(d) < 1e15 ? String.valueOf((long) d) : String.valueOf(d)); }
        else if (v instanceof Map) {
            char c = '{';
            for (Map.Entry<?, ?> e : ((Map<?, ?>) v).entrySet()) { b.append(c); write(e.getKey().toString(), b); b.append(':'); write(e.getValue(), b); c = ','; }
            b.append(c == '{' ? "{}" : "}");
        } else if (v instanceof Iterable) {
            char c = '[';
            for (Object o : (Iterable<?>) v) { b.append(c); write(o, b); c = ','; }
            b.append(c == '[' ? "[]" : "]");
        } else {
            b.append('"');
            String t = v.toString();
            for (int i = 0; i < t.length(); i++) {
                char c = t.charAt(i);
                if (c == '"' || c == '\\') b.append('\\').append(c);
                else if (c < 32 || c == '<' || c == '\u2028' || c == '\u2029') b.append(String.format("\\u%04x", (int) c));
                else b.append(c);
            }
            b.append('"');
        }
    }

    /** {"a": 1, "b": 2} from "a", 1, "b", 2. */
    static Map<String, Object> of(Object... pairs) {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i < pairs.length; i += 2) m.put((String) pairs[i], pairs[i + 1]);
        return m;
    }

    static Object get(Object from, String key) { return from instanceof Map ? ((Map<?, ?>) from).get(key) : null; }
    static String text(Object from, String key) { Object v = get(from, key); return v instanceof String ? (String) v : ""; }
    static List<?> list(Object from, String key) { Object v = get(from, key); return v instanceof List ? (List<?>) v : new ArrayList<>(); }
    static int number(Object v) {
        try { double d = v instanceof Double ? (Double) v : Double.parseDouble(String.valueOf(v)); return d > 0 && d < 100000 ? (int) d : 0; } catch (NumberFormatException e) { return 0; }
    }
}
