// Makes the game with the mod from the hunter's own ISO and the patch of the website. The original is only read.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace Mhx
{
    /// The settings of the mod, which can be chosen before the game is made: scripts/options.py says how they stand on the disc.
    class Options
    {
        public class Setting { public int Id; public string Name, Help; public string[] Choices; }
        public class Group { public string Name, About; public Setting[] Settings; }
        public const string Sign = "SETSMH1X";
        public const int Room = 60;
        public int At;                          // where they are in the finished game
        public int[] Values;                    // as the mod comes
        public Group[] Groups;

        /// Throws if it is anything else, or of another version.
        public static Options Read(string text, string version)
        {
            var said = (Dictionary<string, object>)new JavaScriptSerializer().DeserializeObject(text);
            if ((string)said["version"] != version) throw new InvalidDataException();
            Func<object, object[]> list = o => (object[])o;
            var all = new Options
            {
                At = (int)said["at"],
                Values = list(said["values"]).Select(v => (int)v).ToArray(),
                Groups = list(said["groups"]).Cast<Dictionary<string, object>>().Select(g => new Group
                {
                    Name = (string)g["name"], About = (string)g["about"],
                    Settings = list(g["settings"]).Cast<Dictionary<string, object>>().Select(s => new Setting { Id = (int)s["id"], Name = (string)s["name"], Help = (string)s["help"], Choices = list(s["options"]).Cast<string>().ToArray() }).ToArray()
                }).ToArray()
            };
            if (all.At < 0 || all.At > Patch.Size - 72 || all.Values.Length != Room || all.Values.Any(v => v < 0 || v > 255) || all.Groups.Length == 0) throw new InvalidDataException();
            if (all.Groups.SelectMany(g => g.Settings).Any(s => s.Id < 0 || s.Id >= Room || all.Values[s.Id] >= s.Choices.Length)) throw new InvalidDataException();
            return all;
        }

        /// What is in a game's program behind the mark: the settings and their stamp, if somebody has chosen them.
        public static byte[] Chosen(byte[] program, int at)
        {
            if (at < 0 || at + 72 > program.Length || BitConverter.ToInt32(program, at + 8 + Room) == 0) return null;
            return program.Skip(at + 8).Take(Room).ToArray();
        }

        /// The values to begin with: those of the game that is patched again, or as the mod comes.
        public int[] From(Copy c)
        {
            var values = (int[])Values.Clone();
            if (c != null && c.Settings != null) foreach (var s in Groups.SelectMany(g => g.Settings)) if (c.Settings[s.Id] < s.Choices.Length) values[s.Id] = c.Settings[s.Id];
            return values;
        }
        public int Changed(int[] values) { return Values.Where((v, i) => v != values[i]).Count(); }

        /// The block for the disc. Its stamp tells the game that these are newer than what it has kept. 0 = as the mod comes.
        public byte[] Block(int[] values)
        {
            var b = new byte[72];
            Encoding.ASCII.GetBytes(Sign).CopyTo(b, 0);
            uint stamp = 0x811C9DC5;
            for (int i = 0; i < Room; i++) { b[8 + i] = (byte)values[i]; unchecked { stamp = (stamp ^ b[8 + i]) * 0x01000193; } }
            if (Changed(values) > 0) BitConverter.GetBytes(stamp | 1).CopyTo(b, 8 + Room);
            return b;
        }
    }

    /// The newest patch, as the website says it.
    class Patch
    {
#if TEST
        public static string From = "http://127.0.0.1:27398/", Apps = "http://127.0.0.1:27398/download/";
#else
        const string From = "https://mhf1x.vercel.app/patch/", Apps = "https://mhf1x.vercel.app/download/";
#endif
        public const long Size = 741277696;     // of the one ISO it fits
        const string Id = "ULUS10084";
        const int Most = 16 << 20, Piece = 1 << 20;
        public string Name;                     // 1.22.0
        public Version Number;
        public Options Options;                 // null = the website does not have them
        int size;
        string sum;

        public string File { get { return "MHF1X_v" + Name + ".iso"; } }

        /// Throws if the website does not answer, or says something else.
        public static Patch Newest()
        {
            var said = new JavaScriptSerializer().DeserializeObject(Encoding.UTF8.GetString(Fetch(From + "latest.json", 4096))) as Dictionary<string, object>;
            var p = new Patch { Name = (string)said["version"], size = (int)said["size"], sum = (string)said["sha256"] };
            if (!Regex.IsMatch(p.Name, @"\A\d{1,3}(\.\d{1,3}){2}\z") || p.size < 1 || p.size > Most) throw new InvalidDataException();
            p.Number = new Version(p.Name);
            try { p.Options = Options.Read(Encoding.UTF8.GetString(Fetch(From + "options.json", 1 << 16)), p.Name); } catch (Exception) { } // the game can be made without
            return p;
        }

        /// The newest MHX for Windows. Throws like Newest.
        public static Version App()
        {
            var said = new JavaScriptSerializer().DeserializeObject(Encoding.UTF8.GetString(Fetch(Apps + "latest.json", 4096))) as Dictionary<string, object>;
            var name = (string)((Dictionary<string, object>)said["windows"])["version"];
            if (!Regex.IsMatch(name, @"\A\d{1,3}\.\d{1,3}\z")) throw new InvalidDataException();
            return new Version(name);
        }

        static byte[] Fetch(string address, int most)
        {
            var ask = (HttpWebRequest)WebRequest.Create(address);
            ask.Timeout = ask.ReadWriteTimeout = 15000;
            ask.UserAgent = "MHX";
            ask.AllowAutoRedirect = false;
            using (var answer = (HttpWebResponse)ask.GetResponse())
            using (var from = answer.GetResponseStream())
            using (var all = new MemoryStream())
            {
                if (answer.StatusCode != HttpStatusCode.OK) throw new InvalidDataException();
                var b = new byte[16384];
                for (int n; (n = from.Read(b, 0, b.Length)) > 0;) { all.Write(b, 0, n); if (all.Length > most) throw new InvalidDataException(); }
                return all.ToArray();
            }
        }

        /// Could this be the original? A quick look, for choosing among the ISOs that are here.
        public static bool Fits(Copy c)
        {
            if (c.Original == null) c.Original = Untouched(c);
            return c.Original == true;
        }
        /// Or a game with any version of the mod, which can be patched again?
        public static bool Again(Copy c)
        {
            try { return c.Made && c.File.EndsWith(".iso", StringComparison.OrdinalIgnoreCase) && new FileInfo(c.File).Length == Size; }
            catch (Exception) { return false; }
        }
        static bool Untouched(Copy c)
        {
            try { return c.Id == Id && c.Mod == "" && c.File.EndsWith(".iso", StringComparison.OrdinalIgnoreCase) && new FileInfo(c.File).Length == Size && !Changed(c.File); }
            catch (Exception) { return false; }
        }
        /// The program on the original disc is encrypted. A plain one was put there by somebody.
        static bool Changed(string iso) { var b = Copy.Start(iso, "PSP_GAME/SYSDIR/EBOOT.BIN"); return b == null || b[1] == 'E' && b[2] == 'L' && b[3] == 'F'; }

        /// A Problem that says what is wrong with an ISO, if anything.
        public static void Check(string iso)
        {
            var c = Copy.Read(iso);
            if (c == null || c.Game.Key != "F1") throw new Problem("That is not Monster Hunter Freedom. The mod needs the USA version, ULUS-10084.");
            if (!iso.EndsWith(".iso", StringComparison.OrdinalIgnoreCase)) throw new Problem("That is a packed copy. Turn it into an ISO first.");
            if (c.Id != Id) throw new Problem("That is the version of " + c.Region + " (" + c.Id + "). The mod needs the USA version, ULUS-10084.");
            if (!c.Made && Changed(iso)) throw new Problem("That ISO has another change in it, not MHF1X. Choose your original, or a game with MHF1X.");
            if (new FileInfo(iso).Length != Size) throw new Problem("That is the right game, but not a complete copy: its size is different.");
        }

        /// Writes the new game into the folder and returns its file. It gets its name when every part of it is checked, and only then the
        /// old ones go: the one with the same name, and old, if there is one. Only without room for both they go before. The ISO itself can be
        /// one of them if it is a game with the mod, but it always goes last. settings: every one by its number, or null.
        public string Make(string iso, string folder, string old, int[] settings, Action<string, double> step)
        {
            step("load", 0);
            Check(iso);
            string to = Path.GetFullPath(Path.Combine(folder, File)), part = to + ".part";
            var away = new[] { to, old }.Where(f => !string.IsNullOrEmpty(f) && System.IO.File.Exists(f)).Select(Path.GetFullPath).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
            iso = Path.GetFullPath(iso);
            if (away.Contains(iso, StringComparer.OrdinalIgnoreCase) && !Copy.Read(iso).Made) throw new Problem("Your original has the name of the new game. Give it another one first.");
            foreach (var f in away) Free(f);
            byte[] patch;
            try { patch = Fetch(From + "mhf1x.xdelta", Most); }
            catch (Exception) { throw new Problem("The patch could not be loaded. Is this PC online?"); }
            using (var sha = SHA256.Create())
                if (patch.Length != size || BitConverter.ToString(sha.ComputeHash(patch)).Replace("-", "").ToLowerInvariant() != sum) throw new Problem("The patch did not arrive in one piece. Try again.");
            if (System.IO.File.Exists(part)) System.IO.File.Delete(part); // one that was left behind
            var drive = new DriveInfo(Path.GetPathRoot(to));
            long room = drive.AvailableFreeSpace, gain = away.Where(f => !f.Equals(iso, StringComparison.OrdinalIgnoreCase) && Path.GetPathRoot(f).Equals(Path.GetPathRoot(to), StringComparison.OrdinalIgnoreCase)).Sum(f => new FileInfo(f).Length);
            if (room + gain < Size + Most) throw new Problem("There is not enough free space. The new game needs 750 MB.");
            try
            {
                using (var from = new FileStream(iso, FileMode.Open, FileAccess.Read, FileShare.Read, Piece))
                using (var into = new FileStream(part, FileMode.Create, FileAccess.Write, FileShare.None, Piece))
                {
                    if (room < Size + Most) foreach (var f in away) if (!f.Equals(iso, StringComparison.OrdinalIgnoreCase)) System.IO.File.Delete(f);
                    Apply(from, patch, into, Options == null || settings == null ? null : Options.Block(settings), Options == null ? 0 : Options.At, share => step("write", share));
                }
                step("end", 1);
                foreach (var f in away) if (System.IO.File.Exists(f)) { Free(f); System.IO.File.Delete(f); }
                System.IO.File.Move(part, to);
            }
            catch (Exception) { try { System.IO.File.Delete(part); } catch (Exception) { } throw; }
            return to;
        }

        /// A Problem if another program has the file open.
        static void Free(string file)
        {
            try { using (new FileStream(file, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { } }
            catch (IOException) { throw new Problem(Path.GetFileName(file) + " is open in PPSSPP or another program. Close it and try again."); }
        }

        /// Deletes a game with the mod. Never an original, and nothing that is not certain to be the mod.
        public static void Delete(Copy c)
        {
            if (!c.Made || Fits(c)) throw new Problem("MHX deletes only games with MHF1X.");
            Free(c.File);
            System.IO.File.Delete(c.File);
        }

        /// xdelta (VCDIFF, RFC 3284), the part of it that scripts/vcdiff.py writes, like web/src/lib/patcher.ts.
        /// block: other bytes for one place of the result, whose first 8 have to be there already.
        static void Apply(Stream iso, byte[] patch, Stream to, byte[] block, long place, Action<double> progress)
        {
            var broken = new Problem("The patch did not arrive in one piece. Try again.");
            int at = 5;
            Func<int, int> check = n => { if (n < 0 || n > patch.Length) throw broken; return n; };
            Func<int[], long> number = where =>
            {
                long v = 0;
                for (int i = 0; ; i++) { if (i > 6 || where[0] >= patch.Length) throw broken; var b = patch[where[0]++]; v = v * 128 + (b & 127); if (b < 128) return v; }
            };
            if (patch.Length < 5 || patch[0] != 0xD6 || patch[1] != 0xC3 || patch[2] != 0xC4 || patch[3] != 0 || patch[4] != 0) throw broken;
            var piece = new byte[Piece];
            long done = 0;
            while (at < patch.Length)
            {
                int flags = patch[at++];
                if (flags != 4 && flags != 5) throw broken;
                var here = new[] { at };
                long segment = flags == 5 ? number(here) : 0, start = flags == 5 ? number(here) : 0;
                number(here); // the length of the rest
                long total = number(here);
                if (check(here[0] + 1) > 0 && patch[here[0]++] != 0) throw broken;
                long dataSize = number(here), codeSize = number(here), addressSize = number(here);
                int data = check(here[0] + 4), codes = check((int)Math.Min(int.MaxValue, data + dataSize)), end = check((int)Math.Min(int.MaxValue, codes + codeSize)), next = check((int)Math.Min(int.MaxValue, end + addressSize));
                uint expected = (uint)(patch[here[0]] << 24 | patch[here[0] + 1] << 16 | patch[here[0] + 2] << 8 | patch[here[0] + 3]);
                int[] code = { codes }, address = { end };
                uint a = 1, b = 0;
                long made = 0;
                while (code[0] < end)
                {
                    int what = patch[code[0]++];
                    long left = number(code);
                    if (what != 0 && what != 1 && what != 19 || made + left > total || done + total > Size) throw broken;
                    if (what == 19)
                    {
                        long offset = number(address);
                        if (offset + left > segment) throw broken;
                        iso.Position = start + offset;
                    }
                    if (what == 1 && data + left > codes || what == 0 && data >= codes) throw broken;
                    if (what == 0) { for (int i = 0; i < piece.Length; i++) piece[i] = patch[data]; data++; }
                    for (; left > 0;)
                    {
                        int n = (int)Math.Min(left, Piece);
                        if (what == 19) { n = iso.Read(piece, 0, n); if (n < 1) throw new Problem("The ISO ends too early. Make a new one from your disc."); }
                        else if (what == 1) { Array.Copy(patch, data, piece, 0, n); data += n; }
                        for (int i = 0; i < n;) { for (int stop = Math.Min(i + 3800, n); i < stop; i++) { a += piece[i]; b += a; } a %= 65521; b %= 65521; }
                        long first = place - done - made; // of the block, in this piece
                        if (block != null && first < n && first + block.Length > 0)
                            for (int i = (int)Math.Max(0, -first); i < block.Length && first + i < n; i++) { if (i < 8 && piece[first + i] != block[i]) throw broken; piece[first + i] = block[i]; }
                        to.Write(piece, 0, n);
                        left -= n; made += n;
                        progress((done + made) / (double)Size);
                    }
                }
                if (made != total || (b << 16 | a) != expected) throw new Problem("That is the right game, but some of its data is different from the original and from MHF1X. Choose another copy, or make a new ISO from your disc.");
                done += total;
                at = next;
            }
            if (done != Size) throw broken;
        }
    }
}
