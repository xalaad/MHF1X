// The ad hoc server for the own networks: who is in which hall. What the hunters send each other in a hunt goes through Relay.cs.
// It listens only at the addresses it is given, takes only devices of the same network, and checks everything they send.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Mhx
{
    class Guest
    {
        public Socket Socket;
        public Address At;              // the own address it came to
        public byte[] Ip, Mac, Name;    // as they go to the others
        public byte[] Alias;            // goes instead of Ip in this hall, see Known
        public string Game, Title;
        public volatile Group Group;
        public volatile bool Gone;
        public int Since = Environment.TickCount; // in the hall
    }

    class Group
    {
        public string Game, Name;
        public byte[] Bssid;
        public readonly List<Guest> Guests = new List<Guest>();
        /// Who had an address first. A game is told only the address of somebody who leaves, and takes the first hunter it finds with it:
        /// with two behind one address the wrong one goes, whom nobody sees any more, and a ghost stays. So the second gets another one.
        /// The relay does not need the true address.
        public readonly Dictionary<string, byte[]> Known = new Dictionary<string, byte[]>();
    }

    class Host
    {
        const int Most = 32, MostPerDevice = 6, LoginTime = 5000, SilentTime = 30000, MostPerSecond = 60;
        const int NameSize = 128, ChatSize = 64;
        int aliases;
        static readonly int[] Sizes = { 1, 0, 9, 1, 1, 0, 0, 1 + ChatSize }; // of what a guest sends after the login: ping, join, leave, list, chat

        readonly object gate = new object();
        readonly List<Guest> guests = new List<Guest>();
        readonly List<Group> groups = new List<Group>();
        readonly int port;
        readonly Dictionary<string, TcpListener> open = new Dictionary<string, TcpListener>();
        readonly Dictionary<string, Socket> relays = new Dictionary<string, Socket>();
        readonly Relay relay;
        public Dictionary<string, string> Problems = new Dictionary<string, string>(); // by address

        public Host(int port) { this.port = port; relay = new Relay(Find); }
        Guest Find(byte[] mac, byte[] ip) { lock (gate) return guests.LastOrDefault(g => g.Mac != null && g.Mac.SequenceEqual(mac) && g.Ip.SequenceEqual(ip)); }
        public string[] Open { get { lock (gate) return open.Keys.ToArray(); } }

        /// Listens at exactly these addresses. Guests at the others stay.
        public void Use(IEnumerable<Address> addresses)
        {
            lock (gate)
            {
                var wanted = addresses.GroupBy(a => a.ToString()).ToDictionary(g => g.Key, g => g.First());
                foreach (var gone in open.Keys.Where(k => !wanted.ContainsKey(k)).ToArray())
                {
                    open[gone].Stop();
                    open.Remove(gone);
                    relay.Remove(relays[gone]);
                    relays.Remove(gone);
                    foreach (var guest in guests.Where(g => g.At.ToString() == gone).ToArray()) Drop(guest);
                }
                var problems = new Dictionary<string, string>();
                foreach (var at in wanted.Values.Where(a => !open.ContainsKey(a.ToString())))
                {
                    var next = new TcpListener(at.Ip, port);
                    next.ExclusiveAddressUse = true;
                    var hunts = new Socket(AddressFamily.InterNetwork, SocketType.Stream, ProtocolType.Tcp) { ExclusiveAddressUse = true };
                    try { hunts.Bind(new IPEndPoint(at.Ip, port + 1)); hunts.Listen(16); next.Start(8); }
                    catch (SocketException e)
                    {
                        hunts.Close();
                        problems[at.ToString()] = e.SocketErrorCode == SocketError.AddressAlreadyInUse || e.SocketErrorCode == SocketError.AccessDenied
                            ? "Another server runs on this PC, most likely PPSSPP's own. Close PPSSPP, and this one starts." : e.Message;
                        continue;
                    }
                    open[at.ToString()] = next;
                    relays[at.ToString()] = hunts;
                    relay.Add(hunts, at);
                    var here = at;
                    var thread = new Thread(() => Accept(next, here));
                    thread.IsBackground = true;
                    thread.Start();
                }
                Problems = problems;
            }
        }

        void Accept(TcpListener from, Address at)
        {
            while (true)
            {
                Socket socket;
                try { socket = from.AcceptSocket(); }
                catch (Exception) { lock (gate) if (!open.ContainsValue(from)) return; Thread.Sleep(50); continue; }
                var guest = new Guest { Socket = socket, At = at };
                lock (gate)
                {
                    try
                    {
                        guest.Ip = ((IPEndPoint)socket.RemoteEndPoint).Address.GetAddressBytes();
                        if (!open.ContainsValue(from) || guests.Count >= Most || guests.Count(g => g.Ip.SequenceEqual(guest.Ip)) >= MostPerDevice || !at.Near(guest.Ip)) { socket.Close(); continue; }
                        socket.NoDelay = true;
                        socket.Blocking = false; // whoever does not read what is sent is dropped, instead of holding up the others
                        guests.Add(guest);
                    }
                    catch (Exception) { socket.Close(); continue; }
                }
                var thread = new Thread(() => Listen(guest), 256 * 1024);
                thread.IsBackground = true;
                thread.Start();
            }
        }

        void Listen(Guest guest)
        {
            try
            {
                var login = new byte[1 + 6 + NameSize + 9];
                if (!Fill(guest.Socket, login, 0, LoginTime) || login[0] != 1 || !Login(guest, login)) return;
                var second = Environment.TickCount;
                int messages = 0;
                var op = new byte[1];
                while (Fill(guest.Socket, op, 0, SilentTime))
                {
                    if (op[0] >= Sizes.Length || Sizes[op[0]] == 0) return;
                    var m = new byte[Sizes[op[0]]];
                    m[0] = op[0];
                    if (!Fill(guest.Socket, m, 1, LoginTime)) return;
                    if (Environment.TickCount - second >= 1000) { second = Environment.TickCount; messages = 0; }
                    if (++messages > MostPerSecond) return;
                    lock (gate) if (!Take(guest, m)) return;
                }
            }
            catch (Exception) { } // gone
            finally { lock (gate) Drop(guest); }
        }

        /// Reads until the message is full. false = gone, or it took too long.
        static bool Fill(Socket socket, byte[] into, int at, int patience)
        {
            var start = Environment.TickCount;
            while (at < into.Length)
            {
                int left = patience - (Environment.TickCount - start);
                if (left <= 0) return false;
                if (!socket.Poll(Math.Min(left, 500) * 1000, SelectMode.SelectRead)) continue;
                int n = socket.Receive(into, at, into.Length - at, SocketFlags.None);
                if (n <= 0) return false;
                at += n;
            }
            return true;
        }

        bool Login(Guest guest, byte[] m)
        {
            var mac = m.Skip(1).Take(6).ToArray();
            var game = Encoding.ASCII.GetString(m, 1 + 6 + NameSize, 9);
            int size = Array.IndexOf(m, (byte)0, 7, NameSize) - 7;
            if (size < 0) size = NameSize - 1;
            if (size == 0 || mac.All(b => b == 0) || mac.All(b => b == 255) || !Regex.IsMatch(game, @"\A[A-Z0-9]{9}\z")) return false;
            var name = new byte[NameSize]; // without what may stand behind its end
            Array.Copy(m, 7, name, 0, size);
            lock (gate)
            {
                // The same device again: its old connection is dead, and would later tell everybody that the new one left
                foreach (var old in guests.Where(g => g != guest && g.Mac != null && g.Mac.SequenceEqual(mac) && g.Ip.SequenceEqual(guest.Ip)).ToArray())
                {
                    Drop(old);
                }
                guest.Mac = mac;
                guest.Name = name;
                guest.Title = Server.Clean(Encoding.UTF8.GetString(name, 0, size), 24);
                var known = Game.ById(game);
                guest.Game = known == null ? game : known.Ids[0]; // all regions of a game play together
            }
            return true;
        }

        bool Take(Guest guest, byte[] m)
        {
            if (!guests.Contains(guest)) return false;
            switch (m[0])
            {
                case 0: return true;
                case 2: return guest.Group == null && Join(guest, m.Skip(1).ToArray());
                case 3:
                    if (guest.Group == null) return false;
                    Leave(guest);
                    return true;
                case 4:
                    if (guest.Group != null) return false;
                    foreach (var g in groups.Where(g => g.Game == guest.Game))
                        Send(guest, new byte[] { 4 }.Concat(Padded(g.Name)).Concat(g.Bssid).ToArray());
                    Send(guest, new byte[] { 5 });
                    return true;
                default:
                    if (guest.Group == null) return false;
                    m[ChatSize] = 0;
                    var chat = new byte[1 + ChatSize + NameSize];
                    int end = Array.IndexOf(m, (byte)0, 1);
                    Array.Copy(m, chat, end);
                    Array.Copy(guest.Name, 0, chat, 1 + ChatSize, NameSize);
                    foreach (var other in guest.Group.Guests.Where(o => o != guest).ToArray()) Send(other, chat);
                    return true;
            }
        }

        static byte[] Padded(string name) { var b = new byte[8]; Encoding.ASCII.GetBytes(name).CopyTo(b, 0); return b; }
    
        /// Where the other one finds this guest. Somebody at this very PC has another address in every network.
        byte[] Way(Guest to, Guest guest)
        {
            bool here = open.ContainsKey(new IPAddress(guest.Ip).ToString()), same = open.ContainsKey(new IPAddress(to.Ip).ToString());
            return guest.Alias ?? (here && !same ? to.At.Ip.GetAddressBytes() : guest.Ip);
        }
        byte[] Card(Guest to, Guest g) { return new byte[] { 2 }.Concat(g.Name).Concat(g.Mac).Concat(Way(to, g)).ToArray(); }

        bool Join(Guest guest, byte[] wanted)
        {
            var name = Encoding.ASCII.GetString(wanted).Split('\0')[0];
            if (!Regex.IsMatch(name, @"\A[A-Za-z0-9]{0,8}\z")) return false;
            var group = groups.FirstOrDefault(g => g.Game == guest.Game && g.Name == name);
            if (group == null)
            {
                group = new Group { Game = guest.Game, Name = name, Bssid = new byte[6] };
                using (var random = RandomNumberGenerator.Create()) random.GetBytes(group.Bssid);
                group.Bssid[0] = (byte)(group.Bssid[0] & 0xFC | 2);
                groups.Add(group);
            }
            var ip = new IPAddress(guest.Ip).ToString();
            byte[] first;
            guest.Alias = null;
            if (!group.Known.TryGetValue(ip, out first)) group.Known[ip] = guest.Mac;
            else if (!first.SequenceEqual(guest.Mac))
            {
                aliases = (aliases + 1) % 65000;
                guest.Alias = new byte[] { 10, 213, (byte)(aliases / 250), (byte)(aliases % 250 + 1) };
            }
            foreach (var other in group.Guests.ToArray())
            {
                Send(other, Card(other, guest));
                Send(guest, Card(guest, other));
            }
            group.Guests.Add(guest);
            guest.Group = group;
            guest.Since = Environment.TickCount;
            Send(guest, new byte[] { 6 }.Concat(group.Bssid).ToArray()); // after everybody who is there
            return true;
        }

        void Leave(Guest guest)
        {
            var group = guest.Group;
            if (group == null) return;
            guest.Group = null;
            group.Guests.Remove(guest);
            if (group.Guests.Count == 0) groups.Remove(group);
            foreach (var other in group.Guests.ToArray()) Send(other, new byte[] { 3 }.Concat(Way(other, guest)).ToArray());
        }

        void Send(Guest to, byte[] m)
        {
            try { if (to.Socket.Send(m) == m.Length) return; }
            catch (Exception) { }
            try { to.Socket.Shutdown(SocketShutdown.Both); } catch (Exception) { } // its own thread takes it out
        }

        void Drop(Guest guest)
        {
            if (!guests.Remove(guest)) return;
            guest.Gone = true;
            Leave(guest);
            guest.Socket.Close();
        }

        /// Who is here.
        public Person[] People()
        {
            var users = relay.Users;
            lock (gate)
                return guests.Where(g => g.Title != null && !Server.IsVisitor(g.Title)).Select(g => new Person
                {
                    Name = g.Title, Ip = new IPAddress(g.Ip).ToString(), At = g.At.ToString(), Game = Game.ById(g.Game), Group = g.Group == null ? "" : g.Group.Name,
                    // Players are told apart by it. A copied settings folder has the same one
                    Twin = guests.Any(o => o != g && o.Mac != null && !Server.IsVisitor(o.Title) && !o.Ip.SequenceEqual(g.Ip) && o.Mac.SequenceEqual(g.Mac)),
                    Direct = g.Group != null && Environment.TickCount - g.Since > 15000 && !users.Contains(BitConverter.ToString(g.Mac)),
                }).ToArray();
        }
    }

    class Person
    {
        public string Name, Ip, At, Group;
        public Game Game;               // null = another one than Monster Hunter
        public bool Twin;
        public bool Direct;             // does not use the relay, so nobody can hunt with him
        public string Hall { get { return Game == null ? "Another game" : Group == "" ? "Choosing a hall" : Game.Hall(Group) ?? "Private hall"; } }
    }
}
