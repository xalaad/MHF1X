// MHX: finds PPSSPP and its ad hoc servers, runs one of its own for the networks of this PC, and starts the game.
// C# 5, for the compiler that every Windows has (mhx/windows/build.py).
using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Threading;
using System.Windows;
using Forms = System.Windows.Forms;

[assembly: AssemblyTitle("MHX")]
[assembly: AssemblyProduct("MHX")]
[assembly: AssemblyDescription("Monster Hunter on the PSP, online from one window")]
[assembly: AssemblyCompany("Aoratos")]
[assembly: AssemblyCopyright("Made by Aoratos, MIT License. https://github.com/xalaad/MHF1X")]
[assembly: AssemblyVersion("1.6.0.0")]

namespace Mhx
{
    static class App
    {
        [STAThread]
        static int Main(string[] args)
        {
            ServicePointManager.DefaultConnectionLimit = 64;
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12 | (SecurityProtocolType)12288; // and 1.3
            ThreadPool.SetMinThreads(64, 64);
#if TEST
            return Test.Run(args);
#else
            if (args.Length > 0 && args[0] == Firewall.Argument) return Firewall.Set(args); // started by MHX itself, with the rights for it
            bool first;
            using (new Mutex(true, @"Local\MHX", out first))
            using (var show = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\MHX-Show"))
            {
                if (!first) { show.Set(); return 0; } // it runs already: bring that one forward
                try { Run(show); return 0; }
                catch (Exception e) { MessageBox.Show(e.Message, "MHX"); return 1; }
            }
#endif
        }

        static void Run(EventWaitHandle show)
        {
            var app = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            var core = new Core();
            core.Load();
            var view = new View(core);
            var window = view.Window;
            bool leaving = false, told = false;
            Action open = () => { window.Show(); if (window.WindowState == WindowState.Minimized) window.WindowState = WindowState.Normal; window.Activate(); };
            using (var icon = Assembly.GetExecutingAssembly().GetManifestResourceStream("icon.ico"))
            using (var sign = new Forms.NotifyIcon { Icon = new System.Drawing.Icon(icon, Forms.SystemInformation.SmallIconSize), Text = "MHX", Visible = true })
            {
                Action leave = () => { leaving = true; window.Close(); app.Shutdown(); };
                sign.ContextMenu = new Forms.ContextMenu(new[] { new Forms.MenuItem("Open MHX", (o, e) => open()) { DefaultItem = true }, new Forms.MenuItem("Close, and stop the server", (o, e) => leave()) });
                sign.DoubleClick += (o, e) => open();
                sign.BalloonTipClicked += (o, e) => open();
                window.Closing += (o, e) =>
                {
                    if (leaving) return;
                    if (!((core.Store.Hosting || core.Hotspot.On || core.Store.Flares) && core.Store.Stay) && !core.Store.Tell) { leaving = true; app.Shutdown(); return; }
                    e.Cancel = true;
                    window.Hide();
                    if (!told) sign.ShowBalloonTip(5000, "MHX keeps running", core.Store.Hosting ? "Your server stays on. To stop it, right-click this icon." : "It tells you when a hunter " + (core.Store.Flares ? "fires an SOS flare" : "comes online") + ". To stop it, right-click this icon.", Forms.ToolTipIcon.Info);
                    told = true;
                };
                var last = DateTime.MinValue;
                core.News += news => window.Dispatcher.BeginInvoke(new Action(() =>
                {
                    var game = core.Games.FirstOrDefault(g => g.File == core.Store.Game) ?? core.Games.FirstOrDefault();
                    if (!core.Store.Tell || !news.Came || window.IsActive || DateTime.UtcNow - last < TimeSpan.FromSeconds(60) || news.Game != (game == null ? "F1" : game.Game.Key)) return;
                    last = DateTime.UtcNow;
                    sign.ShowBalloonTip(5000, news.Where, news.Text, Forms.ToolTipIcon.None);
                }));
                core.Sos.New += flare => window.Dispatcher.BeginInvoke(new Action(() => { if (view.Wants(flare)) { view.Notice(flare, open).Show(); Look.Call(); } }));
                core.Changed += () => window.Dispatcher.BeginInvoke(new Action(() =>
                {
                    int here = core.Host.People().Length;
                    sign.Text = !core.Store.Hosting ? "MHX" : core.Host.Open.Length == 0 ? "MHX: server waiting for a network" : "MHX: server on, " + here + (here == 1 ? " hunter" : " hunters");
                }));
                var listen = new Thread(() => { while (show.WaitOne()) window.Dispatcher.BeginInvoke(open); });
                listen.IsBackground = true;
                listen.Start();
                core.Watch();
                open();
                app.Run();
                core.End();
                sign.Visible = false;
            }
        }
    }
}
