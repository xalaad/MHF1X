package app.mhf1x.mhx;

import java.util.Arrays;
import java.util.List;
import java.util.regex.Pattern;

/** The Monster Hunter games of the PSP: their codes in every region and their halls. */
final class Game {
    final String key, name, title;
    final List<String> ids;     // USA, Europe, Japan. The first one is how servers call them all
    final List<String> names;   // what servers without codes call it
    final List<String> halls;   // how the names of its halls begin

    private Game(String key, String name, String title, String ids, String names, String... halls) {
        this.key = key; this.name = name; this.title = title;
        this.ids = Arrays.asList(ids.split(" ")); this.names = Arrays.asList(names.split("\\|")); this.halls = Arrays.asList(halls);
    }

    static final Game[] ALL = {
        new Game("F1", "Freedom", "Monster Hunter Freedom", "ULUS10084 ULES00318 ULJM05066", "Monster Hunter|Monster Hunter Portable", "MHPSP", "MHF1X"),
        new Game("F2", "Freedom 2", "Monster Hunter Freedom 2", "ULUS10266 ULES00851 ULJM05156", "Monster Hunter 2|Monster Hunter Portable 2nd"),
        new Game("FU", "Freedom Unite", "Monster Hunter Freedom Unite", "ULUS10391 ULES01213 ULJM05500", "Monster Hunter 2G|Monster Hunter Portable 2nd G", "MHP2Q"),
        new Game("P3", "Portable 3rd", "Monster Hunter Portable 3rd", "ULJM05800 NPJH55800", "Monster Hunter 3", "MHP3Q", "MHP3A"),
    };
    private static final List<String> WORLDS = Arrays.asList("MHPSP0", "MHF1X2", "MHF1X3", "MHF1X4");
    private static final String[] WORLD_NAMES = { "Public", "Low Rank", "High Rank", "Events" };
    private static final Pattern PRIVATE = Pattern.compile("Z[A-Z]{5}0[0-9]");

    static Game byId(String id) { for (Game g : ALL) if (g.ids.contains(id)) return g; return null; }
    static Game byKey(String key) { for (Game g : ALL) if (g.key.equals(key)) return g; return null; }

    /** The game a server means, from its codes, or else from the names of the halls, or else from its own name. */
    static Game meant(String name, List<String> ids, List<String> groups) {
        for (String id : ids) if (byId(id) != null) return byId(id);
        for (Game g : ALL) for (String group : groups) if (g.owns(group)) return g;
        if (byId(name) != null) return byId(name);
        for (Game g : ALL) {
            if (g.title.equalsIgnoreCase(name)) return g;
            for (String n : g.names) if (n.equalsIgnoreCase(name)) return g;
        }
        return null;
    }

    boolean owns(String group) { for (String b : halls) if (group.startsWith(b)) return true; return false; }

    /** The hall as players know it. null = a private one, whose code is nobody's business. */
    String hall(String group) {
        if (group.isEmpty() || group.equals("Groupless")) return "Not in a hall";
        if (key.equals("F1")) {
            int world = group.length() == 8 ? WORLDS.indexOf(group.substring(0, 6)) : -1;
            if (world >= 0 && group.substring(6).matches("0[0-9]")) return WORLD_NAMES[world] + ", Hall " + (char) ('A' + group.charAt(7) - '0');
            if (PRIVATE.matcher(group).matches()) return null;
        }
        if (owns(group) && group.matches(".*[0-9]{3}")) return "Hall " + (Integer.parseInt(group.substring(group.length() - 3)) + 1);
        return "Room " + group;
    }
}
