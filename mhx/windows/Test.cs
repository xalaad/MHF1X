// Only in the build for mhx/windows/test.py: the core without its window, one JSON question and answer per line, and pictures of the window.
#if TEST
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

namespace Mhx
{
    static class Test
    {
        static readonly JavaScriptSerializer Json = new JavaScriptSerializer { MaxJsonLength = 1 << 24 };

        public static int Run(string[] args)
        {
            if (args.Length > 1 && args[0] == "--pictures") { Pictures(args[1], args.Length > 2 ? args[2] : null); return 0; }
            var core = new Core();
            core.Load();
            core.LookAtNetworks();
            core.LookForGames();
            Console.InputEncoding = Console.OutputEncoding = new System.Text.UTF8Encoding(false);
            for (string line; (line = Console.ReadLine()) != null;)
            {
                object answer;
                try { answer = Answer(core, Json.Deserialize<Dictionary<string, string>>(line)); }
                catch (AggregateException e) { answer = new { error = e.InnerException.Message, kind = e.InnerException.GetType().Name }; }
                catch (Exception e) { answer = new { error = e.Message, kind = e.GetType().Name }; }
                Console.WriteLine(Json.Serialize(answer));
            }
            core.End();
            return 0;
        }

        static object Tell(Server s) { return new { host = s.Host, name = s.Name, place = s.Place, report = s.Report, ms = s.Ms, reports = s.Reports, all = s.Everybody, halls = s.Halls.ToDictionary(h => h.Key, h => h.Value.Select(x => new { name = x.Name, count = x.Count, hunters = x.Hunters })) }; }

        static readonly List<string> news = new List<string>();
        static object Flares(Core core)
        {
            lock (news) return new { live = core.Sos.Live, quests = core.Sos.Quests.Length, news = news.ToArray(),
                flares = core.Sos.Flares.Select(f => new { id = f.Id, name = f.Name, server = f.Server, where = f.Where, quest = core.Sos.QuestOf(f) == null ? null : core.Sos.QuestOf(f).Name, free = f.Free, coming = f.Coming, stage = f.Stage }),
                hunts = core.Sos.Hunts.Select(f => new { id = f.Id, where = f.Where, hunters = f.Hunters, names = f.Names, party = core.Sos.Party(f), size = f.Size, left = f.Left, open = f.Open }), all = core.Sos.All.Length };
        }

        static object Answer(Core core, Dictionary<string, string> q)
        {
            Func<string, string> get = k => { string v; return q.TryGetValue(k, out v) ? v : ""; };
            switch (get("do"))
            {
                case "state":
                    return new
                    {
                        ini = core.Ppsspp.Ini, program = core.Ppsspp.Program, best = core.Best, open = core.Host.Open, problems = core.Host.Problems, hosting = core.Store.Hosting, custom = core.Store.Custom,
                        games = core.Games.Select(g => new { file = g.File, id = g.Id, game = g.Game.Key, mod = g.Mod, region = g.Region, icon = (g.Picture("ICON0.PNG") ?? new byte[0]).Length, cover = g.Picture("PIC1.PNG") == null ? -1 : 0 }),
                        networks = core.Networks.Select(n => new { id = n.Id, kind = n.Kind.ToString(), name = n.Name, up = n.Up, offers = core.Offers(n), addresses = n.Addresses.Select(a => a.ToString()) }),
                        people = core.Host.People().Select(p => new { name = p.Name, ip = p.Ip, hall = p.Hall, twin = p.Twin, direct = p.Direct }),
                    };
                case "get": return new { value = core.Ppsspp.Get(Game.ByKey(get("game")), get("section"), get("key")) };
                case "save": return new { server = core.Save(Game.ByKey(get("game")), get("name"), get("server")) };
                case "start": core.Ppsspp.Start(get("file")); return new { };
                case "host": core.Store.Hosting = get("on") == "yes"; core.LookAtNetworks(); return new { open = core.Host.Open, problems = core.Host.Problems };
                case "use": // made-up networks: "address/mask address/mask"
                    core.Host.Use(get("at").Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries).Select(a => a.Split('/')).Select(a => new Address { Ip = IPAddress.Parse(a[0]), Mask = IPAddress.Parse(a[1]) }));
                    return new { open = core.Host.Open, problems = core.Host.Problems };
                case "wifi": core.OpenHotspot(get("on") == "yes"); System.Threading.Thread.Sleep(2500); core.LookAtNetworks(); return new { on = core.Hotspot.On, problem = core.Hotspot.Problem, address = core.HotspotAddress, open = core.Host.Open, name = core.Store.HotspotName, password = core.Store.HotspotPassword };
                case "firewall": // made-up rules: "allows profiles protocol;..."
                    return new { opens = Firewall.LetsIn(get("rules").Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries).Select(r => r.Split(' ')).Select(r => new Rule { Program = @"C:\x\A.exe", On = true, In = true, Allows = r[0] == "yes", Profiles = int.Parse(r[1]), Protocol = int.Parse(r[2]), Ports = r.Length > 3 ? r[3] : "*" }), @"c:\X\a.exe", 6), real = Firewall.Shut(core.Ppsspp.Program) };
                case "network": core.Store.Networks[get("id")] = get("on") == "yes"; core.LookAtNetworks(); return new { open = core.Host.Open };
                case "list": return Server.FromList(get("text")).Select(Tell);
                case "report": { var s = new Server { Host = "x" }; s.Take(get("text")); return Tell(s); }
                case "hall": return new { name = Game.ByKey(get("game")).Hall(get("group")) };
                case "ask": { var s = new Server { Host = get("host") }; return new { ok = s.Ask(Game.ByKey(get("game")), int.Parse(get("port"))), server = Tell(s) }; }
                case "probe": return Tell(Core.Probe(get("host"), get("report")).Result);
                case "add": core.Add(Core.Probe(get("host"), get("report")).Result, get("name")); return new { all = core.Public.Select(s => s.Host) };
                case "remove": core.Remove(core.Public.First(s => s.Host == get("host"))); return new { all = core.Public.Select(s => s.Host) };
                case "public": core.AskPublic().Wait(); return core.Public.Select(Tell);
                case "search": { var c = System.Diagnostics.Stopwatch.StartNew(); core.SearchLocal().Wait(); return new { ms = c.ElapsedMilliseconds, found = core.Local.Select(Tell) }; }
                case "patch": // the newest mod, made from an ISO
                    core.Newest = Patch.Newest();
                    { double share = 0; core.Changed += () => share = Math.Max(share, core.Making); return new { newest = core.Newest.Name, file = core.Make(get("file"), get("folder"), get("old"), get("settings") == "" ? null : get("settings").Split(',').Select(int.Parse).ToArray()), share, chosen = core.Store.Game, there = core.Games.Any(g => g.File == core.Store.Game && g.Mod == "MHF1X " + core.Newest.Name) }; }
                case "app": core.NewestApp = null; core.AskPatch(); return new { own = Core.Own.ToString(), newest = core.NewestApp == null ? null : core.NewestApp.ToString(), old = core.Old, silent = core.Silent };
                case "delete": Patch.Delete(Copy.Read(get("file"))); return new { gone = !File.Exists(get("file")) };
                case "sos-watch": Task.Run(async () => { while (true) await Task.Delay(Math.Min(300, await core.Sos.Listen(CancellationToken.None))); }); core.Sos.New += f => { lock (news) news.Add(f.Id); }; return new { };
                case "sos-hear": core.Sos.Take(get("text")); return Flares(core);
                case "sos": return Flares(core);
                case "sos-come": core.Sos.Come(core.Sos.Flares.First(f => f.Id == get("id"))); return new { };
                case "log": lock (core.Log) return core.Log.Select(e => e.Text).ToArray();
                default: throw new Exception("Unknown question");
            }
        }

        /// The window with made-up people and addresses, one picture for each tab.
        static void Pictures(string folder, string disc)
        {
            var app = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            var core = new Core();
            core.Ppsspp.Program = @"C:\Games\PPSSPP\PPSSPPWindows64.exe";
            core.Ppsspp.Ini = Path.Combine(folder, "ppsspp.ini");
            File.WriteAllText(core.Ppsspp.Ini, "[SystemParam]\nNickName = Aria\n[Network]\nproAdhocServer = socom.cc\n");
            Func<string, string, string, string, Copy> copy = (key, file, id, mod) => new Copy { File = @"C:\Games\PSP\" + file, Id = id, Game = Game.ByKey(key), Title = Game.ByKey(key).Name, Mod = mod, Made = mod != "" };
            core.Games = new[] { copy("F1", "MHF1X_v1.21.6.iso", "ULUS10084", "MHF1X 1.21.6"), copy("F1", "MHF1X_v1.22.0.iso", "ULUS10084", "MHF1X 1.22.0"), copy("F1", "Monster Hunter Freedom.iso", "ULUS10084", ""), copy("F2", "Monster Hunter Freedom 2.iso", "ULUS10266", ""), copy("FU", "Monster Hunter Freedom Unite.cso", "ULES01213", ""), copy("P3", "Monster Hunter Portable 3rd.iso", "ULJM05800", "") };
            Func<string, string, Address> at = (ip, mask) => new Address { Ip = IPAddress.Parse(ip), Mask = IPAddress.Parse(mask) };
            if (disc != null) core.Games = new[] { Copy.Read(disc) }.Concat(core.Games).ToArray();
            core.Networks = new[] {
                new Network { Id = "e", Name = "Ethernet", Device = "Gigabit Ethernet", Kind = Kind.Ethernet, Up = true, Main = true, Router = true, Addresses = new[] { at("192.168.1.50", "255.255.255.0"), at("10.0.0.5", "255.0.0.0") } },
                new Network { Id = "w", Name = "Wi-Fi", Device = "Wi-Fi 6", Kind = Kind.WiFi, Up = true, Router = true, Addresses = new[] { at("192.168.1.20", "255.255.255.0") } },
                new Network { Id = "h", Name = "Hotspot", Device = "Mobile hotspot", Kind = Kind.Hotspot, Up = true, Addresses = new[] { at("192.168.137.1", "255.255.255.0") } },
                new Network { Id = "v", Name = "vEthernet", Device = "Hyper-V Virtual Ethernet Adapter", Kind = Kind.Virtual, Up = true, Addresses = new[] { at("172.26.176.1", "255.255.240.0") } } };
            var random = new Random(4);
            Func<string, string, string, int, Dictionary<string, Hall[]>, Server> server = (host, name, place, ms, halls) =>
            {
                var s = new Server { Host = host, Name = name, Place = place, Ms = ms, Halls = halls, Reports = ms >= 0, Relay = true };
                double grown = random.NextDouble() * .5;
                for (int i = 0; i < 40; i++) { grown = Math.Max(0, Math.Min(1, grown + random.NextDouble() * .3 - .13)); double g = grown; s.Halls = halls.ToDictionary(h => h.Key, h => new[] { new Hall { Name = "x", Count = (int)Math.Round(g * h.Value.Sum(x => x.Count)) } }); s.Note(); }
                s.Halls = halls;
                s.Everybody = 20 + Game.All.Sum(g => s.Hunters(g.Key)) * 2;
                return s;
            };
            Func<string, string[], Hall> hall = (name, who) => new Hall { Name = name, Count = who.Length, Hunters = who };
            Func<Hall[], Hall[], Hall[], Dictionary<string, Hall[]>> all = (f1, fu, p3) => new Dictionary<string, Hall[]> { { "F1", f1 }, { "FU", fu }, { "P3", p3 } };
            var none = new Hall[0];
            core.Public = new[] {
                server("socom.cc", "Socom Adhoc Server", "France", 62, all(new[] { hall("Public, Hall A", new[] { "Finn", "Mika", "Rowan" }), hall("Public, Hall D", new[] { "Sable" }), hall("High Rank, Hall B", new[] { "Juno", "Kestrel" }) }, new[] { hall("Hall 6", new[] { "Ada", "Bo", "Cy" }) }, new[] { hall("Hall 4", new[] { "Dee", "Eli" }) })),
                server("adhoc.gamesnexus.ovh", "Games Nexus", "Milan Italy", 97, all(new[] { hall("Public, Hall A", new[] { "Tove" }) }, none, new[] { hall("Hall 1", new[] { "Ivo", "Lux", "Noa" }) })),
                server("eahub.eu", "EA Nation Hub", "France", 71, all(none, new[] { hall("Hall 19", new[] { "Remy", "Suki", "Ty" }) }, none)),
                server("psp.mgn.pub", "Madness Gaming Network", "Alaska USA", 239, all(none, none, new[] { hall("Hall 1", new[] { "Vera", "Wes" }) })),
                server("play.example.com", "Friday hunts", "Added by you", 38, all(none, none, none)),
                server("psi-hate.com", "Psi-Hate", "Minnesota USA", 189, all(none, none, none)),
                server("sayaakanlawan.my.id", "SayaAkanLawan!", "Indonesia", 261, all(none, none, none)) };
            core.Public[4].Custom = true;
            core.Newest = new Patch { Name = Environment.GetEnvironmentVariable("MHX_VERSION") ?? "1.22.1", Number = new Version(Environment.GetEnvironmentVariable("MHX_VERSION") ?? "1.22.1") };
            core.Local = new[] { new Server { Host = "192.168.1.34", Local = true, Ms = 3, Found = "192.168.1.50", Reports = true, Halls = all(new[] { hall("Public, Hall C", new[] { "Pip" }) }, none, none) } };
            core.Store.Server = "socom.cc";
            core.Store.Hosting = core.Store.Tell = true;
            core.Store.Sounds = false;
            core.Asked = core.Searched = new DateTime(2026, 1, 1, 21, 4, 0);
            foreach (var t in new[] { "Finn came: Public, Hall A", "Juno came: High Rank, Hall B", "Ash left: Public, Hall A", "Kestrel came: High Rank, Hall B", "Sable came: Public, Hall D" }) core.Write(new Entry { Text = t, Where = "Socom Adhoc Server", Game = "F1", Came = t.Contains("came") });
            core.Write(new Entry { Text = "Pip came: Public, Hall C", Where = "192.168.1.34", Game = "F1", Local = true, Came = true });
            SynchronizationContext.SetSynchronizationContext(new DispatcherSynchronizationContext(Dispatcher.CurrentDispatcher)); // as in the running program
            var view = new View(core);
            var window = view.Window;
            window.Left = window.Top = -4000;
            window.WindowStartupLocation = WindowStartupLocation.Manual;
            window.ShowInTaskbar = window.ShowActivated = false;
            window.Show();
            view.Draw();
            Action<string> shoot = name =>
            {
                window.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.ApplicationIdle);
                var root = (Grid)window.FindName("Root");
                var picture = new RenderTargetBitmap((int)root.ActualWidth, (int)root.ActualHeight, 96, 96, PixelFormats.Pbgra32);
                picture.Render(root);
                var png = new PngBitmapEncoder();
                png.Frames.Add(BitmapFrame.Create(picture));
                using (var to = File.Create(Path.Combine(folder, name + ".png"))) png.Save(to);
            };
            var tabs = (TabControl)window.FindName("Tabs");
            tabs.SelectedIndex = 2; shoot("sos-none");
            core.Sos.Quests = new[] { new Quest { Id = 1, Slug = "a", Name = "Absolute Power", Rank = "Low Rank", Stars = 3, Place = "Forest and Hills", Goal = "Slay a Rathalos", Monsters = new[] { "Rathalos", "Velociprey" } }, new Quest { Id = 2, Slug = "b", Name = "Two Flame Dragons", Rank = "G Rank", Stars = 7, Place = "Tower", Goal = "Slay a Teostra and a Lunastra", Monsters = new[] { "Teostra", "Lunastra" } } };
            var now = DateTime.UtcNow - new DateTime(1970, 1, 1);
            Func<string, string, string, string, int?, int, string, int, int, Flare> flare = (id, name, host, group, quest, free, stage, coming, ago) => new Flare { Id = id, Game = "F1", Name = name, Server = host, Hall = group, Quest = quest, Free = free, Stage = stage, Coming = coming, Rank = quest == 1 ? "low" : quest == 2 ? "g" : null, Since = (long)now.TotalMilliseconds - ago * 60000 };
            core.Sos.Flares = new[] { flare("a", "Rowan", "socom.cc", "MHF1X200", 1, 3, "hall", 1, 0), flare("b", "Mika", "psp.mgn.pub", "MHF1X301", 2, 1, "hall", 0, 4), flare("c", "Finn", "eahub.eu", "MHPSP003", null, 2, "quest", 0, 12) };
            core.Sos.Live = true; core.Sos.Hunts = new[] { new Flare { Id = "h", Game = "F1", Server = "socom.cc", Hall = "MHPSP005", Quest = 1, Hunters = 2, Size = 4, Stage = "quest", Ends = (long)now.TotalMilliseconds + 32 * 60000 }, new Flare { Id = "i", Game = "F1", Server = "socom.cc", Hall = "MHPSP006", Quest = 2, Hunters = 1, Size = 4, Stage = "quest", Ends = (long)now.TotalMilliseconds + 7 * 60000 } }; view.Draw(); shoot("sos");
            foreach (var pick in new[] { Tuple.Create("", false, true), Tuple.Create("low", false, true), Tuple.Create("high", false, false), Tuple.Create("", true, false) })
            {
                core.Store.FlaresRank = pick.Item1; core.Running = pick.Item2;
                if (view.Fits(core.Sos.Flares[0]) != pick.Item3) throw new Exception("notice " + pick);
            }
            core.Store.FlaresRank = null; core.Running = false;
            if (view.Fits(new Flare { Name = ((TextBox)window.FindName("Nick")).Text, Rank = "low" })) throw new Exception("one's own flare is news");
            core.Store.FlaresRank = null; core.Running = false;
            var note = view.Notice(core.Sos.Flares[0], () => { });
            note.Show(); note.BeginAnimation(Window.LeftProperty, null); note.Left = -4000;
            window.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.ApplicationIdle);
            var seen = new RenderTargetBitmap((int)note.ActualWidth, (int)note.ActualHeight, 96, 96, PixelFormats.Pbgra32);
            seen.Render((Visual)note.Content);
            var shot = new PngBitmapEncoder(); shot.Frames.Add(BitmapFrame.Create(seen));
            using (var to = File.Create(Path.Combine(folder, "sos-notice.png"))) shot.Save(to);
            note.Close();
            if (disc != null) for (int i = 0; i < 20; i++) { Thread.Sleep(20); window.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.ApplicationIdle); }
            for (int i = 0; i < 5; i++) { tabs.SelectedIndex = i < 2 ? i : i + 1; shoot("tab" + (i + 1)); }
            core.Hotspot.On = true; core.Shut = new[] { "MHX", "PPSSPP" }; core.Store.HotspotName = "MHX-W2JC"; core.Store.HotspotPassword = "k7mfp2wqzt";
            tabs.SelectedIndex = 3; view.Draw(); shoot("wifi");
            core.NewestApp = Core.Own; tabs.SelectedIndex = 5; view.Draw(); shoot("about"); core.NewestApp = new Version(9, 9); view.Draw(); shoot("about-old"); tabs.SelectedIndex = 0; shoot("old"); core.NewestApp = Core.Own; view.Draw();
            core.Hotspot.On = false; core.Shut = new string[0]; view.Draw();
            tabs.SelectedIndex = 0;
            view.Show(@"C:\Games\PSP\Monster Hunter Freedom.iso"); shoot("plan");
            view.Box("tune"); shoot("tune"); ((ListBox)window.FindName("TuneGroups")).SelectedIndex = 2; shoot("tune-camera"); view.Box("plan");
            core.Making = .57; core.Doing = "write"; view.Box("run"); shoot("making"); core.Making = -1; view.Box("good"); shoot("made"); view.Box("bad"); shoot("failed"); view.Box(""); view.Draw();
            ((ListBox)window.FindName("Library")).SelectedIndex = 3;
            shoot("missing");
            ((ListBox)window.FindName("Library")).SelectedIndex = 0;
            view.Step(1);
            shoot("add1");
            Func<string, bool> shown = name => ((FrameworkElement)window.FindName(name)).Visibility == Visibility.Visible;
            Action press = () => ((Button)window.FindName("WizardNext")).RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            ((TextBox)window.FindName("WizardHost")).Text = "not an address";
            press();
            for (int i = 0; i < 20; i++) { Thread.Sleep(20); window.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.ApplicationIdle); }
            shoot("add1-wrong");
            ((TextBox)window.FindName("WizardHost")).Text = "socom.cc";
            press();
            for (int i = 0; i < 200 && !shown("Wizard2"); i++) { Thread.Sleep(50); window.Dispatcher.Invoke(new Action(() => { }), DispatcherPriority.ApplicationIdle); }
            shoot("add2");
            press();
            shoot("add3");
            core.Public = new Server[0];
            ((TextBox)window.FindName("WizardName")).Text = "My server";
            press();
            shoot("added");
            view.Step(0);
            window.Width = window.MinWidth;
            window.Height = window.MinHeight;
            for (int i = 0; i < 3; i++) { tabs.SelectedIndex = i; shoot("small" + (i + 1)); }
            window.Close();
        }
    }
}
#endif
