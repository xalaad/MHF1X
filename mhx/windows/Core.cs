// What MHX knows and does, without its window: it watches the networks and servers, keeps the own server running, and writes down who comes and goes.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

namespace Mhx
{
    /// What is kept between two starts, in %LOCALAPPDATA%\MHX\settings.json.
    public class Store
    {
        public string Program, Ini, Game, Server, Name, HotspotName, HotspotPassword;
        public bool Hosting, Tell, Stay = true, Sounds = true;
        public bool Flares = true, FlaresQuiet = true;                          // notices of SOS flares, and none while PPSSPP runs
        public string FlaresRank;                                               // low, high, g, or nothing for all
        public List<string> Places = new List<string>();                        // ISOs and folders that were added
        public Dictionary<string, bool> Networks = new Dictionary<string, bool>(); // where the server was switched on or off by hand
        public List<Custom> Custom = new List<Custom>();
    }
    public class Custom { public string Host, Name, Report; }

    class Entry { public DateTime At; public string Text, Where, Game; public bool Local, Came; }

    class Core
    {
        public const string Self = "this-pc";
#if TEST
        public const int HostPort = 27399;
        static readonly string Kept = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "settings.json");
#else
        public const int HostPort = Mhx.Server.Port;
        static readonly string Kept = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"MHX\settings.json");
#endif
        public Store Store = new Store();
        public readonly Ppsspp Ppsspp = new Ppsspp();
        public readonly Host Host = new Host(HostPort);
        public readonly Hotspot Hotspot = new Hotspot();
        public readonly Sos Sos = new Sos();
        public string[] Shut = new string[0];                       // programs the firewall keeps guests out of
        public Network[] Networks = new Network[0];
        public Server[] Public = new Server[0], Local = new Server[0];
        public Copy[] Games = new Copy[0];
        public readonly List<Entry> Log = new List<Entry>();        // newest first
        public DateTime Searched, Asked;
        public bool Searching, Asking, Running;
        public volatile bool Watched = true;                        // somebody looks at the window
        public event Action Changed = delegate { };
        public event Action<Entry> News = delegate { };
        readonly CancellationTokenSource stop = new CancellationTokenSource();
        readonly SemaphoreSlim askNow = new SemaphoreSlim(0, 1), searchNow = new SemaphoreSlim(0, 1), hearNow = new SemaphoreSlim(0, 1);
        DateTime listed;
        public volatile Patch Newest;                               // the newest patch. null = the website did not say yet
        public volatile Version NewestApp;                          // the newest MHX, in the same way
        public volatile bool Checking, Silent;                      // the website is asked for it, and it did not answer
        public volatile bool StopMaking;
        public volatile string Doing = "";                          // load, write, end
        public double Making = -1;                                  // how much of the new game is written. -1 = none is made

        // ---- Kept between two starts

        public void Load()
        {
            try { if (File.Exists(Kept)) Store = new JavaScriptSerializer().Deserialize<Store>(File.ReadAllText(Kept)) ?? new Store(); }
            catch (Exception) { Store = new Store(); }
            Store.Places = Store.Places ?? new List<string>();
            Store.Networks = Store.Networks ?? new Dictionary<string, bool>();
            Store.Custom = (Store.Custom ?? new List<Custom>()).Where(c => c != null && Mhx.Server.IsHost(c.Host ?? "")).ToList();
            Ppsspp.Program = Store.Program;
            Ppsspp.Ini = Store.Ini;
        }

        public void Keep()
        {
            Store.Program = Ppsspp.Program;
            Store.Ini = Ppsspp.Ini;
            Directory.CreateDirectory(Path.GetDirectoryName(Kept));
            File.WriteAllText(Kept + ".new", new JavaScriptSerializer().Serialize(Store));
            if (File.Exists(Kept)) File.Replace(Kept + ".new", Kept, null); else File.Move(Kept + ".new", Kept);
        }

        // ---- The networks and the own server

        public bool Offers(Network n) { bool on; return n.Up && (Store.Networks.TryGetValue(n.Id, out on) ? on : n.Usual); }
        public Address[] Offered { get { return Networks.Where(Offers).SelectMany(n => n.Addresses).ToArray(); } }
        /// The address PPSSPP on this PC uses for the own server: the one Windows prefers.
        public string Best { get { var a = Offered.FirstOrDefault(); return a == null ? "" : a.ToString(); } }

        public void LookAtNetworks()
        {
            Networks = Network.All();
            Host.Use(Store.Hosting ? Offered : new Address[0]);
        }

        /// This PC's own Wi-Fi. The server goes on with it: that is what it is for.
        public void OpenHotspot(bool on)
        {
            if (!on) { Hotspot.Stop(); return; }
            if (string.IsNullOrEmpty(Store.HotspotName) || (Store.HotspotPassword ?? "").Length < 8)
            {
                Store.HotspotName = "MHX-" + Mhx.Hotspot.Letters(4).ToUpperInvariant();
                Store.HotspotPassword = Mhx.Hotspot.Letters(10);
            }
            Store.Hosting = true;
            Keep();
            Hotspot.Start(Store.HotspotName, Store.HotspotPassword);
            LookAtNetworks();
        }
        /// Where phones in the own Wi-Fi find the server. "" = not yet.
        public string HotspotAddress { get { var n = Hotspot.On ? Networks.FirstOrDefault(x => x.Up && x.Kind == Kind.Hotspot) : null; return n == null ? "" : n.Addresses[0].ToString(); } }

        public void LookAtFirewall() { Shut = Firewall.Shut(Ppsspp.Program != null && File.Exists(Ppsspp.Program) ? Ppsspp.Program : null); }
        public void LetGuestsIn() { try { Firewall.Ask(Ppsspp.Program); } finally { LookAtFirewall(); } }

        // ---- Watching

        public void Watch()
        {
            Hotspot.Changed += () => { LookAtNetworks(); Changed(); };
            NetworkChange.NetworkAddressChanged += (o, e) => { Now(searchNow); Now(askNow); };
            Loop(async () =>
            {
                Running = Mhx.Ppsspp.Running;
                LookAtNetworks();
                Notice("This PC", true, null, Host.People().Where(p => p.Game != null).Select(p => Tuple.Create(p.Game.Key, p.Hall, p.Name)));
                await Task.Delay(2000, stop.Token);
            });
            Loop(async () =>
            {
                LookForGames();
                Changed();
                LookAtFirewall();
                Changed();
                await Task.Delay(60000, stop.Token);
            });
            Loop(async () => { AskPatch(); await Task.Delay(Silent ? 60000 : Watched ? 30 * 60000 : 6 * 3600000, stop.Token); });
            Loop(async () => { await AskPublic(); await askNow.WaitAsync(Watched ? 30000 : 120000, stop.Token); });
            Sos.Changed += () => Changed();
            Loop(async () => await hearNow.WaitAsync(await Sos.Listen(stop.Token), stop.Token));
            Loop(async () => { await SearchLocal(); await searchNow.WaitAsync(Watched ? 25000 : 120000, stop.Token); });
        }

        void Loop(Func<Task> step)
        {
            Task.Run(async () =>
            {
                while (!stop.IsCancellationRequested)
                {
                    try { await step(); }
                    catch (OperationCanceledException) { return; }
                    catch (Exception) { Thread.Sleep(1000); } // a network that goes away in between
                    Changed();
                }
            });
        }
        static void Now(SemaphoreSlim which) { try { which.Release(); } catch (SemaphoreFullException) { } }
        public void Refresh() { Now(askNow); Now(searchNow); }
        /// The flares and hunts anew, over a new connection: the old one may be dead already.
        public void HearAgain() { Now(hearNow); Sos.Again(); }
        public void RefreshAll() { Refresh(); HearAgain(); Task.Run(() => AskPatch()); }
        /// This MHX, as the website writes it.
        public static Version Own { get { var v = System.Reflection.Assembly.GetExecutingAssembly().GetName().Version; return new Version(v.Major, v.Minor); } }
        public bool Old { get { return NewestApp != null && Own < NewestApp; } }
        /// Is there a newer patch, or a newer MHX? false = the website does not answer.
        public bool AskPatch()
        {
            if (Checking) return !Silent;
            Checking = true;
            Changed();
            try { Newest = Patch.Newest(); Silent = false; }
            catch (Exception) { Silent = true; }
            if (!Silent) try { NewestApp = Patch.App(); } catch (Exception) { } // the patch is what counts
            Checking = false;
            Changed();
            return !Silent;
        }
        public void End() { stop.Cancel(); Hotspot.Stop(); Host.Use(new Address[0]); }

        public void LookForGames()
        {
            Ppsspp.Find();
            Games = Ppsspp.Games(Store.Places.ToArray()).Select(Copy.Read).Where(c => c != null).ToArray();
        }

        /// Makes the game with the newest mod from that ISO, into that folder in place of old, and chooses it.
        public string Make(string iso, string folder, string old, int[] settings)
        {
            var patch = Newest;
            if (patch == null) throw new Problem("The website does not answer. Is this PC online?");
            StopMaking = false;
            Doing = "load";
            Making = 0;
            Changed();
            var told = DateTime.UtcNow;
            string made;
            try
            {
                made = patch.Make(iso, folder, old, settings, (step, share) =>
                {
                    if (StopMaking && step != "end") throw new Problem("Stopped. Your own file is as it was.");
                    bool other = step != Doing;
                    Doing = step; Making = share;
                    if (other || (DateTime.UtcNow - told).TotalMilliseconds > 60) { told = DateTime.UtcNow; Changed(); }
                });
            }
            finally { Making = -1; Changed(); }
            Store.Places.RemoveAll(p => p.Equals(made, StringComparison.OrdinalIgnoreCase) || p.Equals(old, StringComparison.OrdinalIgnoreCase));
            Store.Places.Add(made);
            Store.Game = made;
            Keep();
            LookForGames();
            return made;
        }

        // ---- Public servers

        public async Task AskPublic()
        {
            Asking = true;
            Changed();
            if (DateTime.UtcNow - listed > TimeSpan.FromMinutes(30))
            {
                var list = await Task.Run(() => Mhx.Server.Directory());
                Blend(list);
                listed = DateTime.UtcNow;
            }
            var all = Public;
            await Task.WhenAll(all.Select(s => Task.Run(async () =>
            {
                await AskOne(s);
                lock (s) s.Note();
                Changed();
            })));
            NoticeAll();
            Asked = DateTime.Now;
            Asking = false;
        }

        static async Task AskOne(Server s)
        {
            var knock = Network.Knock(s.Host, Mhx.Server.Port, 4000);
            var report = Task.Run(() => s.ReadReport());
            s.Ms = await knock;
            await report;
            if (s.Up && s.Custom && string.IsNullOrEmpty(s.Report)) foreach (var g in Game.All) s.Ask(g, Mhx.Server.Port); // publishes nothing, and is one's own choice
        }

        /// The list of now, with what was already known about each.
        void Blend(Server[] list)
        {
            var custom = Store.Custom.ToArray().Select(c => new Server { Host = c.Host.ToLowerInvariant(), Name = string.IsNullOrEmpty(c.Name) ? c.Host : c.Name, Place = "Added by you", Report = c.Report, Custom = true });
            var old = Public;
            Public = custom.Concat(list).GroupBy(s => s.Host).Select(g => g.First()).Select(s =>
            {
                var had = old.FirstOrDefault(o => o.Host == s.Host && o.Custom == s.Custom && o.Report == s.Report);
                if (had == null) return s;
                had.Name = s.Name;
                had.Place = s.Place;
                return had;
            }).ToArray();
        }

        // ---- A server of one's own choice, step by step

        /// Looks at a server before it is added: whether it answers, and where it publishes who is there.
        public static async Task<Server> Probe(string host, string report)
        {
            host = (host ?? "").Trim().ToLowerInvariant();
            if (host.StartsWith("http://") || host.StartsWith("https://")) { Uri u; if (Uri.TryCreate(host, UriKind.Absolute, out u)) host = u.Host; }
            if (host.EndsWith(":" + Mhx.Server.Port)) host = host.Substring(0, host.Length - 6);
            if (!Mhx.Server.IsHost(host)) throw new Problem("That is not an address. It looks like socom.cc or 203.0.113.7, without a port.");
            var s = new Server { Host = host, Name = host, Custom = true, Place = "Added by you", Report = "" };
            var knock = Network.Knock(host, Mhx.Server.Port, 5000);
            var tries = string.IsNullOrWhiteSpace(report)
                ? new[] { "https://" + host + "/data.json", "http://" + host + "/data.json", "http://" + host + ":27315/data.json", "https://" + host + "/status.xml", "http://" + host + "/status.xml" }
                : new[] { report.Trim() };
            var looks = tries.Select(t => new Server { Host = host, Report = t }).ToArray();
            await Task.WhenAll(looks.Select(l => Task.Run(() => l.ReadReport())));
            s.Ms = await knock;
            var good = looks.FirstOrDefault(l => l.Reports);
            if (good != null) { s.Report = good.Report; s.Reports = true; s.Halls = good.Halls; s.Everybody = good.Everybody; }
            return s;
        }

        public void Add(Server s, string name)
        {
            Store.Custom.RemoveAll(c => c.Host.Equals(s.Host, StringComparison.OrdinalIgnoreCase));
            Store.Custom.Add(new Custom { Host = s.Host, Name = Mhx.Server.Clean(string.IsNullOrWhiteSpace(name) ? s.Host : name, 40), Report = s.Report });
            Keep();
            Public = Public.Where(p => p.Host != s.Host).ToArray();
            Blend(Public);
            Refresh();
        }
        public void Remove(Server s)
        {
            Store.Custom.RemoveAll(c => c.Host.Equals(s.Host, StringComparison.OrdinalIgnoreCase));
            Keep();
            Public = Public.Where(p => p != s).ToArray();
            listed = DateTime.MinValue; // it may be on the public list too
            Refresh();
        }

        // ---- Servers around this PC

        public async Task SearchLocal()
        {
            Searching = true;
            Changed();
            try
            {
                var around = Networks.Where(n => n.Up && (n.Usual || Offers(n))).SelectMany(n => n.Addresses).ToArray();
                var found = await Network.Search(around, Mhx.Server.Port, stop.Token);
                var old = Local;
                var now = found.Select(f => old.FirstOrDefault(o => o.Host == f.Key) ?? new Server { Host = f.Key, Name = f.Key, Local = true, Found = f.Value.ToString() }).ToArray();
                await Task.WhenAll(now.Select(s => Task.Run(async () =>
                {
                    s.Ms = await Network.Knock(s.Host, Mhx.Server.Port, 1500);
                    foreach (var g in Game.All) s.Ask(g, Mhx.Server.Port);
                    lock (s) s.Note();
                })));
                foreach (var s in now.Where(s => !old.Contains(s))) Write(new Entry { Text = "A server appeared", Where = s.Host, Local = true, Came = true });
                foreach (var s in old.Where(s => !now.Contains(s))) Write(new Entry { Text = "The server is gone", Where = s.Host, Local = true });
                Local = now.OrderBy(s => s.Host).ToArray();
                NoticeAll();
                Searched = DateTime.Now;
            }
            finally { Searching = false; }
        }

        // ---- Who comes and goes

        readonly Dictionary<string, HashSet<string>> there = new Dictionary<string, HashSet<string>>();

        /// Compares with the last look at this server. The first look says nothing new.
        void Notice(string where, bool local, Server from, IEnumerable<Tuple<string, string, string>> hunters)
        {
            var now = new HashSet<string>(hunters.Select(h => h.Item1 + "\n" + h.Item2 + "\n" + h.Item3));
            HashSet<string> had;
            var key = from == null ? Self : from.Host;
            lock (there)
            {
                there.TryGetValue(key, out had);
                there[key] = now;
            }
            if (had == null) return;
            foreach (var h in now.Except(had).Concat(had.Except(now)))
            {
                var p = h.Split('\n');
                bool came = now.Contains(h);
                Write(new Entry { Text = p[2] + (came ? " came: " : " left: ") + p[1], Where = where, Game = p[0], Local = local, Came = came });
            }
        }

        public void Write(Entry e)
        {
            e.At = DateTime.Now;
            lock (Log)
            {
                Log.Insert(0, e);
                if (Log.Count > 500) Log.RemoveAt(500);
            }
            News(e);
        }

        void NoticeAll()
        {
            foreach (var s in Public.Where(s => s.Up && s.Reports)) Notice(s.Name, false, s, Names(s));
            foreach (var s in Local.Where(s => s.Up)) Notice(s.Host, true, s, Names(s));
        }
        static IEnumerable<Tuple<string, string, string>> Names(Server s) { return s.Halls.SelectMany(g => g.Value.Where(h => h.Name != null).SelectMany(h => h.Hunters.Select(n => Tuple.Create(g.Key, h.Name, n)))).ToArray(); }

        // ---- Playing

        public string Save(Game game, string name, string server)
        {
            if (server == Self)
            {
                Store.Hosting = true;
                LookAtNetworks();
                server = Best;
                if (server == "") throw new Problem("This PC is in no network that the server is offered in. Open its own Wi-Fi under Local network.");
                string why;
                if (Host.Problems.TryGetValue(server, out why)) throw new Problem(why);
            }
            Ppsspp.Find();
            IPAddress at;
            bool relay = IPAddress.TryParse(server, out at) && Network.Private(at) && Task.Run(() => Network.Knock(server, HostPort + 1, 1500)).Result >= 0;
            Ppsspp.Save(game, name, server, relay);
            Keep();
            return server;
        }
    }
}
