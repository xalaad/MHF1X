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
            if (Changed(iso)) throw new Problem("That ISO has been changed already. Choose your original one.");
            if (new FileInfo(iso).Length != Size) throw new Problem("That is the right game, but not a complete copy: its size is different.");
        }

        /// Writes the new game into the folder and returns its file. It gets its name when every part of it is checked, and only then the
        /// old ones go: the one with the same name, and old, if there is one. Only without room for both they go before.
        public string Make(string iso, string folder, string old, Action<string, double> step)
        {
            step("load", 0);
            Check(iso);
            string to = Path.GetFullPath(Path.Combine(folder, File)), part = to + ".part";
            var away = new[] { to, old }.Where(f => !string.IsNullOrEmpty(f) && System.IO.File.Exists(f)).Select(Path.GetFullPath).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
            if (away.Contains(Path.GetFullPath(iso), StringComparer.OrdinalIgnoreCase)) throw new Problem("Your original has the name of the new game. Give it another one first.");
            foreach (var f in away) Free(f);
            byte[] patch;
            try { patch = Fetch(From + "mhf1x.xdelta", Most); }
            catch (Exception) { throw new Problem("The patch could not be loaded. Is this PC online?"); }
            using (var sha = SHA256.Create())
                if (patch.Length != size || BitConverter.ToString(sha.ComputeHash(patch)).Replace("-", "").ToLowerInvariant() != sum) throw new Problem("The patch did not arrive in one piece. Try again.");
            if (System.IO.File.Exists(part)) System.IO.File.Delete(part); // one that was left behind
            var drive = new DriveInfo(Path.GetPathRoot(to));
            long room = drive.AvailableFreeSpace, gain = away.Where(f => Path.GetPathRoot(f).Equals(Path.GetPathRoot(to), StringComparison.OrdinalIgnoreCase)).Sum(f => new FileInfo(f).Length);
            if (room + gain < Size + Most) throw new Problem("There is not enough free space. The new game needs 750 MB.");
            try
            {
                using (var from = new FileStream(iso, FileMode.Open, FileAccess.Read, FileShare.Read, Piece))
                using (var into = new FileStream(part, FileMode.Create, FileAccess.Write, FileShare.None, Piece))
                {
                    if (room < Size + Most) foreach (var f in away) System.IO.File.Delete(f);
                    Apply(from, patch, into, share => step("write", share));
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
        static void Apply(Stream iso, byte[] patch, Stream to, Action<double> progress)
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
                        to.Write(piece, 0, n);
                        left -= n; made += n;
                        progress((done + made) / (double)Size);
                    }
                }
                if (made != total || (b << 16 | a) != expected) throw new Problem("That is the right game, but not a clean copy: some of its data is different. Make a new ISO from your disc.");
                done += total;
                at = next;
            }
            if (done != Size) throw broken;
        }
    }
}
