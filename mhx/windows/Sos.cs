// SOS flares: hunters who want help now, from every public server. The service and its contract are in sos/README.md.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.WebSockets;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

namespace Mhx
{
    public class Quest { public int Id, Stars; public string Slug, Name, Rank, Place, Goal; public string[] Monsters = new string[0]; }
    public class Flare
    {
        public string Id, Game, Server, Hall, Rank, Stage, Name, Mod;
        public int? Quest;
        public int Free, Coming;
        public long Since;
        public DateTime At { get { return new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddMilliseconds(Since); } }
        // Only of a quest that is simply there, without a call for help. Its hunters' game reports it
        public int Hunters, Size;
        public string[] Names = new string[0];                      // those whose names are known, the host first
        public long? Ends;                                          // null before they leave
        public bool IsHunt { get { return Size > 0; } }
        public int? Left { get { return Ends == null ? (int?)null : Math.Max(0, (int)(new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddMilliseconds(Ends.Value) - DateTime.UtcNow).TotalMinutes); } }
        /// Nobody may enter in the last ten minutes of a quest.
        public bool Open { get { return !IsHunt || Hunters < Size && (Left == null || Left >= 10); } }
        /// "Public, Hall C"
        public string Where { get { var g = Mhx.Game.ByKey(Game); return (g == null ? null : g.Hall(Hall ?? "")) ?? "A hall"; } }
    }

    class Sos
    {
#if TEST
        static readonly string Service = Environment.GetEnvironmentVariable("MHX_SOS") ?? "http://127.0.0.1:9";
#else
        const string Service = "https://sos.mhf1x.workers.dev";
#endif
#pragma warning disable 649 // filled from JSON
        class Note { public string Type, Id; public Flare Call, Hunt; public Flare[] Calls, Hunts; }
        class Reply { public Flare Call; public string Error, Text; }
#pragma warning restore 649

        public volatile Flare[] Flares = new Flare[0];              // newest first
        public volatile Flare[] Hunts = new Flare[0];               // quests with hunters, with or without a flare
        /// Everything to choose from: flares first, then the quests without one.
        public Flare[] All { get { var f = Flares; return f.Concat(Hunts.Where(h => !f.Any(o => o.Server == h.Server && o.Hall == h.Hall && o.Quest == h.Quest))).ToArray(); } }
        public Quest[] Quests = Known();
        public volatile bool Live;
        public event Action Changed = delegate { };
        public event Action<Flare> New = delegate { };
        int tries;
        volatile CancellationTokenSource line;                      // ends the connection of now

        static JavaScriptSerializer Json { get { return new JavaScriptSerializer { MaxJsonLength = 1 << 20, RecursionLimit = 20 }; } }
        /// "Anna (Host), Ben" of a quest, or of the quest that a flare was fired from. "" when nobody is named.
        public string Party(Flare f)
        {
            var hunt = f.IsHunt ? f : Hunts.FirstOrDefault(h => h.Server == f.Server && h.Hall == f.Hall && h.Quest == f.Quest);
            return hunt == null ? "" : string.Join(", ", hunt.Names.Select((n, i) => i == 0 ? n + " (Host)" : n));
        }
        public Quest QuestOf(Flare f) { return f.Quest == null ? null : Quests.FirstOrDefault(q => q.Id == f.Quest); }

        static Quest[] Known()
        {
            using (var from = new StreamReader(System.Reflection.Assembly.GetExecutingAssembly().GetManifestResourceStream("quests.json"), Encoding.UTF8)) return Json.Deserialize<Quest[]>(from.ReadToEnd());
        }

        // ---- Hearing of flares

        /// Stays connected until the connection ends, then says how long to wait before the next try.
        public async Task<int> Listen(CancellationToken stop)
        {
            using (var socket = new ClientWebSocket())
            using (var dead = CancellationTokenSource.CreateLinkedTokenSource(stop))
            {
                line = dead;
                try
                {
                    dead.CancelAfter(15000);
                    await socket.ConnectAsync(new Uri(Service.Replace("http", "ws") + "/v1/live?game=F1"), dead.Token);
                    var pinging = Ping(socket, dead.Token);
                    var room = new byte[4096];
                    var text = new MemoryStream();
                    while (true)
                    {
                        var got = await socket.ReceiveAsync(new ArraySegment<byte>(room), dead.Token);
                        if (got.MessageType == WebSocketMessageType.Close) break;
                        dead.CancelAfter(100000); // a ping is answered every 45 seconds
                        text.Write(room, 0, got.Count);
                        if (text.Length > 1 << 20) break;
                        if (!got.EndOfMessage) continue;
                        Take(Encoding.UTF8.GetString(text.ToArray()));
                        text.SetLength(0);
                    }
                }
                catch (Exception) { if (stop.IsCancellationRequested) throw new OperationCanceledException(); }
            }
            if (Live) tries = 0;
            Live = false;
            Changed();
            double wait = Math.Min(60000, 1000 * Math.Pow(2, Math.Min(tries++, 6)));
            return (int)(wait * (.5 + new Random().NextDouble() / 2)); // never all players at once
        }
        /// Ends the connection, for a new one.
        public void Again() { var l = line; if (l != null) try { l.Cancel(); } catch (ObjectDisposedException) { } }
        static async Task Ping(ClientWebSocket socket, CancellationToken stop)
        {
            try { while (true) { await Task.Delay(45000, stop); await socket.SendAsync(new ArraySegment<byte>(Encoding.UTF8.GetBytes("ping")), WebSocketMessageType.Text, true, stop); } }
            catch (Exception) { } // the listening one notices it too
        }

        internal void Take(string text)
        {
            if (text == "pong") return;
            var note = Json.Deserialize<Note>(text);
            if (note.Type == "all") { Flares = (note.Calls ?? new Flare[0]).Where(Good).ToArray(); Hunts = (note.Hunts ?? new Flare[0]).Where(GoodHunt).ToArray(); Live = true; }
            else if (note.Type == "call" && Good(note.Call))
            {
                var f = note.Call;
                bool had = Flares.Any(o => o.Id == f.Id);
                Flares = had ? Flares.Select(o => o.Id == f.Id ? f : o).ToArray() : new[] { f }.Concat(Flares).ToArray();
                if (!had) New(f);
            }
            else if (note.Type == "hunt" && GoodHunt(note.Hunt)) Hunts = Hunts.Any(o => o.Id == note.Hunt.Id) ? Hunts.Select(o => o.Id == note.Hunt.Id ? note.Hunt : o).ToArray() : new[] { note.Hunt }.Concat(Hunts).ToArray();
            else if (note.Type == "hunt-over") Hunts = Hunts.Where(o => o.Id != note.Id).ToArray();
            else if (note.Type == "gone")
            {
                Flares = Flares.Where(o => o.Id != note.Id).ToArray();
            }
            Changed();
        }
        /// Only what this window can show, and only servers with a proper name.
        static bool Good(Flare f) { return f != null && f.Id != null && f.Game == "F1" && Server.IsHost(f.Server ?? "") && f.Name != null && f.Free > 0 && f.Free < 4; }

        static bool GoodHunt(Flare f)
        {
            if (f == null || f.Id == null || f.Game != "F1" || !Server.IsHost(f.Server ?? "") || f.Quest == null || f.Size < 1 || f.Size > 4 || f.Hunters < 1 || f.Hunters > f.Size) return false;
            f.Names = (f.Names ?? new string[0]).Take(f.Hunters).Select(n => Server.Clean(n ?? "", 16)).ToArray();
            return true;
        }

        // ---- Answering. A flare is fired in the game alone: it knows the hall, the quest and the free places

        public void Come(Flare f) { Send("POST", "/v1/calls/" + f.Id + "/coming", new { }); }

        static Reply Send(string how, string path, object body)
        {
            try { return Json.Deserialize<Reply>(Ask(how, Service + path, body == null ? null : Json.Serialize(body), 1 << 16)); }
            catch (WebException e)
            {
                var answer = e.Response as HttpWebResponse;
                if (answer == null) throw new Problem("The SOS service does not answer. Is this PC online?");
                if (answer.StatusCode == HttpStatusCode.NotFound) throw new Problem("This flare has gone out.");
                Reply said = null;
                try { using (var from = new StreamReader(answer.GetResponseStream())) said = Json.Deserialize<Reply>(from.ReadToEnd()); } catch (Exception) { }
                throw new Problem(said == null || string.IsNullOrEmpty(said.Text) ? "That did not work. Try again soon." : said.Text);
            }
        }
        static string Ask(string how, string address, string body, int most)
        {
            var ask = (HttpWebRequest)WebRequest.Create(address);
            ask.Method = how;
            ask.Timeout = ask.ReadWriteTimeout = 8000;
            ask.UserAgent = "MHX";
            if (body != null)
            {
                var bytes = Encoding.UTF8.GetBytes(body);
                ask.ContentType = "application/json";
                ask.ContentLength = bytes.Length;
                using (var to = ask.GetRequestStream()) to.Write(bytes, 0, bytes.Length);
            }
            using (var answer = ask.GetResponse())
            using (var from = answer.GetResponseStream())
            {
                var all = new MemoryStream();
                var room = new byte[8192];
                int n;
                while ((n = from.Read(room, 0, room.Length)) > 0) { all.Write(room, 0, n); if (all.Length > most) throw new Problem("The answer is too long."); }
                return Encoding.UTF8.GetString(all.ToArray());
            }
        }
    }
}
