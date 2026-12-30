// The networks of this PC: every device with all its addresses, and the search for servers in them.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace Mhx
{
    enum Kind { Ethernet, WiFi, Hotspot, Vpn, Virtual }

    class Address
    {
        public IPAddress Ip, Mask;
        public override string ToString() { return Ip.ToString(); }
        public bool Near(byte[] other)
        {
            byte[] a = Ip.GetAddressBytes(), m = Mask.GetAddressBytes();
            return !a.Where((x, i) => (x & m[i]) != (other[i] & m[i])).Any();
        }
    }

    class Network
    {
        public string Id, Name, Device;
        public Kind Kind;
        public bool Up, Router, Main;       // Main = the way Windows takes to everywhere else
        public Address[] Addresses;

        /// Whether the server is offered there without being asked to: not in VPNs or to virtual machines.
        public bool Usual { get { return Kind != Kind.Vpn && Kind != Kind.Virtual; } }

        public static Network[] All()
        {
            var main = MainAddress();
            var all = new List<Network>();
            foreach (var n in NetworkInterface.GetAllNetworkInterfaces())
            {
                if (n.NetworkInterfaceType == NetworkInterfaceType.Loopback || n.NetworkInterfaceType == NetworkInterfaceType.Tunnel) continue;
                var up = n.OperationalStatus == OperationalStatus.Up;
                var kind = KindOf(n);
                if (!up && kind != Kind.Ethernet && kind != Kind.WiFi) continue; // a hotspot or VPN that is off
                IPInterfaceProperties p;
                try { p = n.GetIPProperties(); } catch (NetworkInformationException) { continue; }
                var ips = p.UnicastAddresses.Where(a => a.Address.AddressFamily == AddressFamily.InterNetwork && a.DuplicateAddressDetectionState == DuplicateAddressDetectionState.Preferred)
                    .Where(a => Private(a.Address) || kind == Kind.Vpn).Select(a => new Address { Ip = a.Address, Mask = a.IPv4Mask })
                    .OrderByDescending(a => a.Ip.Equals(main)).ThenBy(a => SelfMade(a.Ip)).ToArray();
                all.Add(new Network
                {
                    Id = n.Id, Name = n.Name, Device = n.Description, Kind = kind, Up = up && ips.Length > 0, Addresses = up ? ips : new Address[0],
                    Router = p.GatewayAddresses.Any(g => g.Address.AddressFamily == AddressFamily.InterNetwork && !g.Address.Equals(IPAddress.Any)),
                    Main = up && ips.Any(a => a.Ip.Equals(main)),
                });
            }
            return all.OrderByDescending(n => n.Main).ThenByDescending(n => n.Up).ThenBy(n => n.Kind).ThenBy(n => n.Name).ToArray();
        }

        static Kind KindOf(NetworkInterface n)
        {
            var text = n.Description + " " + n.Name;
            if (Regex.IsMatch(text, "Wi-Fi Direct Virtual|Hosted Network", RegexOptions.IgnoreCase)) return Kind.Hotspot;
            if (Regex.IsMatch(text, "Hyper-V|vEthernet|VirtualBox|VMware|WSL|Docker", RegexOptions.IgnoreCase)) return Kind.Virtual;
            if (n.NetworkInterfaceType == NetworkInterfaceType.Ppp || (int)n.NetworkInterfaceType == 53 || Regex.IsMatch(text, @"VPN|\bTAP\b|TAP-|Wintun|WireGuard|ZeroTier|Tailscale|Radmin|Hamachi", RegexOptions.IgnoreCase)) return Kind.Vpn;
            return n.NetworkInterfaceType == NetworkInterfaceType.Wireless80211 ? Kind.WiFi : Kind.Ethernet;
        }

        static IPAddress MainAddress()
        {
            using (var s = new Socket(AddressFamily.InterNetwork, SocketType.Dgram, ProtocolType.Udp))
                try { s.Connect(new IPAddress(new byte[] { 192, 0, 2, 1 }), 9); return ((IPEndPoint)s.LocalEndPoint).Address; } // only asks for the way, sends nothing
                catch (SocketException) { return IPAddress.None; }
        }

        static bool SelfMade(IPAddress a) { var b = a.GetAddressBytes(); return b[0] == 169 && b[1] == 254; } // two PCs on one cable
        public static bool Private(IPAddress a)
        {
            var b = a.GetAddressBytes();
            return b.Length == 4 && (b[0] == 10 || b[0] == 192 && b[1] == 168 || b[0] == 172 && b[1] >= 16 && b[1] < 32 || SelfMade(a));
        }

        /// Everybody around these addresses who takes a connection at the port, each with the own address it was found from.
        public static async Task<Dictionary<string, Address>> Search(IEnumerable<Address> around, int port, CancellationToken stop)
        {
            var found = new Dictionary<string, Address>();
            var most = new SemaphoreSlim(256);
            var asks = new List<Task>();
            var seen = new HashSet<string>(around.Select(a => a.ToString())); // Ethernet and Wi-Fi in one network: this PC is not somebody else
            foreach (var own in around)
            {
                var b = own.Ip.GetAddressBytes();
                for (int i = 1; i < 255; i++)
                {
                    var ip = b[0] + "." + b[1] + "." + b[2] + "." + i;
                    if (!own.Near(IPAddress.Parse(ip).GetAddressBytes()) || !seen.Add(ip)) continue;
                    var from = own;
                    asks.Add(Task.Run(async () =>
                    {
                        await most.WaitAsync(stop);
                        try { if (await Knock(ip, port, 900) >= 0) lock (found) found[ip] = from; }
                        finally { most.Release(); }
                    }, stop));
                }
            }
            await Task.WhenAll(asks);
            return found;
        }

        /// Milliseconds until the connection stood. -1 = nobody there.
        public static async Task<int> Knock(string host, int port, int patience)
        {
            using (var c = new TcpClient(AddressFamily.InterNetwork))
            {
                var clock = System.Diagnostics.Stopwatch.StartNew();
                var ask = c.ConnectAsync(host, port);
                var late = ask.ContinueWith(t => { var seen = t.Exception; }, TaskContinuationOptions.OnlyOnFaulted); // one that fails after we left
                if (await Task.WhenAny(ask, Task.Delay(patience)) != ask || ask.IsFaulted || !c.Connected) return -1;
                return (int)clock.ElapsedMilliseconds;
            }
        }
    }
}
