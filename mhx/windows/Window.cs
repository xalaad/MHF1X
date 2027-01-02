// The window: shows what the core knows, and passes on what is clicked. Its looks are in Window.xaml.
using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Mhx
{
    /// A line of a list. Lines stay the same objects while their values change, so nothing jumps and the choice stays.
    public class Row : INotifyPropertyChanged
    {
        public event PropertyChangedEventHandler PropertyChanged = delegate { };
        string told = "";
        public string Key { get; set; }
        /// Tells the window only if something is different.
        public void Told(string now) { if (now == told) return; told = now; PropertyChanged(this, new PropertyChangedEventArgs(null)); }
    }
    public class ViewRow : Row { public string Name { get; set; } public string Count { get; set; } public Brush Color { get; set; } }
    public class ServerRow : Row { public string Title { get; set; } public string Host { get; set; } public string Place { get; set; } public string Mark { get; set; } public string Ping { get; set; } public Brush PingColor { get; set; } public string Hunters { get; set; } public Brush HuntersColor { get; set; } public string Everybody { get; set; } public PointCollection Line { get; set; } public string Tail { get; set; } }
    public class HallRow { public string Name { get; set; } public string Count { get; set; } public int Taken { get; set; } public Visibility Places { get; set; } public string[] Names { get; set; } }
    public class NetRow : Row { public string Title { get; set; } public string Device { get; set; } public string Icon { get; set; } public string Label { get; set; } public Brush Color { get; set; } public double Fade { get; set; } public bool Up { get; set; } public AddressRow[] Addresses { get; set; } internal Action<bool> Turn; internal bool Now; public bool On { get { return Now; } set { Turn(value); } } }
    public class AddressRow { public string Ip { get; set; } public string State { get; set; } public Brush Color { get; set; } }
    public class PersonRow : Row { public string Name { get; set; } public string Where { get; set; } public string Ip { get; set; } public string Warning { get; set; } public Visibility Warned { get; set; } }
    public class GameRow : Row { public string Title { get; set; } public string Name { get; set; } public string Tail { get; set; } public double Fade { get; set; } public ImageSource Icon { get; set; } }
    public class CopyRow : Row { public string Title { get; set; } public string Tail { get; set; } public string File { get; set; } }
    public class LogRow { public string Time { get; set; } public string Text { get; set; } public string Where { get; set; } public Brush Color { get; set; } public Brush WhereColor { get; set; } }

    partial class View
    {
        const string Website = "https://mhf1x.vercel.app/";
        public readonly Window Window;
        readonly Core core;
        readonly ObservableCollection<Row> views = new ObservableCollection<Row>(), flares = new ObservableCollection<Row>(), servers = new ObservableCollection<Row>(), nets = new ObservableCollection<Row>(), people = new ObservableCollection<Row>(), around = new ObservableCollection<Row>(), games = new ObservableCollection<Row>(), versions = new ObservableCollection<Row>(), busiest = new ObservableCollection<Row>(), places = new ObservableCollection<Row>();
        readonly Brush bone, dust, jade, amber, ember;
        bool drawing, waiting, typed, busy, wifiAsked;
        string logged = "", halls = "", placeHalls = "", order = "Hunters";
        readonly Pad pad = new Pad();

        T Find<T>(string name) where T : class { return (T)Window.FindName(name); }
        TextBlock Text(string name) { return Find<TextBlock>(name); }
        void Click(string name, Action then) { Find<Button>(name).Click += (o, e) => then(); }
        Brush Ink(string name) { return (Brush)Window.FindResource(name); }

        public View(Core core)
        {
            this.core = core;
            using (var from = Assembly.GetExecutingAssembly().GetManifestResourceStream("Window.xaml")) Window = (Window)XamlReader.Load(from);
            using (var from = Assembly.GetExecutingAssembly().GetManifestResourceStream("icon.ico"))
            {
                var icons = BitmapDecoder.Create(from, BitmapCreateOptions.None, BitmapCacheOption.OnLoad).Frames;
                Window.Icon = icons.OrderBy(f => f.PixelWidth).First(f => f.PixelWidth >= 32);
                Find<Image>("Logo2").Source = Find<Image>("Logo").Source = icons.OrderByDescending(f => f.PixelWidth).First();
            }
            Find<Image>("AboutArt").Source = Look.Title("F1");
            bone = Ink("Bone"); dust = Ink("Dust"); jade = Ink("Jade"); amber = Ink("Amber"); ember = Ink("Ember");

            Click("Small", () => Window.WindowState = WindowState.Minimized);
            Click("Large", () => Window.WindowState = Window.WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized);
            Click("Shut", () => Window.Close());
            Window.StateChanged += (o, e) =>
            {
                Find<Grid>("Root").Margin = new Thickness(Window.WindowState == WindowState.Maximized ? 7 : 0); // Windows puts the borders of a large window outside the screen
                Find<Button>("Large").Content = Window.WindowState == WindowState.Maximized ? "\uE923" : "\uE922";
                core.Watched = Window.IsVisible && Window.WindowState != WindowState.Minimized;
            };
            Window.IsVisibleChanged += (o, e) => { core.Watched = Window.IsVisible; if (Window.IsVisible) core.Refresh(); };

            Lists();
            Online();
            Around();
            Sos();
            Library();
            Playing();
            Adding();
            Keys();
            foreach (TabItem tab in Tabs.Items) { var page = (FrameworkElement)tab.Content; System.Windows.Documents.TextElement.SetFontWeight(page, FontWeights.Normal); System.Windows.Documents.TextElement.SetFontSize(page, 16); } // or they take after the tab
            Find<CheckBox>("Tell").Click += (o, e) => { core.Store.Tell = Find<CheckBox>("Tell").IsChecked == true; core.Keep(); };
            Find<CheckBox>("Stay").Click += (o, e) => { core.Store.Stay = Find<CheckBox>("Stay").IsChecked == true; core.Keep(); };
            Look.Sounds = core.Store.Sounds;
            Find<CheckBox>("Sounds").Click += (o, e) => { Look.Sounds = core.Store.Sounds = Find<CheckBox>("Sounds").IsChecked == true; core.Keep(); Look.Pick(); };
            Click("Site", () => Open(Website + "mhx/"));
            Click("Source", () => Open(GitHub));
            Click("News", () => Open(GitHub + "/releases"));
            Click("Problem", () => Open(GitHub + "/issues"));
            Text("Version1").Text = "Version " + Core.Own;
            core.Changed += () =>
            {
                if (waiting) return;
                waiting = true;
                Window.Dispatcher.BeginInvoke(new Action(() => { waiting = false; Draw(); }), System.Windows.Threading.DispatcherPriority.Background);
            };
        }

        const string GitHub = "https://github.com/xalaad/MHF1X";
        static void Open(string address) { Process.Start(new ProcessStartInfo(address) { UseShellExecute = true }); }
        void Copy(string text) { try { Clipboard.SetDataObject(text, true); Say(text + " is copied.", false); } catch (Exception) { Say("Another program holds the clipboard. Try again.", true); } }
        void Say(string text, bool bad) { var s = Text("Say"); s.Text = text; s.Foreground = bad ? ember : jade; }

        void Lists()
        {
            Find<ListBox>("Views").ItemsSource = views;
            Find<ListBox>("Servers").ItemsSource = servers;
            Find<ItemsControl>("Nets").ItemsSource = nets;
            Find<ListBox>("People").ItemsSource = people;
            Find<ListBox>("Around").ItemsSource = around;
            Find<ListBox>("Library").ItemsSource = games;
            Find<ComboBox>("Version").ItemsSource = versions;
            Find<ItemsControl>("Busy").ItemsSource = busiest;
            Find<ComboBox>("PlayOn").ItemsSource = places;
        }

        /// The lines of a list in their new order, keeping those that were there.
        static void Fill<T>(ObservableCollection<Row> list, IEnumerable<string> keys, Action<T, int> set) where T : Row, new()
        {
            int at = 0;
            foreach (var key in keys.ToArray())
            {
                int now = -1;
                for (int i = at; i < list.Count; i++) if (list[i].Key == key) { now = i; break; }
                if (now < 0) { var row = new T { Key = key }; set(row, at); list.Insert(at, row); }
                else { if (now != at) list.Move(now, at); set((T)list[at], at); }
                at++;
            }
            while (list.Count > at) list.RemoveAt(list.Count - 1);
        }

        // ---- What is chosen

        /// The one game that all tabs are about.
        Game seen;
        Game Seen { get { return seen ?? (seen = (core.Games.FirstOrDefault(g => g.File == core.Store.Game) ?? core.Games.FirstOrDefault() ?? new Copy { Game = Game.All[0] }).Game); } }
        /// Its ISO, or null if there is none here.
        Copy Chosen { get { var all = Copies(Seen); return all.FirstOrDefault(g => g.File == core.Store.Game) ?? all.FirstOrDefault(); } }
        /// All ISOs of a game: the newest mod first, the original ones last.
        Copy[] Copies(Game game) { return core.Games.Where(g => g.Game == game).OrderByDescending(Number).ThenBy(g => g.File, StringComparer.OrdinalIgnoreCase).ToArray(); }
        static Version Number(Copy copy) { Version v; return Version.TryParse(copy.Mod.Split(' ').Last(), out v) ? v : new Version(0, copy.Mod == "" ? 0 : 1); }

        void Choose(Game game)
        {
            if (game == Seen) return;
            seen = game;
            if (Chosen != null) core.Store.Game = Chosen.File;
            typed = false;
            core.Keep();
            Look.Tick();
            Draw();
        }
        Server Picked { get { var row = Find<ListBox>("Servers").SelectedItem as ServerRow; return row == null ? null : core.Public.FirstOrDefault(s => s.Host == row.Key); } }

        // ---- The tabs

        void Online()
        {
            var list = Find<ListBox>("Views");
            list.SelectionChanged += (o, e) => { var row = list.SelectedItem as ViewRow; if (!drawing && row != null) Choose(Game.ByKey(row.Key)); };
            Find<ListBox>("Servers").SelectionChanged += (o, e) => { if (!drawing) Draw(); };
            Find<ListBox>("Servers").MouseDoubleClick += (o, e) => { if (Picked != null) PlayAt(Picked.Host); };
            foreach (var by in new[] { "Name", "Ping", "Hunters", "All" }) { var key = by; Click("By" + key, () => { order = key; Look.Tick(); Draw(); }); }
            Click("Refresh", core.Refresh);
            Click("PlayHere", () => PlayAt(Picked.Host));
            Click("CopyHost", () => Copy(Picked.Host));
            Click("OnSite", () => Open(Website + "gathering-hall/?server=" + Uri.EscapeDataString(Picked.Host) + (string.IsNullOrEmpty(Picked.Report) ? "" : "&report=" + Uri.EscapeDataString(Picked.Report))));
            Click("RemoveServer", () => { core.Remove(Picked); Draw(); });
        }

        void Around()
        {
            var host = Find<CheckBox>("Hosting");
            host.Click += (o, e) => { core.Store.Hosting = host.IsChecked == true; core.Keep(); Away(core.LookAtNetworks); };
            Click("Search", core.Refresh);
            var wifi = Find<CheckBox>("OwnWifi");
            wifi.Click += (o, e) => { bool turn = wifi.IsChecked == true; wifiAsked = turn; Away(() => core.OpenHotspot(turn)); };
            Click("LetIn", () => Away(core.LetGuestsIn));
            Click("CopyWifi", () => Copy(core.Store.HotspotPassword));
            // The buttons inside the lines
            Find<ItemsControl>("Nets").AddHandler(System.Windows.Controls.Primitives.ButtonBase.ClickEvent, new RoutedEventHandler((o, e) => { var b = e.OriginalSource as Button; if (b != null) Copy((string)b.Tag); }));
            Find<ListBox>("Around").AddHandler(System.Windows.Controls.Primitives.ButtonBase.ClickEvent, new RoutedEventHandler((o, e) => { var b = e.OriginalSource as Button; if (b != null) PlayAt((string)b.Tag); }));
        }

        async void Away(Action work) { try { await Task.Run(work); } catch (Exception e) { Say(e.Message, true); } Draw(); }

        void Library()
        {
            Find<ListBox>("Library").SelectionChanged += (o, e) => { var row = Find<ListBox>("Library").SelectedItem as GameRow; if (!drawing && row != null) Choose(Game.ByKey(row.Key)); };
            Find<ListBox>("Library").MouseDoubleClick += (o, e) => { if (Find<Button>("Play").IsEnabled) Go(true); };
            Find<ComboBox>("Version").SelectionChanged += (o, e) =>
            {
                var row = Find<ComboBox>("Version").SelectedItem as CopyRow;
                if (drawing || row == null) return;
                core.Store.Game = row.Key;
                core.Keep();
                Look.Tick();
                Draw();
            };
            Click("AddThis", AddIso);
            Click("Forge", Forge);
            Click("CheckPatch", CheckPatch);
            Click("CheckApp", CheckPatch);
            Click("GetApp", () => Open("https://mhf1x.vercel.app/download/MHX.zip"));
            Click("ShowFile", () => { if (Chosen != null) Process.Start("explorer.exe", "/select,\"" + Chosen.File + "\""); });
            Click("DeleteFile", () => { if (Chosen != null && Chosen.Made) { doomed = Chosen; Box("delete"); } });
            Click("BoxClose", CloseBox);
            Click("BoxGo", GoOn);
            Click("BoxOther", () => { var file = Ask(Source, "PSP games|*.iso"); if (file != null) Plan(file); });
            Click("BoxTuneIt", () => Box("tune"));
            Click("TuneReset", () => { settings = core.Newest.Options.From(null); Tune(); });
            Find<ListBox>("TuneGroups").SelectionChanged += (o, e) => { if (box == "tune") Tune(); };
            Click("BoxChange", () =>
            {
                using (var ask = new System.Windows.Forms.FolderBrowserDialog { Description = "Where the new game goes", SelectedPath = folder })
                    if (ask.ShowDialog() == System.Windows.Forms.DialogResult.OK) { folder = ask.SelectedPath; Box("plan"); }
            });
            Find<Grid>("Box").PreviewKeyDown += (o, e) => { if (e.Key == Key.Escape) { CloseBox(); e.Handled = true; } };
            Find<ItemsControl>("Busy").AddHandler(System.Windows.Controls.Primitives.ButtonBase.ClickEvent, new RoutedEventHandler((o, e) => { var b = e.OriginalSource as Button; if (b != null) PlayAt((string)b.Tag); }));
            Click("AddIso", AddIso);
            Click("AddFolder", () =>
            {
                using (var ask = new System.Windows.Forms.FolderBrowserDialog { Description = "A folder with your PSP games", ShowNewFolderButton = false })
                {
                    if (ask.ShowDialog() != System.Windows.Forms.DialogResult.OK) return;
                    core.Store.Places.Add(ask.SelectedPath);
                    core.Keep();
                    Away(core.LookForGames);
                }
            });
            Click("ChooseProgram", () => { var f = Ask("The PPSSPP program", "PPSSPP|PPSSPP*.exe"); if (f != null) { core.Ppsspp.Program = f; core.Ppsspp.Ini = null; Away(() => { core.LookForGames(); core.Keep(); }); } });
            Click("ChooseIni", () => { var f = Ask("PPSSPP's settings: PSP\\SYSTEM\\ppsspp.ini", "PPSSPP settings|ppsspp.ini"); if (f != null) { core.Ppsspp.Ini = f; typed = false; Away(() => { core.LookForGames(); core.Keep(); }); } });
        }
        // ---- The game with the newest mod: what will happen, how far it is, and how it went

        string box = "", original, folder;  // "" = closed, plan, run, good, bad, delete
        string said = "";
        Copy before, doomed;                // the version that the new one takes the place of, and the one to delete

        int[] settings;                     // chosen for the new game

        /// From the original that is here, or a game with the mod, or from the one that is chosen now.
        async void CheckPatch()
        {
            var had = core.Newest;
            bool good = await Task.Run(() => core.AskPatch());
            Draw();
            Say(!good ? "The website does not answer. Is this PC online?" : had != null && had.Number < core.Newest.Number ? "New: MHF1X " + core.Newest.Name + "." : "The newest mod is MHF1X " + core.Newest.Name + ".", !good);
            if (good && core.NewestApp != null) Text("Say").Text = (core.Old ? "New: MHX " + core.NewestApp + ". " : "You have the newest MHX, " + Core.Own + ". ") + Text("Say").Text;
        }

        async void Forge()
        {
            if (core.Making >= 0) return;
            if (core.Newest == null && !await Task.Run(() => core.AskPatch()) || core.Newest == null) { Say("The website with the patch does not answer. Is this PC online?", true); return; }
            var here = Copies(Seen).FirstOrDefault(Patch.Fits) ?? Copies(Seen).FirstOrDefault(Patch.Again);
            var file = here != null ? here.File : Ask(Source, "PSP games|*.iso");
            if (file != null) Plan(file);
        }

        const string Source = "Monster Hunter Freedom, USA: the original, or a game with MHF1X";
        void Plan(string file)
        {
            try { Patch.Check(file); } catch (Problem e) { Say(e.Message, true); return; }
            original = file;
            folder = Path.GetDirectoryName(original);
            settings = core.Newest.Options == null ? null : core.Newest.Options.From(Mhx.Copy.Read(original));
            var mine = Copies(Game.ByKey("F1")).FirstOrDefault(c => c.Mod != "");
            before = mine != null && mine.Made && Path.GetFileName(mine.File) != core.Newest.File && System.Text.RegularExpressions.Regex.IsMatch(Path.GetFileName(mine.File), @"\AMHF1X_v[\d.]+\.iso\z") ? mine : null;
            Find<CheckBox>("BoxOld").IsChecked = true;
            Box("plan");
        }

        /// The settings of one group, as in the Options of the mod in the game.
        void Tune()
        {
            var all = core.Newest.Options;
            var groups = Find<ListBox>("TuneGroups");
            if (groups.Items.Count != all.Groups.Length) { groups.Items.Clear(); foreach (var g in all.Groups) groups.Items.Add(new TextBlock { Text = g.Name, Margin = new Thickness(12, 9, 8, 9) }); groups.SelectedIndex = 0; }
            var rows = Find<StackPanel>("TuneRows");
            rows.Children.Clear();
            var group = all.Groups[Math.Max(0, groups.SelectedIndex)];
            rows.Children.Add(new TextBlock { Text = group.About, Style = (Style)Window.FindResource("Dim"), Margin = new Thickness(0, 0, 0, 4) });
            foreach (var one in group.Settings)
            {
                var s = one;
                var name = new TextBlock { FontWeight = FontWeights.Bold, Text = s.Name };
                Action mark = () => { name.Foreground = settings[s.Id] != all.Values[s.Id] ? amber : bone; Text("TuneSum").Text = Tuned(); Find<Button>("TuneReset").IsEnabled = all.Changed(settings) > 0; };
                FrameworkElement control;
                int on = Array.IndexOf(s.Choices, "On");
                if (s.Choices.Length == 2 && on >= 0)
                {
                    var c = new CheckBox { Style = (Style)Window.FindResource("Switch"), IsChecked = settings[s.Id] == on, Content = s.Choices[settings[s.Id]], Width = 100 };
                    c.Click += (o, e) => { settings[s.Id] = c.IsChecked == true ? on : 1 - on; c.Content = s.Choices[settings[s.Id]]; mark(); };
                    control = c;
                }
                else
                {
                    var c = new ComboBox { Width = 130, MinHeight = 36, ItemsSource = s.Choices, SelectedIndex = settings[s.Id] };
                    c.SelectionChanged += (o, e) => { if (c.SelectedIndex >= 0) { settings[s.Id] = c.SelectedIndex; mark(); } e.Handled = true; };
                    control = c;
                }
                control.VerticalAlignment = VerticalAlignment.Center;
                System.Windows.Automation.AutomationProperties.SetName(control, s.Name);
                DockPanel.SetDock(control, Dock.Right);
                var words = new StackPanel { Margin = new Thickness(0, 0, 16, 0) };
                words.Children.Add(name);
                words.Children.Add(new TextBlock { Text = s.Help, Style = (Style)Window.FindResource("Dim"), TextWrapping = TextWrapping.Wrap });
                var row = new DockPanel { Margin = new Thickness(0, 9, 10, 9) };
                row.Children.Add(control);
                row.Children.Add(words);
                rows.Children.Add(row);
                mark();
            }
        }
        string Tuned() { int n = core.Newest.Options.Changed(settings); return n == 0 ? "Defaults" : n + " changed"; }

#if TEST
        internal void Show(string iso) { core.Newest.Options = Options.Read(File.ReadAllText(Environment.GetEnvironmentVariable("MHX_OPTIONS")), core.Newest.Name); settings = core.Newest.Options.From(null); original = iso; folder = Path.GetDirectoryName(iso); before = Copies(Game.ByKey("F1"))[0]; said = "MHF1X_v1.22.1.iso passed every check. Load your save in the game, not a savestate."; Find<CheckBox>("BoxOld").IsChecked = true; Box("plan"); }
#endif
        internal void Box(string to)
        {
            bool fresh = box != to;
            box = to;
            step = to == "" ? 0 : 9; // the keys are for the box alone
            Find<Grid>("Box").Visibility = to == "" ? Visibility.Collapsed : Visibility.Visible;
            if (to == "") { Find<Button>("Play").Focus(); return; }
            bool run = to == "run", over = to == "good" || to == "bad";
            Find<StackPanel>("BoxPlan").Visibility = to == "plan" ? Visibility.Visible : Visibility.Collapsed;
            bool tune = to == "tune";
            Find<Grid>("BoxTune").Visibility = Find<Button>("TuneReset").Visibility = tune ? Visibility.Visible : Visibility.Collapsed;
            Find<Button>("BoxClose").Visibility = tune ? Visibility.Collapsed : Visibility.Visible;
            if (!tune) Text("TuneSum").Text = "";
            Find<Cord>("BoxCord").Width = tune ? 800 : 620;
            Find<Grid>("BoxRun").Visibility = run || over ? Visibility.Visible : Visibility.Collapsed;
            Find<Button>("BoxClose").Content = run ? "Stop" : over ? "Close" : "Cancel";
            Find<Button>("BoxGo").Visibility = run ? Visibility.Collapsed : Visibility.Visible;
            Find<Button>("BoxGo").Content = to == "plan" ? "Start" : tune ? "Done" : to == "delete" ? "Delete" : to == "good" ? "Play now" : "Try again";
            Text("BoxSay").Text = over ? said : to != "delete" ? "" : Path.GetFileName(doomed.File) + "\nin " + Path.GetDirectoryName(doomed.File) + "\n\nYour saves stay" + (Copies(Seen).Any(Patch.Fits) ? ", and so does your original. You can make it again here." : ". Without an ISO of the game you cannot make it again here.");
            Text("BoxSay").Visibility = Text("BoxSay").Text == "" ? Visibility.Collapsed : Visibility.Visible;
            if (to == "plan")
            {
                bool again = File.Exists(Path.Combine(folder, core.Newest.File));
                Text("BoxTitle").Text = again ? "Patch it again" : before != null ? "Update your game" : "Patch your game";
                var from = Mhx.Copy.Read(original);
                Text("BoxFromIs").Text = from != null && from.Made ? from.Mod.Replace("MHF1X ", "Has MHF1X ") : "The original game";
                Find<DockPanel>("BoxSet").Visibility = settings == null ? Visibility.Collapsed : Visibility.Visible;
                if (settings != null)
                {
                    bool mine = core.Newest.Options.Changed(settings) > 0;
                    Text("BoxSettings").Text = "Settings: " + Tuned();
                    Text("BoxSettings").Foreground = mine ? amber : bone;
                    Text("BoxSettingsAre").Text = mine ? "They replace what you have set in the game." : "What you have set in the game stays.";
                }
                Text("BoxFrom").Text = Path.GetFileName(original); Text("BoxTo").Text = core.Newest.File; Text("BoxFolder").Text = folder;
                Text("BoxAgain").Text = "The " + core.Newest.File + " that is there now is replaced.";
                Text("BoxAgain").Visibility = again ? Visibility.Visible : Visibility.Collapsed;
                Find<CheckBox>("BoxOld").Visibility = before != null ? Visibility.Visible : Visibility.Collapsed;
                if (before != null) Find<CheckBox>("BoxOld").Content = "Delete " + Path.GetFileName(before.File) + " when the new one is ready";
            }
            else if (to == "delete") Text("BoxTitle").Text = "Delete this game?";
            else if (tune) { Text("BoxTitle").Text = "Settings"; Tune(); }
            else
            {
                double share = over ? 1 : core.Doing == "load" ? 0 : Math.Max(0, core.Making);
                int at = to == "good" ? 3 : to == "bad" ? -1 : core.Doing == "load" ? 0 : core.Doing == "write" ? 1 : 2;
                Text("BoxTitle").Text = run ? "Forging your game" : to == "good" ? "Your game is ready" : "That did not work";
                Find<Ring>("BoxRing").Share = share;
                Find<Ring>("BoxRing").Ink = to == "good" ? amber : to == "bad" ? ember : jade;
                Text("BoxShare").Text = run ? (int)(share * 100) + "%" : to == "good" ? "\uE73E" : "\uE711";
                Text("BoxShare").FontFamily = run ? Look.Carved : new FontFamily("Segoe MDL2 Assets");
                Text("BoxShare").Foreground = to == "good" ? jade : to == "bad" ? ember : bone;
                for (int i = 0; i < 3; i++)
                {
                    var t = Text("BoxStep" + (i + 1));
                    t.Foreground = at > i ? jade : at == i ? bone : dust;
                    t.FontWeight = at == i ? FontWeights.Bold : FontWeights.Normal;
                    t.Opacity = at < i ? .6 : 1;
                }
            }
            if (fresh) Window.Dispatcher.BeginInvoke(new Action(() => Find<Button>(run || to == "delete" ? "BoxClose" : "BoxGo").Focus()), System.Windows.Threading.DispatcherPriority.Input);
        }

        void CloseBox()
        {
            if (box == "run") { core.StopMaking = true; return; }
            if (box == "tune") { Box("plan"); return; }
            Box("");
            Draw();
        }

        async void GoOn()
        {
            if (box == "good") { Box(""); Draw(); Go(true); return; }
            if (box == "bad" || box == "tune") { Box("plan"); return; }
            if (box == "delete")
            {
                var gone = doomed;
                Box("");
                try { await Task.Run(() => { Patch.Delete(gone); core.Store.Places.RemoveAll(p => p.Equals(gone.File, StringComparison.OrdinalIgnoreCase)); core.Keep(); core.LookForGames(); }); Say(Path.GetFileName(gone.File) + " is deleted.", false); }
                catch (Exception e) { Say(e is Problem ? e.Message : "It could not be deleted: " + e.Message, true); }
                Draw();
                return;
            }
            if (box != "plan" || core.Making >= 0) return;
            var chosen = settings == null ? null : (int[])settings.Clone();
            string iso = original, into = folder, old = before != null && Find<CheckBox>("BoxOld").IsChecked == true ? before.File : null;
            core.Making = 0; core.Doing = "load";
            Box("run");
            string how = "bad";
            try
            {
                var made = await Task.Run(() => core.Make(iso, into, old, chosen));
                seen = Game.ByKey("F1");
                said = Path.GetFileName(made) + " passed every check. Load your save in the game, not a savestate.";
                how = "good";
            }
            catch (UnauthorizedAccessException) { said = "That folder cannot be written to. Try again and choose another one."; }
            catch (Problem e) { said = e.Message; }
            catch (Exception e) { said = "The game could not be made: " + e.Message; }
            core.Making = -1;
            Box(how);
            Draw();
        }
        void AddIso()
        {
            var file = Ask("A Monster Hunter ISO", "PSP games|*.iso;*.cso;*.chd");
            if (file == null) return;
            var copy = Mhx.Copy.Read(file);
            if (copy == null) { Say("That is not a Monster Hunter for the PSP.", true); return; }
            core.Store.Places.Add(file);
            core.Store.Game = Path.GetFullPath(file);
            seen = copy.Game;
            core.Keep();
            Away(core.LookForGames);
        }
        string Ask(string title, string filter)
        {
            var ask = new Microsoft.Win32.OpenFileDialog { Title = title, Filter = filter };
            return ask.ShowDialog(Window) == true ? ask.FileName : null;
        }

        void Playing()
        {
            Find<TextBox>("Nick").TextChanged += (o, e) => { if (!drawing) typed = true; };
            var on = Find<ComboBox>("PlayOn");
            on.SelectionChanged += (o, e) => { var row = on.SelectedItem as ServerRow; if (drawing || row == null) return; core.Store.Server = row.Key; core.Keep(); Draw(); };
            Click("OtherServer", () => Turn(1 - Tabs.SelectedIndex));
            Click("Save", () => Go(false));
            Click("Play", () => Go(true));
        }

        void PlayAt(string host)
        {
            core.Store.Server = host;
            core.Keep();
            Tabs.SelectedIndex = 0;
            Look.Pick();
            Draw();
            Say("Chosen. Press Play when you are ready.", false);
            Window.Dispatcher.BeginInvoke(new Action(() => Find<Button>("Play").Focus()), System.Windows.Threading.DispatcherPriority.Input);
        }

        async void Go(bool play)
        {
            if (busy) return;
            var copy = Chosen;
            string name = Find<TextBox>("Nick").Text.Trim(), at = Where;
            try
            {
                if (copy == null) throw new Problem("Add your ISO first.");
                if (at == null) throw new Problem("Choose where to play first.");
                busy = true;
                Draw();
                var server = await Task.Run(() => core.Save(copy.Game, name, at));
                if (play) { core.Ppsspp.Start(copy.File); Look.Horn(); }
                typed = false;
                Say((play ? "The game starts as " : "Saved: ") + name + " on " + server + "." + (play && going != null && going.Server == server ? " Enter " + going.Where + ", where " + going.Name + " waits." : ""), false);
                if (play) going = null;
            }
            catch (Problem e) { Say(e.Message, true); }
            catch (Exception e) { Say("That did not work: " + e.Message, true); }
            busy = false;
            Draw();
        }

        /// Where to play: what was chosen here, or else what PPSSPP is set to.
        string Where
        {
            get
            {
                var set = core.Store.Server;
                if (string.IsNullOrEmpty(set)) set = core.Ppsspp.Ini == null ? "" : core.Ppsspp.Get(Seen, "Network", "proAdhocServer").ToLowerInvariant();
                if (set == "") return null;
                return set == "localhost" || core.Networks.Any(n => n.Addresses.Any(a => a.ToString() == set)) ? Core.Self : set;
            }
        }

        // ---- Adding a server

        int step;
        Server probed;
        void Adding()
        {
            Click("AddServer", () => { probed = null; foreach (var n in new[] { "WizardHost", "WizardReport", "WizardName" }) Find<TextBox>(n).Text = ""; Step(1); });
            Click("WizardCancel", () => Step(0));
            Click("WizardBack", () => Step(step - 1));
            Click("WizardNext", Next);
            Click("WizardCheck", () => Probe(Find<TextBox>("WizardReport").Text));
            Find<Grid>("Wizard").PreviewKeyDown += (o, e) =>
            {
                if (e.Key == Key.Escape) { Step(0); e.Handled = true; }
                if (e.Key == Key.Enter && e.OriginalSource is TextBox) { Next(); e.Handled = true; }
            };
        }

        void Next()
        {
            if (step == 1) Probe("");
            else if (step == 2) Step(3);
            else if (step == 3)
            {
                var host = probed.Host;
                core.Add(probed, Find<TextBox>("WizardName").Text);
                Step(0);
                Draw();
                Find<ListBox>("Servers").SelectedItem = servers.FirstOrDefault(r => r.Key == host);
                Say(host + " is in your list.", false);
            }
        }

        async void Probe(string report)
        {
            Text("WizardSay").Foreground = dust;
            Text("WizardSay").Text = "Asking the server…";
            Find<Button>("WizardNext").IsEnabled = Find<Button>("WizardCheck").IsEnabled = false;
            try
            {
                var host = step == 1 ? Find<TextBox>("WizardHost").Text : probed.Host;
                var found = await Core.Probe(host, report);
                if (step == 0) return;
                probed = found;
                Step(2);
            }
            catch (Exception e) { Text("WizardSay").Foreground = ember; Text("WizardSay").Text = e is Problem ? e.Message : "That did not work: " + e.Message; }
            finally { Find<Button>("WizardNext").IsEnabled = Find<Button>("WizardCheck").IsEnabled = true; }
        }

        internal void Step(int to)
        {
            step = to;
            Find<Grid>("Wizard").Visibility = to == 0 ? Visibility.Collapsed : Visibility.Visible;
            if (to == 0) { Find<Button>("AddServer").Focus(); return; }
            for (int i = 1; i < 4; i++) Find<StackPanel>("Wizard" + i).Visibility = i == to ? Visibility.Visible : Visibility.Collapsed;
            Text("WizardStep").Text = "Step " + to + " of 3";
            Text("WizardTitle").Text = new[] { "Which server?", "Does it answer?", "What do you call it?" }[to - 1];
            Text("WizardSay").Text = "";
            Find<Button>("WizardBack").Visibility = to == 1 ? Visibility.Collapsed : Visibility.Visible;
            Find<Button>("WizardNext").Content = to == 3 ? "Add it" : "Next";
            if (to == 2)
            {
                Text("WizardAnswer").Text = probed.Up ? probed.Host + " answers in " + probed.Ms + " ms." : probed.Host + " does not answer now. You can add it anyway, and MHX keeps asking.";
                Text("WizardAnswer").Foreground = probed.Up ? jade : ember;
                Text("WizardData").Text = probed.Reports ? "Its live data was found: " + Many(probed.Everybody, "player") + " in all games, " + Many(Game.All.Sum(g => probed.Hunters(g.Key)), "hunter") + "." : "No live data was found at the usual places.";
                Find<TextBox>("WizardReport").Text = probed.Report;
            }
            if (to == 3) Text("WizardSum").Text = probed.Host + (probed.Reports ? ", with live data" : ", asked directly");
            Window.Dispatcher.BeginInvoke(new Action(() => Find<TextBox>(new[] { "WizardHost", "WizardReport", "WizardName" }[to - 1]).Focus()), System.Windows.Threading.DispatcherPriority.Input);
        }

        // ---- Keys and the controller

        TabControl Tabs { get { return Find<TabControl>("Tabs"); } }
        void Turn(int by) { if (step == 0) Tabs.SelectedIndex = (Tabs.SelectedIndex + by + Tabs.Items.Count) % Tabs.Items.Count; }

        void Keys()
        {
            Tabs.SelectionChanged += (o, e) => { if (e.OriginalSource == Tabs && Window.IsActive) Look.Tick(); };
            Window.PreviewKeyDown += (o, e) =>
            {
                if (step != 0) return;
                bool writing = Keyboard.FocusedElement is TextBox && !((TextBox)Keyboard.FocusedElement).IsReadOnly;
                e.Handled = true;
                if (e.Key == Key.F5) core.RefreshAll();
                else if (e.Key == Key.F9) { if (Find<Button>("Play").IsEnabled) Go(true); }
                else if (e.Key == Key.Q && !writing) Turn(-1);
                else if (e.Key == Key.E && !writing) Turn(1);
                else if (e.Key == Key.Enter && Keyboard.FocusedElement is ListBoxItem) Press(Keyboard.FocusedElement);
                else e.Handled = false;
            };
            var watch = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromMilliseconds(33) };
            bool had = false;
            watch.Tick += (o, e) =>
            {
                if (!Window.IsActive) return;
                var keys = pad.Pressed();
                if (pad.There != had)
                {
                    had = pad.There;
                    Text("KeyTabs").Text = had ? "L R" : "Q E"; Text("KeyPick").Text = had ? "A" : "Enter"; Text("KeyFresh").Text = had ? "Y" : "F5"; Text("KeyPlay").Text = had ? "Start" : "F9";
                }
                if (keys == 0) return;
                if ((keys & Pad.Key.L) != 0) Turn(-1);
                if ((keys & Pad.Key.R) != 0) Turn(1);
                if ((keys & Pad.Key.Y) != 0) core.RefreshAll();
                if ((keys & Pad.Key.Start) != 0 && step == 0 && Find<Button>("Play").IsEnabled) Go(true);
                if ((keys & Pad.Key.A) != 0) Press(Keyboard.FocusedElement);
                if ((keys & Pad.Key.B) != 0) Send(Key.Escape);
                foreach (var way in new[] { Tuple.Create(Pad.Key.Up, Key.Up), Tuple.Create(Pad.Key.Down, Key.Down), Tuple.Create(Pad.Key.Left, Key.Left), Tuple.Create(Pad.Key.Right, Key.Right) })
                    if ((keys & way.Item1) != 0) Send(way.Item2);
            };
            watch.Start();
        }

        /// As if the key had been pressed on the keyboard.
        void Send(Key key)
        {
            var from = PresentationSource.FromVisual(Window);
            if (Keyboard.FocusedElement == null || Keyboard.FocusedElement == Window) Tabs.MoveFocus(new TraversalRequest(FocusNavigationDirection.First));
            else if (from != null) InputManager.Current.ProcessInput(new KeyEventArgs(Keyboard.PrimaryDevice, from, Environment.TickCount, key) { RoutedEvent = Keyboard.KeyDownEvent });
        }

        /// Does what a click on it would do.
        void Press(IInputElement what)
        {
            var toggle = what as System.Windows.Controls.Primitives.ToggleButton;
            var button = what as System.Windows.Controls.Primitives.ButtonBase;
            var line = what as ListBoxItem;
            var box = what as ComboBox;
            if (toggle != null) toggle.IsChecked = toggle.IsChecked != true;
            if (button != null) { if (button.IsEnabled) button.RaiseEvent(new RoutedEventArgs(System.Windows.Controls.Primitives.ButtonBase.ClickEvent)); }
            else if (what is ComboBoxItem) Send(Key.Enter);
            else if (box != null) box.IsDropDownOpen = !box.IsDropDownOpen;
            else if (line != null && line.DataContext is GameRow) Find<Button>("Play").Focus();
            else if (line != null && line.DataContext is FlareRow) Join(PickedFlare);
            else if (line != null && line.DataContext is ServerRow) PlayAt(((ServerRow)line.DataContext).Host);
        }

        // ---- Drawing

        static string Many(int n, string what) { return n + " " + what + (n == 1 ? "" : "s"); }
        static string Clock(DateTime t) { return t.ToString("HH:mm"); }

        public void Draw()
        {
            if (drawing) return;
            drawing = true;
            try { DrawOnline(); DrawSos(); DrawLocal(); DrawGames(); DrawLog(); DrawPlay(); }
            finally { drawing = false; }
        }

        void DrawOnline()
        {
            var game = Seen;
            Fill<ViewRow>(views, Game.All.Select(g => g.Key), (r, i) =>
            {
                int n = core.Public.Where(s => s.Up).Sum(s => s.Hunters(r.Key));
                r.Name = Game.All[i].Short; r.Count = n.ToString(); r.Color = n > 0 ? jade : dust;
                r.Told(r.Count);
            });
            Find<ListBox>("Views").SelectedItem = views.First(r => r.Key == game.Key);
            int all = core.Public.Where(s => s.Up).Sum(s => s.Hunters(game.Key));
            Text("OnlineCount").Text = all > 0 ? all.ToString() : "";
            Text("Asked").Text = core.Asking && core.Asked == DateTime.MinValue ? "Asking the servers…" : core.Asked == DateTime.MinValue ? "" : "As of " + Clock(core.Asked);

            foreach (var by in new[] { "Name", "Ping", "Hunters", "All" }) { var b = Find<Button>("By" + by); b.Content = (by == "Name" ? "Server" : by == "All" ? "All games" : by) + (by == order ? (by == "Name" || by == "Ping" ? " \u25B2" : " \u25BC") : ""); b.Foreground = by == order ? amber : dust; }
            var first = core.Public.OrderByDescending(s => s.Up);
            first = order == "Name" ? first.ThenBy(s => s.Name, StringComparer.CurrentCultureIgnoreCase) : order == "Ping" ? first.ThenBy(s => s.Ms) : order == "All" ? first.ThenByDescending(s => s.Everybody) : first;
            var sorted = first.ThenByDescending(s => s.Up ? s.Hunters(game.Key) : 0).ThenByDescending(s => s.Custom).ThenBy(s => s.Up ? s.Ms / 40 : 0).ThenBy(s => s.Name).ToArray();
            var at = Where;
            Fill<ServerRow>(servers, sorted.Select(s => s.Host), (r, i) =>
            {
                var s = sorted[i];
                int n = s.Hunters(game.Key);
                r.Title = s.Name; r.Host = s.Host; r.Place = s.Place; r.Mark = s.Host == at ? "Chosen" : "";
                r.Ping = s.Up ? s.Ms + " ms" : core.Asked == DateTime.MinValue ? "" : "No answer"; r.PingColor = !s.Up ? dust : Speed(s.Ms);
                r.Hunters = s.Up ? n.ToString() : ""; r.HuntersColor = n > 0 ? jade : dust;
                r.Everybody = s.Up && s.Everybody >= 0 ? s.Everybody.ToString() : "";
                int[] past;
                List<int> list;
                lock (s) past = s.Before.TryGetValue(game.Key, out list) ? list.ToArray() : new int[0];
                r.Line = Curve(past);
                r.Told(r.Title + r.Mark + r.Ping + "|" + r.Hunters + "|" + r.Everybody + "|" + string.Join(",", past));
            });
            var box = Find<ListBox>("Servers");
            if (box.SelectedItem == null && servers.Count > 0) box.SelectedItem = servers.FirstOrDefault(r => r.Key == at) ?? servers[0];

            var p = Picked;
            Find<WrapPanel>("PickedButtons").IsEnabled = p != null;
            Find<Button>("RemoveServer").Visibility = p != null && p.Custom ? Visibility.Visible : Visibility.Collapsed;
            Text("PickedName").Text = p == null ? "Choose a server" : p.Name;
            Text("PickedHost").Text = p == null ? "" : p.Host + (p.Place == "" ? "" : ", " + p.Place);
            Text("PickedHunters").Text = p == null || !p.Up || !p.Reports ? "\u2013" : p.Hunters(game.Key).ToString(); Text("PickedHunters").Foreground = p != null && p.Up && p.Hunters(game.Key) > 0 ? jade : dust;
            Text("PickedPing").Text = p == null || !p.Up ? "\u2013" : p.Ms.ToString(); Text("PickedPing").Foreground = p == null || !p.Up ? dust : Speed(p.Ms);
            Text("PickedAll").Text = p == null || !p.Up || p.Everybody < 0 ? "\u2013" : p.Everybody.ToString();
            if (p == null) { Text("PickedAbout").Text = ""; Find<ItemsControl>("PickedHalls").ItemsSource = null; halls = ""; return; }
            Hall[] open;
            p.Halls.TryGetValue(game.Key, out open);
            open = open ?? new Hall[0];
            int secret = open.Count(h => h.Name == null);
            Text("PickedAbout").Text = !p.Up ? "No answer now." : !p.Reports ? "It answers, but does not say who is there." : (p.Hunters(game.Key) == 0 ? "Nobody plays " + game.Short + " here now." : Many(p.Hunters(game.Key), "hunter") + " in " + game.Short + ".") + (secret > 0 ? " " + Many(secret, "private hall") + " open." : "") + (p.Relay ? "\nIt passes the hunt on, so it works without opening ports." : "");
            Halls("PickedHalls", p, game, ref halls, 99);
        }

        Brush Speed(int ms) { return ms < 120 ? jade : ms < 250 ? amber : ember; }

        /// The open halls of a server with their places and names, drawn again only if somebody came or went.
        void Halls(string list, Server p, Game game, ref string last, int most)
        {
            Hall[] open = null;
            if (p != null && p.Up) p.Halls.TryGetValue(game.Key, out open);
            var rows = (open ?? new Hall[0]).Where(h => h.Name != null).OrderBy(h => h.Name == "Not in a hall").ThenBy(h => h.Name.Length).ThenBy(h => h.Name, StringComparer.Ordinal).Take(most)
                .Select(h => new HallRow { Name = h.Name, Count = h.Count.ToString(), Taken = h.Count, Places = game.Key == "F1" && h.Name != "Not in a hall" ? Visibility.Visible : Visibility.Collapsed, Names = h.Hunters }).ToArray(); // how many a hall takes is known only for Freedom
            var now = list + (p == null ? "" : p.Host) + string.Join("\n", rows.Select(r => r.Name + r.Count + string.Join(",", r.Names)));
            if (now == last) return;
            last = now;
            Find<ItemsControl>(list).ItemsSource = rows;
        }

        static PointCollection Curve(int[] values)
        {
            var points = new PointCollection();
            if (values.Length < 2) return points;
            int most = Math.Max(1, values.Max());
            for (int i = 0; i < values.Length; i++) points.Add(new Point(i * 94.0 / (values.Length - 1) + 1, 24 - values[i] * 22.0 / most));
            points.Freeze();
            return points;
        }

        void DrawLocal()
        {
            bool on = core.Store.Hosting;
            var open = core.Host.Open;
            var who = core.Host.People();
            Find<CheckBox>("Hosting").IsChecked = on;
            Text("HostingAbout").Text = !on ? "Off. Switch it on, and phones and PCs in your networks find this PC. It needs no internet, and the game can stay closed here."
                : open.Length == 0 ? "Waiting for a network." : "On. It is found at " + string.Join(" and ", open) + ".";
            Find<FrameworkElement>("Door").Visibility = on && core.Shut.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
            Text("DoorAbout").Text = "The Windows Firewall keeps guests away from " + string.Join(" and ", core.Shut) + " in some of your networks, cable or Wi-Fi.";
            bool own = core.Hotspot.On;
            var there = core.HotspotAddress;
            if (core.Hotspot.Problem != "") wifiAsked = false;
            Find<CheckBox>("OwnWifi").IsChecked = own || wifiAsked;
            Text("OwnWifiAbout").Text = core.Hotspot.Problem != "" ? core.Hotspot.Problem : own ? "On. Join this Wi-Fi with the phones. It has no internet, so stay connected if the phone asks." : wifiAsked ? "Opening…"
                : "For phones when this PC is on a cable, when they do not see each other, or with no network at all.";
            Text("OwnWifiAbout").Foreground = core.Hotspot.Problem != "" ? ember : dust;
            Find<FrameworkElement>("OwnWifiCard").Visibility = own ? Visibility.Visible : Visibility.Collapsed;
            Find<TextBox>("WifiName").Text = core.Store.HotspotName ?? ""; Find<TextBox>("WifiPassword").Text = core.Store.HotspotPassword ?? "";
            Text("LocalCount").Text = who.Length > 0 ? who.Length.ToString() : "";
            Fill<NetRow>(nets, core.Networks.Select(n => n.Id), (r, i) =>
            {
                var n = core.Networks[i];
                var kind = new[] { "Ethernet", "Wi-Fi", "Hotspot of this PC", "VPN", "Virtual machines" }[(int)n.Kind];
                r.Title = kind + (n.Name == kind ? "" : ", " + n.Name) + (n.Main ? ", used first" : ""); r.Device = n.Device; r.Label = "Offer the server in " + kind;
                r.Icon = new[] { "\uE839", "\uE701", "\uE88A", "\uE705", "\uE977" }[(int)n.Kind];
                r.Up = n.Up; r.Fade = n.Up ? 1 : .6; r.Color = !n.Up ? dust : core.Offers(n) ? jade : bone; r.Now = core.Offers(n);
                r.Turn = v => { core.Store.Networks[n.Id] = v; core.Keep(); Away(core.LookAtNetworks); };
                r.Addresses = n.Up ? n.Addresses.Select(a =>
                {
                    string why, ip = a.ToString();
                    bool bad = core.Host.Problems.TryGetValue(ip, out why), listens = open.Contains(ip);
                    return new AddressRow { Ip = ip, State = bad ? why : listens ? "Server on" : "", Color = bad ? ember : jade };
                }).ToArray() : new AddressRow[0];
                if (!n.Up) r.Device = n.Kind == Kind.Ethernet ? "No cable" : "Not connected";
                r.Told(r.Title + r.Device + r.Now + r.Up + string.Join(",", r.Addresses.Select(a => a.Ip + a.State)));
            });

            Text("PeopleTitle").Text = who.Length == 0 ? "Hunters here" : Many(who.Length, "hunter") + " here";
            Find<StackPanel>("Steps").Visibility = who.Length == 0 ? Visibility.Visible : Visibility.Collapsed;
            Text("Step1").Text = "1.  In PPSSPP, open Settings, Networking. Enable networking and add the ad hoc server " + (there != "" ? there : open.FirstOrDefault() ?? (core.Best == "" ? "of this PC" : core.Best)) + (there != "" ? " (for phones in the Wi-Fi " + core.Store.HotspotName + ")" : open.Length > 1 ? " (or the one of your network)" : "") + ".";
            Fill<PersonRow>(people, who.Select((p, i) => p.Ip + p.Name + "#" + who.Take(i).Count(o => o.Ip == p.Ip && o.Name == p.Name)), (r, i) =>
            {
                var p = who[i];
                r.Name = p.Name; r.Where = (p.Game == null ? "" : p.Game.Short + ", ") + p.Hall; r.Ip = core.Networks.Any(n => n.Addresses.Any(a => a.ToString() == p.Ip)) ? "This PC" : p.Ip;
                r.Warning = p.Twin ? "Same MAC address as another device. Change it in PPSSPP under Networking, or you cannot hunt together." : "Does not use this server's relay, so hunts with others will not work. Start the game there with MHX 1.3, or tick “Relay server mode” in PPSSPP under Networking."; r.Warned = p.Twin || p.Direct ? Visibility.Visible : Visibility.Collapsed;
                r.Told(r.Name + r.Where + r.Ip + r.Warned + r.Warning);
            });

            var near = core.Local;
            Text("Searched").Text = core.Searching && near.Length == 0 ? "Searching every address of your networks…" : near.Length > 0 ? "" : core.Searched == DateTime.MinValue ? "" : "None at " + Clock(core.Searched) + ". MHX keeps looking.";
            Fill<ServerRow>(around, near.Select(s => s.Host), (r, i) =>
            {
                var s = near[i];
                var said = Game.All.Where(g => s.Hunters(g.Key) > 0).Select(g => g.Short + ": " + string.Join("; ", s.Halls[g.Key].Where(h => h.Name != null).Select(h => h.Name + (h.Hunters.Length > 0 ? " (" + string.Join(", ", h.Hunters) + ")" : "")))).ToArray();
                r.Host = s.Host; r.Title = said.Length == 0 ? "Nobody is in a hall" : string.Join("\n", said); r.Place = s.Ms + " ms, found from " + s.Found; r.Everybody = Game.All.Sum(g => s.Hunters(g.Key)).ToString();
                r.Told(r.Title + r.Place + r.Everybody);
            });
        }

        void DrawGames()
        {
            Fill<GameRow>(games, Game.All.Select(g => g.Key), (r, i) =>
            {
                var game = Game.All[i];
                var mine = Copies(game);
                r.Title = game.Name; r.Name = game.Short; r.Fade = mine.Length > 0 ? 1 : .45;
                r.Tail = mine.Length == 0 ? "Not here yet" : mine.Length > 1 ? mine.Length + " versions" : About(mine[0]);
                if (r.Icon == null) r.Icon = Look.Title(game.Key);
                r.Told(r.Tail);
            });
            var game0 = Seen;
            var row = (GameRow)games.First(r => r.Key == game0.Key);
            var chosen = Chosen;
            var copies = Copies(game0);
            Find<ListBox>("Library").SelectedItem = row;
            Fill<CopyRow>(versions, copies.Select(g => g.File), (r, i) =>
            {
                var g = copies[i];
                r.Title = g.Mod != "" ? g.Mod : "Original";
                r.Tail = string.Join(", ", new[] { i == 0 && g.Mod != "" && copies.Length > 1 ? "newest" : "", g.Region, copies.Count(o => o.Mod == g.Mod && o.Region == g.Region) > 1 ? Path.GetFileName(g.File) : "" }.Where(t => t != ""));
                r.File = g.File;
                r.Told(r.Title + r.Tail);
            });
            Find<ComboBox>("Version").SelectedItem = chosen == null ? null : versions.First(r => r.Key == chosen.File);
            Find<ComboBox>("Version").ToolTip = chosen == null ? null : chosen.File;
            Find<StackPanel>("Ready").Visibility = chosen != null ? Visibility.Visible : Visibility.Collapsed;
            Find<StackPanel>("Missing").Visibility = chosen == null ? Visibility.Visible : Visibility.Collapsed;
            Find<Image>("Backdrop").Source = Find<Image>("Cover").Source = row.Icon;
            var newest = core.Newest;
            var had = copies.Length == 0 ? new Version(0, 0) : Number(copies[0]);
            bool wanted = newest != null && had < newest.Number;
            Find<StackPanel>("ForgePart").Visibility = game0.Key == "F1" ? Visibility.Visible : Visibility.Collapsed;
            Find<Button>("Forge").Style = (Style)Window.FindResource(wanted ? "Go" : "Quiet");
            Text("ForgeName").Text = newest == null ? (had.Major > 0 ? "Patch it again" : "Patch my game") : wanted ? (had.Major > 0 ? "Update to " : "Get ") + "MHF1X " + newest.Name : "Patch it again";
            Find<Button>("CheckPatch").IsEnabled = Find<Button>("CheckApp").IsEnabled = !core.Checking;
            Find<Button>("GetApp").Visibility = core.Old ? Visibility.Visible : Visibility.Collapsed;
            Text("GetAppName").Text = "MHX " + core.NewestApp + " is out";
            Text("AppAbout").Text = core.Checking ? "Asking the website." : core.NewestApp == null ? "The website does not answer." : core.Old ? "MHX " + core.NewestApp + " is out." : "You have the newest.";
            Text("ForgeAbout").Text = newest == null ? (core.Checking ? "Asking for the newest patch." : "The website does not answer.") : !wanted ? "You have the newest, " + newest.Name + "." : copies.Any(Patch.Fits) ? "Made from your original ISO." : copies.Any(Patch.Again) ? "Made from the game you have." : "Choose your ISO, USA: the original or one with MHF1X.";
            Find<Button>("DeleteFile").Visibility = chosen != null && chosen.Made ? Visibility.Visible : Visibility.Collapsed;
            if (box == "run") Box("run");
            Text("CoverName").Text = row.Title;
            int online = core.Public.Where(p => p.Up).Sum(p => p.Hunters(game0.Key));
            Text("CoverAbout").Text = core.Asked == DateTime.MinValue ? "" : online == 0 ? "Nobody online now" : Many(online, "hunter") + " online now";
            Fill<ViewRow>(busiest, core.Public.Where(p => p.Up && p.Hunters(game0.Key) > 0).OrderByDescending(p => p.Hunters(game0.Key)).Take(4).Select(p => p.Host), (r, i) =>
            {
                var p = core.Public.First(o => o.Host == r.Key);
                r.Name = p.Name; r.Count = p.Hunters(game0.Key).ToString();
                r.Told(r.Name + r.Count);
            });
            Text("ProgramPath").Text = core.Ppsspp.Program ?? "Not found. Choose PPSSPPWindows64.exe.";
            Text("IniPath").Text = core.Ppsspp.Ini ?? "Not found. Choose ppsspp.ini in PSP\\SYSTEM of PPSSPP's memory stick.";
            Find<CheckBox>("Tell").IsChecked = core.Store.Tell;
            Find<CheckBox>("Stay").IsChecked = core.Store.Stay;
            Find<CheckBox>("Sounds").IsChecked = core.Store.Sounds;
        }

        static string About(Copy g) { return (g.Mod != "" ? g.Mod + ", " : "") + g.Region; }

        void DrawLog()
        {
            Entry[] all;
            lock (core.Log) all = core.Log.Where(e => e.Game == null || e.Game == Seen.Key).Take(200).ToArray();
            Text("LogAbout").Text = all.Length == 0 ? "Who comes and goes in " + Seen.Short + " is written down here while MHX runs." : "Who came and left in " + Seen.Short + ", since MHX was started.";
            var now = Seen.Key + all.Length + (all.Length > 0 ? all[0].At.Ticks.ToString() : "");
            if (now == logged) return;
            logged = now;
            Find<ListBox>("LogList").ItemsSource = all.Select(e => new LogRow { Time = Clock(e.At), Text = e.Text, Where = e.Where, Color = e.Came ? bone : dust, WhereColor = e.Local ? amber : dust }).ToArray();
        }

        void DrawPlay()
        {
            var at = Where;
            var known = new List<Tuple<string, string, string>>();
            if (core.Networks.Any(n => n.Up)) known.Add(Tuple.Create(Core.Self, "This PC", core.Best));
            known.AddRange(core.Local.Select(s => Tuple.Create(s.Host, s.Host, "around you")));
            known.AddRange(core.Public.Where(s => s.Up || s.Host == at).OrderByDescending(s => s.Hunters(Seen.Key)).Select(s => Tuple.Create(s.Host, s.Name, Many(s.Hunters(Seen.Key), "hunter"))));
            if (at != null && known.All(k => k.Item1 != at)) known.Add(Tuple.Create(at, at == Core.Self ? "This PC" : at, at == Core.Self ? "no network" : ""));
            known = known.GroupBy(k => k.Item1).Select(g => g.First()).ToList();
            Fill<ServerRow>(places, known.Select(k => k.Item1), (r, i) => { r.Title = known[i].Item2; r.Tail = known[i].Item3; r.Told(r.Title + r.Tail); });
            Find<ComboBox>("PlayOn").SelectedItem = places.FirstOrDefault(r => r.Key == at);
            var here = at == null || at == Core.Self ? null : core.Public.Concat(core.Local).FirstOrDefault(s => s.Host == at);
            var state = Text("PlaceState");
            state.Foreground = at == Core.Self || here != null && here.Up ? jade : dust;
            state.Text = at == null ? "Choose where to play." : at == Core.Self ? "Others in your network join you at " + (core.Best == "" ? "no address yet" : core.Best) + "." : here == null ? at : !here.Up ? "No answer now." : here.Ms + " ms" + (here.Reports ? ", " + Many(here.Hunters(Seen.Key), "hunter") + " in " + Seen.Short : "");
            Halls("PlaceHalls", here, Seen, ref placeHalls, 3);
            var nick = Find<TextBox>("Nick");
            if (!typed && !nick.IsKeyboardFocused) nick.Text = core.Ppsspp.Ini == null ? "" : core.Ppsspp.Get(Seen, "SystemParam", "NickName");
            bool can = !busy && !core.Running && core.Ppsspp.Ini != null;
            Find<Button>("Save").IsEnabled = can;
            Find<Button>("Play").IsEnabled = can && core.Ppsspp.Program != null && Chosen != null;
            var why = core.Running ? "PPSSPP is open. Save in the game and close it before you change the server or the name here." : core.Ppsspp.Program == null || core.Ppsspp.Ini == null ? "PPSSPP was not found. Choose it under Settings." : Chosen == null && core.Asked != DateTime.MinValue ? "Add your ISO, or open it in PPSSPP once." : "";
            var say = Text("Say");
            if (why != "") { say.Text = why; say.Foreground = ember; say.Tag = "why"; }
            else if (say.Tag != null) { say.Text = ""; say.Tag = null; }
        }
    }
}
