// The ad hoc servers: the public ones by what they publish about themselves, those around us by asking them.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Xml;

namespace Mhx
{
    class Hall
    {
        public string Name;             // as players know it, null = private
        public int Count;
        public string[] Hunters;
    }

    class Server
    {
        public const int Port = 27312;
        public string Host, Name, Place, Report;
        public bool Local, Custom, Relay;
        public string Found;            // the own address it was found from
        public int Ms = -1;             // -1 = no answer
        public bool Reports;            // the last report could be read
        public int Everybody = -1;      // players of all games
        public Dictionary<string, Hall[]> Halls = new Dictionary<string, Hall[]>();
        public readonly Dictionary<string, List<int>> Before = new Dictionary<string, List<int>>(); // hunters at the last looks

        public bool Up { get { return Ms >= 0; } }
        public int Hunters(string game) { Hall[] h; return Halls.TryGetValue(game, out h) ? h.Sum(x => x.Count) : 0; }

        public void Note()
        {
            foreach (var g in Game.All)
            {
                List<int> list;
                if (!Before.TryGetValue(g.Key, out list)) Before[g.Key] = list = new List<int>();
                list.Add(Hunters(g.Key));
                if (list.Count > 60) list.RemoveAt(0);
            }
        }

        // ---- The list that PPSSPP uses too

        const string List = "https://report.ppsspp.org/api/v1/adhoc-servers";
        static readonly string[] Always = { // if the list cannot be had
            "socom.cc|Socom Adhoc Server|France|https://www.socom.cc/status.xml", "psp.mgn.pub|Madness Gaming Network|Alaska USA|https://po.mgn.pub/",
            "eahub.eu|EA Nation Hub|France|https://adhoc.eahub.eu/data.json", "psi-hate.com|Psi-Hate|Minnesota USA|http://psi-hate.com:27315/data.json",
            "jpa36a7.glddns.com|Relay Brasileiro|São Paulo Brazil|http://jpa36a7.glddns.com/data.json", "sayaakanlawan.my.id|SayaAkanLawan!|Indonesia|http://sayaakanlawan.my.id/data.json",
            "adhoc.gamesnexus.ovh|Games Nexus|Milan Italy|https://adhoc.gamesnexus.ovh/data.json" };

        public static Server[] Directory()
        {
            try
            {
                var found = FromList(Fetch(List));
                if (found.Length > 0) return found;
            }
            catch (Exception) { }
            return Always.Select(l => l.Split('|')).Select(l => new Server { Host = l[0], Name = l[1], Place = l[2], Report = l[3], Relay = true }).ToArray();
        }

        public static Server[] FromList(string text)
        {
            var root = Read(text) as Dictionary<string, object>;
            return Items(root, "servers").Where(s => !(Get(s, "hidden") is bool && (bool)Get(s, "hidden"))).Select(s => new Server
            {
                Host = Text(s, "host").ToLowerInvariant(), Name = Clean(Text(s, "name"), 40), Place = Clean(Text(s, "location"), 30).Replace("Unknown", ""), Relay = Text(s, "data_mode") == "AemuPostoffice",
                Report = new[] { Text(s, "status_data_json"), Text(s, "status_data_json_2"), Text(s, "status_xml") }.FirstOrDefault(IsWeb) ?? "",
            }).Where(s => IsHost(s.Host)).GroupBy(s => s.Host).Select(g => g.First()).Take(60).ToArray();
        }

        public static bool IsHost(string host) { return Regex.IsMatch(host, @"\A(?=.{1,253}\z)[A-Za-z0-9]([A-Za-z0-9\-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9\-]*[A-Za-z0-9])?)+\z"); }
        static bool IsWeb(string address) { Uri u; return Uri.TryCreate(address, UriKind.Absolute, out u) && (u.Scheme == "https" || u.Scheme == "http"); }

        /// What the server publishes: games, halls and names. Nobody's hall is entered for it.
        public void ReadReport()
        {
            if (string.IsNullOrEmpty(Report)) return;
            try { Take(Fetch(Report)); Reports = true; }
            catch (Exception) { Reports = false; } // what was known stays, marked as old
        }

        public void Take(string text)
        {
            var games = text.TrimStart('\ufeff', ' ', '\r', '\n', '\t').StartsWith("<") ? FromXml(text) : FromJson(text);
            var halls = new Dictionary<string, Hall[]>();
            foreach (var g in games)
            {
                var game = Game.Meant(g.Item1, g.Item2, g.Item4.Select(h => h.Name));
                if (game == null) continue;
                var now = g.Item4.Where(h => h.Count > 0).Select(h => new Hall { Name = game.Hall(h.Name), Count = h.Count, Hunters = game.Hall(h.Name) == null ? new string[0] : h.Hunters });
                Hall[] had;
                halls[game.Key] = (halls.TryGetValue(game.Key, out had) ? had : new Hall[0]).Concat(now).ToArray();
            }
            Halls = halls;
            Everybody = games.Sum(g => g.Item3);
        }

        static List<Tuple<string, string[], int, Hall[]>> FromJson(string text)
        {
            var root = Read(text) as Dictionary<string, object>;
            if (root == null || !root.ContainsKey("games")) throw new InvalidDataException();
            return Items(root, "games").Take(500).Select(g => Tuple.Create(Text(g, "name"), Texts(g, "game_ids"), Number(Get(g, "usercount")),
                Items(g, "groups").Take(300).Select(h => new Hall { Name = Group(Text(h, "name")), Count = Number(Get(h, "usercount")), Hunters = Items(h, "users").Take(32).Select(u => Clean(Text(u, "name"), 24)).ToArray() }).ToArray())).ToList();
        }

        static List<Tuple<string, string[], int, Hall[]>> FromXml(string text)
        {
            var xml = new XmlDocument { XmlResolver = null };
            using (var r = XmlReader.Create(new StringReader(text), new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit, XmlResolver = null })) xml.Load(r);
            if (xml.DocumentElement == null || xml.DocumentElement.Name != "prometheus") throw new InvalidDataException();
            return xml.DocumentElement.ChildNodes.OfType<XmlElement>().Where(e => e.Name == "game").Take(500).Select(g => Tuple.Create(g.GetAttribute("name"), new string[0], Number(g.GetAttribute("usercount")),
                g.ChildNodes.OfType<XmlElement>().Where(e => e.Name == "group").Take(300).Select(h => new Hall { Name = Group(h.GetAttribute("name")), Count = Number(h.GetAttribute("usercount")), Hunters = h.ChildNodes.OfType<XmlElement>().Take(32).Select(u => Clean(u.InnerText, 24)).ToArray() }).ToArray())).ToList();
        }

        static string Fetch(string address)
        {
            const int most = 3 << 20;
            var ask = (HttpWebRequest)WebRequest.Create(address);
            ask.Timeout = ask.ReadWriteTimeout = 9000;
            ask.UserAgent = "MHX";
            ask.MaximumAutomaticRedirections = 3;
            ask.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;
            var clock = System.Diagnostics.Stopwatch.StartNew();
            using (var answer = ask.GetResponse())
            using (var from = answer.GetResponseStream())
            using (var all = new MemoryStream())
            {
                var b = new byte[16384];
                for (int n; (n = from.Read(b, 0, b.Length)) > 0;)
                {
                    all.Write(b, 0, n);
                    if (all.Length > most || clock.ElapsedMilliseconds > 15000) throw new InvalidDataException();
                }
                return Encoding.UTF8.GetString(all.ToArray());
            }
        }

        // What comes from elsewhere may be anything
        static object Read(string json) { return new JavaScriptSerializer { MaxJsonLength = 4 << 20, RecursionLimit = 20 }.DeserializeObject(json); }
        static object Get(Dictionary<string, object> from, string key) { object v; return from != null && from.TryGetValue(key, out v) ? v : null; }
        static string Text(Dictionary<string, object> from, string key) { return Get(from, key) as string ?? ""; }
        static string[] Texts(Dictionary<string, object> from, string key) { var l = Get(from, key) as object[]; return l == null ? new string[0] : l.OfType<string>().ToArray(); }
        static IEnumerable<Dictionary<string, object>> Items(Dictionary<string, object> from, string key) { var l = Get(from, key) as object[]; return l == null ? new Dictionary<string, object>[0] : l.OfType<Dictionary<string, object>>(); }
        static int Number(object v) { int n; return v != null && int.TryParse(v.ToString(), out n) && n > 0 && n < 100000 ? n : 0; }
        static string Group(string name) { return string.IsNullOrWhiteSpace(name) ? "" : Clean(name, 12); }
        public static string Clean(string name, int most)
        {
            name = Regex.Replace(name ?? "", @"[\p{C}\uFFFD]", "").Trim();
            return name == "" ? "?" : name.Length > most ? name.Substring(0, most) : name;
        }

        // ---- A server that publishes nothing: ask it like a game does, and look into each hall for a moment

        public const string Visitor = "MHX";
        public static bool IsVisitor(string name) { return name == Visitor || name == "MHF1X"; } // the second is the mod's own screen

        public bool Ask(Game game, int port)
        {
            try
            {
                using (var c = new TcpClient(AddressFamily.InterNetwork))
                {
                    if (!c.ConnectAsync(Host, port).Wait(3000)) return false;
                    c.NoDelay = true;
                    var s = c.GetStream();
                    s.ReadTimeout = s.WriteTimeout = 2500;
                    var login = new byte[1 + 6 + 128 + 9];
                    login[0] = 1;
                    new Random().NextBytes(login);
                    Array.Clear(login, 7, 128);
                    login[0] = 1;
                    login[1] = 2;
                    Encoding.ASCII.GetBytes(Visitor).CopyTo(login, 7);
                    Encoding.ASCII.GetBytes(game.Ids[0]).CopyTo(login, 135);
                    s.Write(login, 0, login.Length);
                    s.WriteByte(4);
                    var groups = new List<string>();
                    for (byte[] m; (m = Message(s))[0] != 5;) if (m[0] == 4 && groups.Count < 60) groups.Add(Encoding.ASCII.GetString(m, 1, 8).Split('\0')[0]);
                    var halls = new List<Hall>();
                    foreach (var group in groups)
                    {
                        var name = game.Hall(group);
                        if (name == null || !game.Halls.Any(b => group.StartsWith(b, StringComparison.Ordinal))) { halls.Add(new Hall { Name = name, Count = 1, Hunters = new string[0] }); continue; }
                        var join = new byte[9];
                        join[0] = 2;
                        Encoding.ASCII.GetBytes(group).CopyTo(join, 1);
                        s.Write(join, 0, 9);
                        var hunters = new List<string>();
                        for (byte[] m; (m = Message(s))[0] != 6;)
                            if (m[0] == 2)
                            {
                                int end = Array.IndexOf(m, (byte)0, 1);
                                var who = Clean(Encoding.UTF8.GetString(m, 1, (end < 0 ? 129 : end) - 1), 24);
                                if (!IsVisitor(who)) hunters.Add(who);
                            }
                        s.WriteByte(3);
                        if (hunters.Count > 0) halls.Add(new Hall { Name = name, Count = hunters.Count, Hunters = hunters.ToArray() });
                    }
                    var all = new Dictionary<string, Hall[]>(Halls);
                    all[game.Key] = halls.ToArray();
                    Halls = all;
                    return Reports = true;
                }
            }
            catch (Exception) { return false; }
        }

        static byte[] Message(Stream s)
        {
            int op = s.ReadByte();
            int size = op == 1 || op == 5 ? 1 : op == 2 ? 139 : op == 3 ? 5 : op == 4 ? 15 : op == 6 ? 7 : op == 7 ? 193 : 0;
            if (size == 0) throw new InvalidDataException();
            var m = new byte[size];
            m[0] = (byte)op;
            for (int at = 1, n; at < size; at += n) if ((n = s.Read(m, at, size - at)) <= 0) throw new InvalidDataException();
            return m;
        }
    }
}
