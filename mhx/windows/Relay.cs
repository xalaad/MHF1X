// The relay: carries what the hunters' devices send each other during a hunt, on the port behind the server's. Every device only has
// to reach this PC, so a firewall or a weak way between two others cannot make one hunter stand still for the other. PPSSPP uses it
// for servers with "Relay server mode". Only guests of the server are served, and only within their hall. Everything runs on one thread.
//
// A device opens a connection for each of its data channels, and says first which (24 bytes): u32 kind, its address (6, and 2 empty),
// u16 port, the other's address and port. 0 and 4 are for packets to anybody: 14 bytes (address, u16 port, u32 size) and the data,
// with the receiver's address on the way here and the sender's on the way out. 1 waits for others: it is told their address and port.
// 2 connects to such a one, which then opens a 3. Both get the other's address and port, then u32 size and data go to and fro.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Threading;

namespace Mhx
{
    class Relay
    {
        const int Packets = 0, Waits = 1, Connects = 2, Accepts = 3, PacketsToo = 4, Unknown = -1;
        const int First = 24, PacketHead = 14, StreamHead = 4, LongestPacket = 20 * 1024, LongestPiece = 100 * 1024;
        const int Most = 400, MostPerGuest = 24, Patience = 5000;
        const int Late = 64 * 1024;         // of packets for one who does not keep up: newer ones are dropped, as in the air, or the lag would only grow
        const int TooMuch = 512 * 1024;

        class Way
        {
            public Socket Socket;
            public byte[] Ip, In = new byte[4096], Out = new byte[4096], Mac, ToMac;
            public int Got, Left, Kind = Unknown, Port, ToPort, Born = Environment.TickCount;
            public string Key;
            public Guest Who;
            public Way Other;               // of a connection: null until the other side has accepted
            public bool Ends;               // the other side has gone: only what waits is still sent
        }

        readonly Func<byte[], byte[], Guest> find;   // address of the player and of the device: the guest, or null
        readonly object gate = new object();
        readonly Dictionary<Socket, Address> listens = new Dictionary<Socket, Address>();
        readonly List<Way> ways = new List<Way>();
        readonly Dictionary<string, Way> known = new Dictionary<string, Way>();
        readonly byte[] piece = new byte[64 * 1024];
        Thread thread;

        public Relay(Func<byte[], byte[], Guest> find) { this.find = find; }

        /// Serves whoever comes to this listening socket, until it is closed.
        public void Add(Socket listen, Address at)
        {
            listen.Blocking = false;
            lock (gate)
            {
                listens[listen] = at;
                if (thread != null) return;
                thread = new Thread(Run) { IsBackground = true, Priority = ThreadPriority.AboveNormal };
                thread.Start();
            }
        }
        public void Remove(Socket listen) { lock (gate) listens.Remove(listen); listen.Close(); }

        void Run()
        {
            int swept = Environment.TickCount;
            while (true)
            {
                KeyValuePair<Socket, Address>[] doors;
                lock (gate)
                {
                    doors = listens.ToArray();
                    if (doors.Length == 0) { foreach (var w in ways.ToArray()) Close(w); thread = null; return; }
                }
                try
                {
                    var read = doors.Select(d => d.Key).Concat(ways.Select(w => w.Socket)).ToList();
                    var write = ways.Where(w => w.Left > 0).Select(w => w.Socket).ToList();
                    bool soon = ways.Any(w => w.Kind == Unknown);
                    try { Socket.Select(read, write, null, soon ? 15000 : 200000); }
                    catch (Exception) { Thread.Sleep(1); read.Clear(); write.Clear(); } // a door was closed meanwhile
                    var ready = new HashSet<Socket>(read);
                    var free = new HashSet<Socket>(write);
                    foreach (var d in doors) if (ready.Contains(d.Key)) Accept(d.Key, d.Value);
                    foreach (var w in ways.ToArray())
                    {
                        if (w.Socket == null) continue;
                        if (free.Contains(w.Socket)) Flush(w);
                        if (w.Socket != null && ready.Contains(w.Socket)) Read(w);
                    }
                    foreach (var w in ways.Where(w => w.Kind == Unknown).ToArray()) Know(w);
                    if (Environment.TickCount - swept < 1000) continue;
                    swept = Environment.TickCount;
                    users = new HashSet<string>(known.Values.Select(w => BitConverter.ToString(w.Mac)));
                    foreach (var w in ways.ToArray())
                        if (w.Socket != null && (w.Kind == Unknown || w.Kind == Connects && w.Other == null || w.Ends ? swept - w.Born > Patience : !Here(w))) Close(w);
                }
                catch (Exception) { Thread.Sleep(5); }
            }
        }

        void Accept(Socket door, Address at)
        {
            for (int i = 0; i < 16; i++)
            {
                Socket s;
                try { s = door.Accept(); } catch (Exception) { return; }
                try
                {
                    var ip = ((IPEndPoint)s.RemoteEndPoint).Address.GetAddressBytes();
                    if (ways.Count >= Most || !at.Near(ip)) { s.Close(); continue; }
                    s.Blocking = false;
                    s.NoDelay = true;
                    ways.Add(new Way { Socket = s, Ip = ip });
                }
                catch (Exception) { s.Close(); }
            }
        }

        static void Fit(ref byte[] b, int size) { if (b.Length < size) Array.Resize(ref b, Math.Max(size, b.Length * 2)); }

        void Read(Way w)
        {
            while (w.Socket != null)
            {
                SocketError e;
                int n = w.Socket.Receive(piece, 0, piece.Length, SocketFlags.None, out e);
                if (e == SocketError.WouldBlock) break;
                if (e != SocketError.Success || n <= 0) { Close(w); return; }
                if (w.Kind == Waits || w.Ends) continue;
                if (w.Got + n > TooMuch) { Close(w); return; }
                Fit(ref w.In, w.Got + n);
                Buffer.BlockCopy(piece, 0, w.In, w.Got, n);
                w.Got += n;
                if (n < piece.Length) break;
            }
            Take(w);
        }

        static int U16(byte[] b, int at) { return b[at] | b[at + 1] << 8; }
        static byte[] Six(byte[] b, int at) { var m = new byte[6]; Buffer.BlockCopy(b, at, m, 0, 6); return m; }
        static string Name(int kind, byte[] mac, int port, byte[] to = null, int toPort = 0) { return kind + " " + BitConverter.ToString(mac) + " " + port + (to == null ? "" : " " + BitConverter.ToString(to) + " " + toPort); }
        static byte[] Card(byte[] mac, int port) { var b = new byte[10]; Buffer.BlockCopy(mac, 0, b, 0, 6); b[8] = (byte)port; b[9] = (byte)(port >> 8); return b; }

        /// Is its player still a guest? A player whose connection to the server was renewed is another guest with the same address.
        bool Here(Way w) { if (w.Who.Gone) { var next = find(w.Mac, w.Ip); if (next == null) return false; w.Who = next; } return true; }
        bool Together(Way a, Way b) { return Here(a) && Here(b) && a.Who.Group != null && a.Who.Group == b.Who.Group; }

        /// What a new connection is for, once it has said so and everybody it needs is there.
        void Know(Way w)
        {
            if (w.Socket == null || w.Kind != Unknown || w.Got < First) return;
            int kind = BitConverter.ToInt32(w.In, 0);
            if (kind < Packets || kind > PacketsToo) { Close(w); return; }
            w.Mac = Six(w.In, 4); w.Port = U16(w.In, 12); w.ToMac = Six(w.In, 14); w.ToPort = U16(w.In, 22);
            w.Who = find(w.Mac, w.Ip);
            if (w.Who == null) return;                              // his login may still be on the way
            if (kind == PacketsToo) kind = Packets;
            Way other = null;
            if (kind == Connects && (!known.TryGetValue(Name(Waits, w.ToMac, w.ToPort), out other) || !Together(w, other))) return;
            if (kind == Accepts && (!known.TryGetValue(Name(Connects, w.ToMac, w.ToPort, w.Mac, w.Port), out other) || other.Other != null || !Together(w, other))) { Close(w); return; }
            var key = kind == Packets || kind == Waits ? Name(kind, w.Mac, w.Port) : Name(kind, w.Mac, w.Port, w.ToMac, w.ToPort);
            Way old;
            if (known.TryGetValue(key, out old)) Close(old);
            if (known.Values.Count(o => o.Who == w.Who) >= MostPerGuest) { Close(w); return; }
            w.Kind = kind; w.Key = key; w.Born = Environment.TickCount;
            known[key] = w;
            Drop(w, First);
            if (kind == Connects) Send(other, Card(w.Mac, w.Port), 10);
            if (kind == Accepts)
            {
                w.Other = other; other.Other = w;
                Send(other, Card(w.Mac, w.Port), 10);
                Send(w, Card(other.Mac, other.Port), 10);
                Take(other);                                        // what it sent while it waited
            }
            Take(w);
        }

        static void Drop(Way w, int n) { w.Got -= n; Buffer.BlockCopy(w.In, n, w.In, 0, w.Got); }

        /// Passes on everything that is complete.
        void Take(Way w)
        {
            if (w.Kind == Waits || w.Ends) { w.Got = 0; return; }
            if (w.Kind == Unknown || w.Kind != Packets && w.Other == null) return;
            int at = 0, head = w.Kind == Packets ? PacketHead : StreamHead;
            while (w.Socket != null && w.Got - at >= head)
            {
                long size = BitConverter.ToUInt32(w.In, at + head - 4);
                if (size > (w.Kind == Packets ? LongestPacket : LongestPiece)) { Close(w); return; }
                int all = head + (int)size;
                if (w.Got - at < all) break;
                var m = new byte[all];
                Buffer.BlockCopy(w.In, at, m, 0, all);
                at += all;
                if (w.Kind != Packets) { Send(w.Other, m, all); continue; }
                Way to;
                if (!known.TryGetValue(Name(Packets, Six(m, 0), U16(m, 8)), out to) || to.Left > Late || !Together(w, to)) continue;
                Buffer.BlockCopy(Card(w.Mac, w.Port), 0, m, 0, 10);
                Send(to, m, all);
            }
            if (w.Socket != null && at > 0) Drop(w, at);
        }

        void Send(Way to, byte[] m, int size)
        {
            if (to.Socket == null || to.Ends) return;
            if (to.Left + size > TooMuch) { Close(to); return; }
            Fit(ref to.Out, to.Left + size);
            Buffer.BlockCopy(m, 0, to.Out, to.Left, size);
            to.Left += size;
            if (to.Left == size) Flush(to);
        }

        void Flush(Way w)
        {
            int at = 0;
            while (at < w.Left)
            {
                SocketError e;
                int n = w.Socket.Send(w.Out, at, w.Left - at, SocketFlags.None, out e);
                if (e == SocketError.WouldBlock) break;
                if (e != SocketError.Success || n <= 0) { Close(w); return; }
                at += n;
            }
            w.Left -= at;
            if (at > 0) Buffer.BlockCopy(w.Out, at, w.Out, 0, w.Left);
            if (w.Left == 0 && w.Ends) Close(w);
        }

        void Close(Way w)
        {
            if (w.Socket == null) return;
            w.Socket.Close();
            w.Socket = null;
            ways.Remove(w);
            Way now;
            if (w.Key != null && known.TryGetValue(w.Key, out now) && now == w) known.Remove(w.Key);
            var other = w.Other;
            if (other == null || other.Socket == null) return;
            other.Ends = true;
            other.Born = Environment.TickCount;
            if (other.Left == 0) Close(other);
        }

        /// The addresses of the players who use it now.
        public HashSet<string> Users { get { return users; } }
        volatile HashSet<string> users = new HashSet<string>();
    }
}
