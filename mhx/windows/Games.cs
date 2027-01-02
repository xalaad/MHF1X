// The Monster Hunter games of the PSP: their codes in every region, their halls, and which one an ISO holds.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace Mhx
{
    class Game
    {
        public string Key, Name, Short;
        public string[] Ids;            // USA, Europe, Japan. The first one is how servers call them all
        public string[] Names;          // what servers without codes call it
        public string[] Halls;          // how the names of its halls begin

        public static readonly Game[] All = {
            new Game { Key = "F1", Name = "Monster Hunter Freedom", Short = "Freedom", Ids = new[] { "ULUS10084", "ULES00318", "ULJM05066" }, Names = new[] { "Monster Hunter", "Monster Hunter Portable" }, Halls = new[] { "MHPSP", "MHF1X" } },
            new Game { Key = "F2", Name = "Monster Hunter Freedom 2", Short = "Freedom 2", Ids = new[] { "ULUS10266", "ULES00851", "ULJM05156" }, Names = new[] { "Monster Hunter 2", "Monster Hunter Portable 2nd" }, Halls = new string[0] },
            new Game { Key = "FU", Name = "Monster Hunter Freedom Unite", Short = "Freedom Unite", Ids = new[] { "ULUS10391", "ULES01213", "ULJM05500" }, Names = new[] { "Monster Hunter 2G", "Monster Hunter Portable 2nd G" }, Halls = new[] { "MHP2Q" } },
            new Game { Key = "P3", Name = "Monster Hunter Portable 3rd", Short = "Portable 3rd", Ids = new[] { "ULJM05800", "NPJH55800" }, Names = new[] { "Monster Hunter 3" }, Halls = new[] { "MHP3Q", "MHP3A" } },
        };
        static readonly string[] Worlds = { "MHPSP0", "Public", "MHF1X2", "Low Rank", "MHF1X3", "High Rank", "MHF1X4", "Events" };

        public static Game ById(string id) { return All.FirstOrDefault(g => g.Ids.Contains(id)); }
        public static Game ByKey(string key) { return All.FirstOrDefault(g => g.Key == key); }

        /// The game a server means, from its codes, or else from the names of the halls, or else from its own name.
        public static Game Meant(string name, IEnumerable<string> ids, IEnumerable<string> halls)
        {
            return ids.Select(ById).FirstOrDefault(g => g != null)
                ?? All.FirstOrDefault(g => halls.Any(h => g.Halls.Any(b => h.StartsWith(b, StringComparison.Ordinal))))
                ?? ById(name) ?? All.FirstOrDefault(g => g.Name.Equals(name, StringComparison.OrdinalIgnoreCase) || g.Names.Contains(name, StringComparer.OrdinalIgnoreCase));
        }

        /// The hall as players know it. null = a private one, whose code is nobody's business.
        public string Hall(string group)
        {
            if (group == "" || group == "Groupless") return "Not in a hall";
            int number;
            if (Key == "F1" && group.Length == 8 && int.TryParse(group.Substring(6), out number) && number >= 0 && number < 10)
            {
                int world = Array.IndexOf(Worlds, group.Substring(0, 6));
                if (world >= 0) return Worlds[world + 1] + ", Hall " + (char)('A' + number);
            }
            if (Key == "F1" && Regex.IsMatch(group, "^Z[A-Z]{5}0[0-9]$")) return null;
            if (Halls.Any(b => group.StartsWith(b, StringComparison.Ordinal)) && Regex.IsMatch(group, "[0-9]{3}$")) return "Hall " + (int.Parse(group.Substring(group.Length - 3)) + 1);
            return "Room " + group;
        }
    }

    /// An ISO on this PC.
    class Copy
    {
        public string File, Id, Title, Mod;
        public bool Made;                   // it is the game with the mod, by what is in it and not by its name
        public bool? Original;              // of Patch.Fits: the one ISO the mod is made from
        public byte[] Settings;             // those chosen when it was patched, and their stamp. null = none
        public Game Game;
        static readonly Dictionary<string, Copy> Known = new Dictionary<string, Copy>();

        public string Region { get { return Id == "" ? "" : Id.StartsWith("ULUS") ? "USA" : Id.StartsWith("ULES") ? "Europe" : "Japan"; } }

        /// null = not one of the games.
        public static Copy Read(string file)
        {
            var stamp = file + "|" + System.IO.File.GetLastWriteTimeUtc(file).Ticks;
            lock (Known)
            {
                Copy copy;
                if (Known.TryGetValue(stamp, out copy)) return copy;
                try { copy = Look(file); } catch (Exception) { copy = null; } // not an ISO, or one that is being written
                return Known[stamp] = copy;
            }
        }

        static Copy Look(string file)
        {
            var id = file.EndsWith(".chd", StringComparison.OrdinalIgnoreCase) ? "" : DiscId(file);
            var game = Game.ById(id);
            var name = Path.GetFileNameWithoutExtension(file);
            if (game == null && id == "")
            {   // a packed one that cannot be looked into: by its name
                var flat = Regex.Replace(name.ToLowerInvariant(), "[^a-z0-9]", "");
                game = Regex.IsMatch(flat, "freedomunite|2ndg|mhfu|mhp2g") ? Game.ByKey("FU") : Regex.IsMatch(flat, "portable3|3rd|mhp3") ? Game.ByKey("P3")
                    : Regex.IsMatch(flat, "freedom2|portable2|mhf2") ? Game.ByKey("F2") : Regex.IsMatch(flat, "monsterhunterfreedom|mhf1") ? Game.ByKey("F1") : null;
            }
            if (game == null) return null;
            var mod = Regex.Match(name, @"MHF1X(?:[_ ]?v?([0-9]+(?:\.[0-9]+)+))?", RegexOptions.IgnoreCase);
            var inside = "";
            byte[] settings = null;
            if (id == "ULUS10084")
            {   // the program of the original is encrypted, and the mod's says its version
                var program = Inside(file, "PSP_GAME/SYSDIR/EBOOT.BIN");
                if (program != null && program.Length > 4 && program[1] == 'E')
                {
                    var text = Encoding.ASCII.GetString(program);
                    inside = Regex.Match(text, @"MHF1X \d+(?:\.\d+)+").Value;
                    settings = Options.Chosen(program, text.IndexOf(Options.Sign, StringComparison.Ordinal));
                }
            }
            return new Copy { File = file, Id = id, Game = game, Title = game.Name, Settings = settings, Made = inside != "", Mod = inside != "" ? inside : game.Key == "F1" && mod.Success ? ("MHF1X " + mod.Groups[1].Value).Trim() : "" };
        }

        /// The first characters of UMD_DATA.BIN, which every PSP disc has beside its folders.
        static string DiscId(string file)
        {
            var found = Inside(file, "UMD_DATA.BIN");
            return found == null ? "" : Encoding.ASCII.GetString(found, 0, Math.Min(10, found.Length)).Replace("-", "").Trim();
        }

        /// The game's own pictures, read from the person's disc: ICON0.PNG (144 x 80) or PIC1.PNG (480 x 272). null = none.
        public byte[] Picture(string name)
        {
            try { return File.EndsWith(".chd", StringComparison.OrdinalIgnoreCase) ? null : Inside(File, "PSP_GAME/" + name); }
            catch (Exception) { return null; }
        }

        /// The first 2,048 bytes of a file of the disc. null = not there.
        public static byte[] Start(string file, string way) { return Inside(file, way, 2048); }

        /// A file of the disc, by its way through the folders. At most 2 MB, or only its first bytes.
        static byte[] Inside(string file, string way, int first = 0)
        {
            using (var f = new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            {
                Func<int, byte[]> sector = Sectors(f);
                var top = sector(16);
                int at = BitConverter.ToInt32(top, 158), size = BitConverter.ToInt32(top, 166);
                foreach (var name in way.Split('/'))
                {
                    var folder = Read(sector, at, Math.Min(size, 1 << 16));
                    at = -1;
                    for (int i = 0; i + 33 < folder.Length;)
                    {
                        int length = folder[i], letters = folder[i + 32];
                        if (length < 34) { i = (i / 2048 + 1) * 2048; continue; } // a record never crosses into the next sector
                        if (i + 33 + letters <= folder.Length && Encoding.ASCII.GetString(folder, i + 33, letters).Split(';')[0] == name) { at = BitConverter.ToInt32(folder, i + 2); size = BitConverter.ToInt32(folder, i + 10); break; }
                        i += length;
                    }
                    if (at < 0) return null;
                }
                if (first > 0) size = size < first ? -1 : first;
                return size < 0 || size > 2 << 20 ? null : Read(sector, at, size);
            }
        }
        static byte[] Read(Func<int, byte[]> sector, int at, int size)
        {
            var all = new byte[Math.Max(size, 0)];
            for (int got = 0; got < all.Length; got += 2048) { var s = sector(at + got / 2048); Array.Copy(s, 0, all, got, Math.Min(s.Length, all.Length - got)); }
            return all;
        }

        /// How to read a sector of 2,048 bytes, also from a CSO, whose blocks are packed one by one.
        static Func<int, byte[]> Sectors(FileStream f)
        {
            Func<long, int, byte[]> read = (at, count) =>
            {
                var b = new byte[count];
                f.Position = at;
                for (int got = 0, n; got < count && (n = f.Read(b, got, count - got)) > 0;) got += n;
                return b;
            };
            var head = read(0, 24);
            if (Encoding.ASCII.GetString(head, 0, 4) != "CISO") return n => read(n * 2048L, 2048);
            int block = BitConverter.ToInt32(head, 16), shift = head[21];
            if (block < 2048 || block > 1 << 20 || block % 2048 != 0 || shift > 16) throw new InvalidDataException();
            return n =>
            {
                long inside = n * 2048L, at = inside / block;
                var index = read(24 + at * 4, 8);
                uint a = BitConverter.ToUInt32(index, 0), b = BitConverter.ToUInt32(index, 4);
                long from = (long)(a & 0x7FFFFFFF) << shift, to = (long)(b & 0x7FFFFFFF) << shift;
                if (to < from || to - from > 2 * block + 4096) throw new InvalidDataException();
                var whole = read(from, (int)(to - from));
                if ((a & 0x80000000) == 0)
                    using (var z = new DeflateStream(new MemoryStream(whole), CompressionMode.Decompress))
                    {
                        whole = new byte[block];
                        for (int got = 0, m; got < block && (m = z.Read(whole, got, block - got)) > 0;) got += m;
                    }
                return whole.Skip((int)(inside % block)).Take(2048).ToArray();
            };
        }
    }
}
