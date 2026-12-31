// PPSSPP on this PC: where it is, its settings, and the ISOs it knows.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;

namespace Mhx
{
    class Ppsspp
    {
        public string Program, Ini;         // null = not found

#if TEST // a build for mhx/windows/test.py, which keeps away from the PPSSPP of whoever builds
        public static bool Running { get { return false; } }
        static Process[] Processes() { return new Process[0]; }
#else
        public static bool Running { get { return Processes().Length > 0; } }
        static Process[] Processes() { return Process.GetProcesses().Where(p => { try { return p.ProcessName.StartsWith("PPSSPP", StringComparison.OrdinalIgnoreCase); } catch (Exception) { return false; } }).ToArray(); }
#endif

        /// Keeps what was chosen, and looks for the rest.
        public void Find()
        {
            if (Program != null && !File.Exists(Program)) Program = null;
            if (Ini != null && !File.Exists(Ini)) Ini = null;
            if (Program == null)
                foreach (var p in Processes()) try { Program = p.MainModule.FileName; } catch (Exception) { } // one with other rights
            if (Program == null) Program = Programs().FirstOrDefault();
            if (Ini == null) Ini = Inis().FirstOrDefault(File.Exists);
            if (Program == null && Ini != null) Program = ProgramIn(Path.GetFullPath(Path.Combine(Path.GetDirectoryName(Ini), @"..\..\.."))); // portable: PPSSPP\memstick\PSP\SYSTEM\ppsspp.ini
        }

        static string ProgramIn(string folder) { return new[] { "PPSSPPWindows64.exe", "PPSSPPWindowsARM64.exe", "PPSSPPWindows.exe" }.Select(n => Path.Combine(folder, n)).FirstOrDefault(File.Exists); }

        static IEnumerable<string> Programs()
        {
            var here = AppDomain.CurrentDomain.BaseDirectory;
            var folders = new List<string> { here, Path.Combine(here, "ppsspp"), Path.GetFullPath(Path.Combine(here, "..")), Path.GetFullPath(Path.Combine(here, @"..\ppsspp")) };
            foreach (var hive in new[] { Registry.LocalMachine, Registry.CurrentUser })
                foreach (var root in new[] { @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall", @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" })
                    using (var key = hive.OpenSubKey(root))
                    {
                        if (key == null) continue;
                        foreach (var name in key.GetSubKeyNames())
                            using (var sub = key.OpenSubKey(name))
                            {
                                var title = sub == null ? null : sub.GetValue("DisplayName") as string;
                                var place = sub == null ? null : sub.GetValue("InstallLocation") as string;
                                if (title != null && !string.IsNullOrEmpty(place) && title.StartsWith("PPSSPP", StringComparison.OrdinalIgnoreCase)) folders.Add(place.Trim('"'));
                            }
                    }
            foreach (var f in new[] { Environment.SpecialFolder.ProgramFiles, Environment.SpecialFolder.ProgramFilesX86, Environment.SpecialFolder.LocalApplicationData, Environment.SpecialFolder.Desktop })
                folders.Add(Path.Combine(Environment.GetFolderPath(f), "PPSSPP"));
            folders.Add(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), @"Downloads\PPSSPP"));
            folders.Add(@"C:\PPSSPP");
            return folders.Select(ProgramIn).Where(p => p != null);
        }

        IEnumerable<string> Inis()
        {
            const string inside = @"PSP\SYSTEM\ppsspp.ini";
            if (Program != null)
            {
                var folder = Path.GetDirectoryName(Program);
                var mark = Path.Combine(folder, "installed.txt"); // an installed PPSSPP: the folder it says, or Documents
                if (File.Exists(mark))
                {
                    var said = File.ReadAllText(mark).Trim();
                    if (said != "" && said.IndexOfAny(Path.GetInvalidPathChars()) < 0) yield return Path.Combine(said, inside);
                }
                else yield return Path.Combine(folder, "memstick", inside);
            }
            yield return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "PPSSPP", inside);
            if (Program != null) yield return Path.Combine(Path.GetDirectoryName(Program), "memstick", inside);
        }

        /// The ISOs PPSSPP opened lately, and all beside them. Newest first.
        public string[] Games(IEnumerable<string> more)
        {
            var recent = Ini == null ? new string[0] : Regex.Matches(Read(Ini), @"^FileName\d+ = (.+?)\r?$", RegexOptions.Multiline).Cast<Match>().Select(m => m.Groups[1].Value.Replace('/', '\\')).Where(IsGame).ToArray();
            var folders = recent.Select(f => { try { return Path.GetDirectoryName(Path.GetFullPath(f)); } catch (Exception) { return null; } })
                .Concat(more.Where(Directory.Exists)).Where(d => d != null).Distinct(StringComparer.OrdinalIgnoreCase).Take(20);
            var beside = folders.SelectMany(d => { try { return Directory.EnumerateFiles(d).Where(IsGame).Take(400).ToArray(); } catch (Exception) { return new string[0]; } });
            return recent.Concat(more).Concat(beside).Where(f => File.Exists(f) && IsGame(f)).Select(Path.GetFullPath).Distinct(StringComparer.OrdinalIgnoreCase).OrderByDescending(File.GetLastWriteTimeUtc).ToArray();
        }
        static bool IsGame(string f) { return Regex.IsMatch(f, @"\.(iso|cso|chd)$", RegexOptions.IgnoreCase); }

        // ---- The settings

        public static string Read(string path) { using (var f = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) using (var r = new StreamReader(f, new UTF8Encoding(false))) return r.ReadToEnd(); }

        /// What counts for this game: its own settings before the general ones.
        public string Get(Game game, string section, string key)
        {
            foreach (var path in Files(game).Reverse()) { var v = Value(Read(path), section, key); if (v != null) return v; }
            return "";
        }

        IEnumerable<string> Files(Game game)
        {
            if (Ini == null) return new string[0];
            return new[] { Ini }.Concat((game == null ? new string[0] : game.Ids).Select(id => Path.Combine(Path.GetDirectoryName(Ini), id + "_ppsspp.ini")).Where(File.Exists));
        }

        static string Value(string text, string section, string key)
        {
            string now = "";
            foreach (var raw in text.Split('\n'))
            {
                var line = raw.Trim();
                if (line.StartsWith("[")) now = line.Trim('[', ']');
                else if (now == section && line.StartsWith(key) && line.Substring(key.Length).TrimStart().StartsWith("=")) return line.Substring(line.IndexOf('=') + 1).Trim();
            }
            return null;
        }

        /// The same text with one value changed or added. Everything else stays as it was.
        static string With(string text, string section, string key, string value)
        {
            var end = text.Contains("\r\n") ? "\r\n" : "\n";
            var lines = text.Split(new[] { end }, StringSplitOptions.None).ToList();
            int at = lines.FindIndex(l => l.Trim() == "[" + section + "]");
            if (at < 0)
            {
                while (lines.Count > 0 && lines[lines.Count - 1] == "") lines.RemoveAt(lines.Count - 1);
                lines.AddRange(new[] { "[" + section + "]", key + " = " + value, "" });
                return string.Join(end, lines);
            }
            for (int i = at + 1; i < lines.Count && !lines[i].TrimStart().StartsWith("["); i++)
                if (lines[i].StartsWith(key) && lines[i].Substring(key.Length).TrimStart().StartsWith("=")) { lines[i] = key + " = " + value; return string.Join(end, lines); }
            lines.Insert(at + 1, key + " = " + value);
            return string.Join(end, lines);
        }

        /// How the hunts go in the own network: through the server's relay if it has one, else directly. It has to be the same on every
        /// device, or the hunters meet in the hall and cannot hunt together.
        static string Hunts(string text, string server, bool relay, bool lists)
        {
            if (relay || Value(text, "Network", "AdhocServerRelayMode") == "1") text = With(text, "Network", "AdhocServerRelayMode", "0"); // by the lists
            if (relay) text = With(text, "Network", "AdhocUseUdp", "False");  // MHX's relay and PPSSPP's own speak TCP
            if (!lists) return text;
            string yes = relay ? "RelayAdhocServerList" : "proAdhocServerList", no = relay ? "proAdhocServerList" : "RelayAdhocServerList";
            Func<string, List<string>> read = key => (Value(text, "Network", key) ?? "").Split(',').Select(s => s.Trim()).Where(s => s != "").ToList();
            var others = read(no);
            bool was = others.RemoveAll(s => s == server) > 0;
            if (was) text = With(text, "Network", no, string.Join(",", others));
            var these = read(yes);
            if (these.Contains(server) || !relay && !was) return text;
            these.Insert(0, server);
            return With(text, "Network", yes, string.Join(",", these));
        }

        public const string BadName = "A nickname has 3 to 16 letters, digits, - or _.";
        public static bool IsName(string name) { return Regex.IsMatch(name, @"\A[A-Za-z0-9_\-]{3,16}\z"); }

        public void Save(Game game, string name, string server, bool relay)
        {
            if (!IsName(name)) throw new Problem(BadName);
            if (!Server.IsHost(server)) throw new Problem("Choose a server first.");
            if (Running) throw new Problem("PPSSPP is open and would write its old settings over these. Save in the game, close it, and try again.");
            if (Ini == null) throw new Problem("PPSSPP's settings were not found. Choose them under Settings.");
            foreach (var path in Files(game).ToArray())
            {
                var was = Read(path);
                var text = With(was, "SystemParam", "NickName", name);
                text = With(text, "Network", "EnableWlan", "True");
                text = With(text, "Network", "EnableAdhocServer", "False"); // the server is this program
                text = With(text, "Network", "proAdhocServer", server);
                IPAddress near;
                if (IPAddress.TryParse(server, out near) && Network.Private(near)) text = Hunts(text, server, relay, path == Ini);
                if (text == was) continue;
                var bytes = File.ReadAllBytes(path);
                var mark = bytes.Length > 2 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF;
                var next = path + ".new";
                File.WriteAllText(next, text, new UTF8Encoding(mark));
                var copy = path + ".before-mhx";
                if (!File.Exists(copy)) File.Copy(path, copy);
                File.Replace(next, path, null);
            }
        }

        public void Start(string game)
        {
            if (Program == null) throw new Problem("PPSSPP was not found. Choose it under Settings.");
            Process.Start(new ProcessStartInfo(Program, "\"" + game + "\"") { UseShellExecute = false, WorkingDirectory = Path.GetDirectoryName(Program) }).Dispose();
        }
    }

    /// Something the person at the PC can do something about. Its text is shown as it is.
    class Problem : Exception { public Problem(string text) : base(text) { } }
}
