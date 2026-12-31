// A Wi-Fi of this PC's own, for phones when the PC is on a cable or there is no network at all. Windows runs it as a
// "Wi-Fi Direct" group that every phone sees as a normal Wi-Fi. It needs no internet and leaves the settings of Windows alone.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Cryptography;
using Windows.Devices.WiFiDirect;
using Windows.Foundation;
using Windows.Security.Credentials;

namespace Mhx
{
    class Hotspot
    {
        const string None = "This PC cannot open a Wi-Fi of its own. Open the hotspot of a phone instead, and join it with this PC and the other phones.";
        readonly object gate = new object();
        readonly List<object> guests = new List<object>();  // whoever is let go of here is thrown out
        object publisher, listener;
        public volatile bool On;
        public volatile string Problem = "";
        public event Action Changed = delegate { };

        /// A name and a password that are easy to type on a phone.
        public static string Letters(int count)
        {
            const string of = "abcdefghjkmnpqrstuvwxyz23456789";
            var b = new byte[count];
            using (var random = RandomNumberGenerator.Create()) random.GetBytes(b);
            return new string(b.Select(x => of[x % of.Length]).ToArray());
        }

        public void Start(string name, string password)
        {
            lock (gate)
            {
                Stop();
                Problem = "";
                try { Open(name, password); }
                catch (Exception) { Problem = None; } // no Wi-Fi, or a Windows that does not know this
            }
        }

        void Open(string name, string password)
        {
            var p = new WiFiDirectAdvertisementPublisher();
            p.Advertisement.IsAutonomousGroupOwnerEnabled = true;
            p.Advertisement.LegacySettings.IsEnabled = true;
            p.Advertisement.LegacySettings.Ssid = name;
            p.Advertisement.LegacySettings.Passphrase = new PasswordCredential { Password = password };
            p.StatusChanged += (s, e) =>
            {
                if (!ReferenceEquals(publisher, s)) return;
                On = e.Status == WiFiDirectAdvertisementPublisherStatus.Started;
                if (e.Status == WiFiDirectAdvertisementPublisherStatus.Aborted) Problem = e.Error == WiFiDirectError.RadioNotAvailable ? "Wi-Fi is switched off. Switch it on in Windows, it needs no connection, and try again." : None;
                Changed();
            };
            var l = new WiFiDirectConnectionListener();
            l.ConnectionRequested += (s, e) =>
            {
                try { using (var request = e.GetConnectionRequest()) Accept(request.DeviceInformation.Id); }
                catch (Exception) { }
            };
            listener = l;
            publisher = p;
            p.Start();
        }

        void Accept(string id)
        {
            var ask = WiFiDirectDevice.FromIdAsync(id);
            ask.Completed = (a, status) =>
            {
                try
                {
                    if (status != AsyncStatus.Completed) return;
                    var guest = a.GetResults();
                    if (guest == null) return;
                    lock (guests) guests.Add(guest);
                    guest.ConnectionStatusChanged += (s, e) => { if (s.ConnectionStatus == WiFiDirectConnectionStatus.Disconnected) lock (guests) guests.Remove(s); };
                }
                catch (Exception) { } // gone again
            };
        }

        public void Stop()
        {
            lock (gate)
            {
                var p = publisher;
                publisher = listener = null;
                On = false;
                if (p != null) try { End(p); } catch (Exception) { }
                lock (guests) guests.Clear();
            }
        }
        static void End(object p) { ((WiFiDirectAdvertisementPublisher)p).Stop(); }
    }
}
