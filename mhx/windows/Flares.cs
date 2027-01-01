// The page of the SOS flares, and the notice at the corner of the screen.
using System;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;

namespace Mhx
{
    public class FlareRow : Row
    {
        public string Title { get; set; } public string Rank { get; set; } public string Who { get; set; } public string Where { get; set; } public string Places { get; set; } public string Coming { get; set; }
        public int Taken { get; set; } public Brush Color { get; set; } public Visibility Ranked { get; set; } public Visibility Signal { get; set; } public Visibility Tent { get; set; }
    }

    partial class View
    {
        Flare going;                        // where the hunter said they would go

        void Sos()
        {
            Find<ListBox>("Flares").ItemsSource = flares;
            Find<ListBox>("Flares").SelectionChanged += (o, e) => { if (!drawing) Draw(); };
            Find<ListBox>("Flares").MouseDoubleClick += (o, e) => Join(PickedFlare);
            Click("JoinFlare", () => Join(PickedFlare));
            Click("CopyFlare", () => { if (PickedFlare != null) Copy(PickedFlare.Server); });
            Click("FlareQuest", () => { var q = PickedFlare == null ? null : core.Sos.QuestOf(PickedFlare); if (q != null && System.Text.RegularExpressions.Regex.IsMatch(q.Slug ?? "", @"\A[a-z0-9-]+\z")) Open(Website + "quests/" + q.Slug + "/"); });
            Click("RefreshSos", core.HearAgain);
            var tell = Find<CheckBox>("TellFlares");
            tell.Click += (o, e) => { core.Store.Flares = tell.IsChecked == true; core.Keep(); };
            foreach (var rank in new[] { "All ranks", "Low Rank", "High Rank", "G Rank" }) Find<ComboBox>("FlaresRank").Items.Add(rank);
            Find<ComboBox>("FlaresRank").SelectionChanged += (o, e) => { if (drawing) return; core.Store.FlaresRank = Ranks[Math.Max(0, Find<ComboBox>("FlaresRank").SelectedIndex)]; core.Keep(); };
            var quiet = Find<CheckBox>("QuietFlares");
            quiet.Click += (o, e) => { core.Store.FlaresQuiet = quiet.IsChecked == true; core.Keep(); };
        }

        Flare PickedFlare { get { var row = Find<ListBox>("Flares").SelectedItem as FlareRow; return row == null ? null : core.Sos.All.FirstOrDefault(f => f.Id == row.Key); } }

        /// Tells them, chooses their server, and leaves the start to the hunter: PPSSPP may be open with a game that is not saved.
        internal void Join(Flare flare)
        {
            if (flare == null || !flare.Open) return;
            if (Seen.Key != "F1") Choose(Game.ByKey("F1"));
            going = flare;
            PlayAt(flare.Server);
            Say((flare.IsHunt ? "The hunt is in " : flare.Name + " waits in ") + flare.Where + ". Press Play, then enter that hall.", false);
            if (!flare.IsHunt) Task.Run(() => { try { core.Sos.Come(flare); } catch (Exception) { } }); // only a courtesy
        }

        // ---- Drawing

        static string Ago(DateTime at) { int m = (int)(DateTime.UtcNow - at).TotalMinutes; return m < 1 ? "just now" : m + " min ago"; }
        Brush RankInk(Quest q, Flare f) { var r = q != null ? q.Rank : f.Rank; return r == "G Rank" || r == "g" ? ember : r == "High Rank" || r == "high" ? amber : bone; }

        static string HuntState(Flare f) { return f.Hunters >= f.Size ? "All places are taken" : !f.Open ? "Too late to join, 10 minutes or less left" : f.Left == null ? "Waiting in the hall" : "In the quest, " + Many(f.Left.Value, "minute") + " left"; }

        void DrawSos()
        {
            var sos = core.Sos;
            var all = sos.All;
            int calls = sos.Flares.Length;
            Text("SosCount").Text = calls > 0 ? calls.ToString() : "";
            Text("SosLive").Text = sos.Live ? "Live" : all.Length > 0 ? "Connection lost. This list may be old." : "Connecting\u2026";
            Text("SosLive").Foreground = sos.Live ? jade : dust;
            Find<FrameworkElement>("NoFlares").Visibility = all.Length == 0 ? Visibility.Visible : Visibility.Collapsed;
            Find<CheckBox>("TellFlares").IsChecked = core.Store.Flares;
            Find<CheckBox>("QuietFlares").IsChecked = core.Store.FlaresQuiet;
            Find<ComboBox>("FlaresRank").SelectedIndex = Math.Max(0, Array.IndexOf(Ranks, core.Store.FlaresRank ?? ""));
            Fill<FlareRow>(flares, all.Select(f => f.Id), (r, i) =>
            {
                var f = all[i];
                var q = sos.QuestOf(f);
                r.Title = q != null ? q.Name : f.Quest != null ? "Quest " + f.Quest : "Any quest";
                r.Rank = q != null ? q.Rank + " " + q.Stars + "\u2605" : f.Rank == "low" ? "Low Rank" : f.Rank == "high" ? "High Rank" : f.Rank == "g" ? "G Rank" : ""; r.Ranked = r.Rank == "" ? Visibility.Collapsed : Visibility.Visible;
                r.Color = RankInk(q, f);
                r.Who = f.IsHunt ? (f.Names.Length > 0 ? f.Names[0] + ", " + char.ToLowerInvariant(HuntState(f)[0]) + HuntState(f).Substring(1) : HuntState(f)) : f.Name + ", " + Ago(f.At) + (f.Stage == "quest" ? ", in the quest" : "");
                r.Where = f.Where + ", " + f.Server;
                r.Taken = f.IsHunt ? f.Hunters : 4 - f.Free; r.Places = f.IsHunt ? f.Hunters + " of " + Many(f.Size, "hunter") : Many(f.Free, "place") + " free"; r.Coming = f.Coming > 0 ? f.Coming + " on the way" : "";
                r.Signal = f.IsHunt ? Visibility.Collapsed : Visibility.Visible; r.Tent = f.IsHunt ? Visibility.Visible : Visibility.Collapsed;
                r.Told(r.Title + r.Rank + r.Who + r.Where + r.Places + r.Coming);
            });
            var list = Find<ListBox>("Flares");
            if (list.SelectedItem == null && flares.Count > 0) list.SelectedItem = flares[0];
            var p = PickedFlare;
            Find<FrameworkElement>("FlareSide").Visibility = p == null ? Visibility.Hidden : Visibility.Visible;
            if (p == null) return;
            var quest = sos.QuestOf(p);
            Text("FlareTitle").Text = quest != null ? quest.Name : "Any quest";
            Text("FlareRank").Text = quest != null ? quest.Rank + " " + quest.Stars + "\u2605, " + quest.Place : ""; Text("FlareRank").Foreground = RankInk(quest, p);
            Text("FlareGoal").Text = quest == null ? "No quest is chosen yet. Join the hall and decide together." : quest.Goal + (quest.Monsters != null && quest.Monsters.Length > 0 ? "\n" + string.Join(", ", quest.Monsters) : "");
            Text("FlareWho").Text = p.IsHunt ? p.Hunters + " of " + Many(p.Size, "hunter") : p.Name;
            var party = sos.Party(p);
            Text("FlareParty").Text = party; Text("FlareParty").Visibility = party == "" ? Visibility.Collapsed : Visibility.Visible;
            Text("FlareWhere").Text = p.Where;
            Text("FlareServer").Text = p.Server;
            Text("FlareStage").Text = !p.Open ? HuntState(p) : p.Stage == "quest" ? "They are hunting already" + (p.Left == null ? "" : ", " + Many(p.Left.Value, "minute") + " left") + ". If you all have MHF1X, you can still join, until the last 10 minutes." : "Waiting in the hall.";
            Text("FlareStage").Foreground = p.Open ? jade : ember;
            Find<Button>("FlareQuest").Visibility = quest != null ? Visibility.Visible : Visibility.Collapsed;
            Find<Button>("JoinFlare").Visibility = !p.Open ? Visibility.Collapsed : Visibility.Visible;
        }

        // ---- The notice at the corner of the screen

        static readonly string[] Ranks = { "", "low", "high", "g" };
        [System.Runtime.InteropServices.DllImport("shell32.dll")] static extern int SHQueryUserNotificationState(out int state);
        DateTime last = DateTime.MinValue;

        /// Is a notice welcome now? Not for a hunter who is playing, looks at MHX already, or was told a moment ago.
        internal bool Wants(Flare f)
        {
            int state;
            bool full = SHQueryUserNotificationState(out state) == 0 && (state == 3 || state == 4); // a game on the whole screen, or a presentation
            if (!Fits(f) || full || Window.IsActive || DateTime.UtcNow - last < TimeSpan.FromSeconds(20)) return false;
            last = DateTime.UtcNow;
            return true;
        }
        /// The hunter's own, fired in the game on this PC, is no news either.
        internal bool Fits(Flare f)
        {
            return core.Store.Flares && f.Name != Find<TextBox>("Nick").Text.Trim() && !(core.Store.FlaresQuiet && core.Running) && (string.IsNullOrEmpty(core.Store.FlaresRank) || f.Rank == null || f.Rank == core.Store.FlaresRank);
        }

        Window notice;
        /// Shown above other windows without taking the keyboard. The newest one takes the place of the one before.
        internal Window Notice(Flare f, Action open)
        {
            if (notice != null) notice.Close();
            var quest = core.Sos.QuestOf(f);
            var w = notice = new Window { WindowStyle = WindowStyle.None, AllowsTransparency = true, Background = Brushes.Transparent, ShowInTaskbar = false, ShowActivated = false, Topmost = true, Width = 400, SizeToContent = SizeToContent.Height, Title = "SOS", FontFamily = Look.Body, FontSize = 16, Foreground = bone };
            Func<string, Brush, double, TextBlock> line = (text, ink, size) => new TextBlock { Text = text, Foreground = ink, FontSize = size, TextWrapping = TextWrapping.Wrap };
            var words = new StackPanel { Margin = new Thickness(14, 0, 0, 0) };
            var title = line(quest != null ? quest.Name : "Any quest", (Brush)Ink("Gold"), 21);
            title.FontFamily = Look.Carved;
            words.Children.Add(line("SOS: " + f.Name + " needs help", bone, 16));
            words.Children.Add(title);
            if (quest != null) words.Children.Add(line(quest.Rank + " " + quest.Stars + "\u2605, " + quest.Place, RankInk(quest, f), 16));
            words.Children.Add(line(f.Where + ", " + Many(f.Free, "place") + " free", dust, 15));
            var join = new Button { Content = "Join", Style = (Style)Window.FindResource("Go"), MinHeight = 38, MinWidth = 110, Margin = new Thickness(0, 0, 8, 0) };
            var later = new Button { Content = "Not now", Style = (Style)Window.FindResource("Quiet"), MinHeight = 38 };
            var buttons = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 10, 0, 0) };
            buttons.Children.Add(join); buttons.Children.Add(later);
            words.Children.Add(buttons);
            var row = new DockPanel { Margin = new Thickness(16, 14, 16, 14) };
            var flame = new Viewbox { Width = 46, Height = 46, VerticalAlignment = VerticalAlignment.Top, Child = new System.Windows.Shapes.Path { Data = Geometry.Parse(Signal), Stroke = amber, StrokeThickness = 1.9, StrokeStartLineCap = PenLineCap.Round, StrokeEndLineCap = PenLineCap.Round, Width = 24, Height = 24 } };
            DockPanel.SetDock(flame, Dock.Left);
            row.Children.Add(flame); row.Children.Add(words);
            w.Content = new Cord { Stroke = amber, Child = row };
            join.Click += (o, e) => { w.Close(); open(); Join(core.Sos.Flares.FirstOrDefault(n => n.Id == f.Id) ?? f); };
            later.Click += (o, e) => w.Close();
            var close = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromSeconds(12) };
            close.Tick += (o, e) => { if (w.IsMouseOver) return; close.Stop(); var fade = new DoubleAnimation(0, TimeSpan.FromMilliseconds(250)); fade.Completed += (a, b) => w.Close(); w.BeginAnimation(UIElement.OpacityProperty, fade); };
            w.Closed += (o, e) => { close.Stop(); if (notice == w) notice = null; };
            w.Loaded += (o, e) =>
            {
                var at = SystemParameters.WorkArea;
                w.Top = at.Bottom - w.ActualHeight - 14;
                w.Left = at.Right - w.ActualWidth - 14;
                if (SystemParameters.ClientAreaAnimation) w.BeginAnimation(Window.LeftProperty, new DoubleAnimation(at.Right, w.Left, TimeSpan.FromMilliseconds(320)) { EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut }, FillBehavior = FillBehavior.Stop });
                close.Start();
            };
            return w;
        }
        internal const string Signal = "M12 5.6a2.4 2.4 0 1 0 0 4.8a2.4 2.4 0 1 0 0-4.8M12 1.5v1M6.6 3.4l.8 .8M17.4 3.4l-.8 .8M4.5 8.6h1.2M18.3 8.6h1.2M12 13c1 3 -1.5 4.5 -.5 9.5";
    }
}
