// Whether the Windows Firewall lets guests in. Windows asks once, and mostly allows only one kind of network: a server that phones
// find over Wi-Fi is then shut on the cable, or the other way round. Reading the rules needs no rights, changing them asks the user.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text.RegularExpressions;

namespace Mhx
{
    class Rule { public string Program = ""; public bool Allows, On, In; public int Profiles, Protocol; public string Ports = "*"; }

    static class Firewall
    {
        const int Private = 2, Public = 4, Both = Private | Public, Everywhere = 0x7FFFFFFF, Tcp = 6, Udp = 17, Any = 256;
        public const string Argument = "--let-guests-in";
        public static readonly string Ports = Server.Port + "-" + (Server.Port + 1);
        public static string Me { get { return Assembly.GetExecutingAssembly().Location; } }

        static dynamic Policy() { return Activator.CreateInstance(Type.GetTypeFromProgID("HNetCfg.FwPolicy2", true)); }

        static bool Same(string a, string b)
        {
            try { return string.Equals(Path.GetFullPath(Environment.ExpandEnvironmentVariables(a)), Path.GetFullPath(b), StringComparison.OrdinalIgnoreCase); }
            catch (Exception) { return false; }
        }

        /// Is this program reached in private and in public networks?
        public static bool LetsIn(IEnumerable<Rule> rules, string program, params int[] protocols)
        {
            var mine = rules.Where(r => r.On && r.In && Same(r.Program, program) && (!r.Allows || r.Ports == "*" || r.Ports == Ports)).ToArray(); // before 1.3 MHX opened only the first port
            return protocols.All(p =>
            {
                var these = mine.Where(r => r.Protocol == p || r.Protocol == Any).ToArray();
                int open = these.Where(r => r.Allows).Aggregate(0, (all, r) => all | r.Profiles), shut = these.Where(r => !r.Allows).Aggregate(0, (all, r) => all | r.Profiles);
                return (open & ~shut & Both) == Both;
            });
        }

        /// The programs guests do not reach everywhere: MHX, PPSSPP, or none. Also none if it cannot be read.
        public static string[] Shut(string ppsspp)
        {
            try
            {
                dynamic policy = Policy();
                if (!(bool)policy.FirewallEnabled[Private] && !(bool)policy.FirewallEnabled[Public]) return new string[0];
                var rules = new List<Rule>();
                foreach (dynamic r in policy.Rules)
                {
                    string program = r.ApplicationName;
                    if (string.IsNullOrEmpty(program)) continue;
                    if (!program.EndsWith(Path.GetFileName(Me), StringComparison.OrdinalIgnoreCase) && (ppsspp == null || !program.EndsWith(Path.GetFileName(ppsspp), StringComparison.OrdinalIgnoreCase))) continue;
                    string ports = null;
                    try { ports = r.LocalPorts; } catch (Exception) { }
                    rules.Add(new Rule { Program = program, Ports = string.IsNullOrEmpty(ports) ? "*" : ports, Allows = r.Action == 1, On = r.Enabled, In = r.Direction == 1, Profiles = r.Profiles, Protocol = r.Protocol });
                }
                var shut = new List<string>();
                if (!LetsIn(rules, Me, Tcp)) shut.Add("MHX");
                if (ppsspp != null && !LetsIn(rules, ppsspp, Tcp, Udp)) shut.Add("PPSSPP");
                return shut.ToArray();
            }
            catch (Exception) { return new string[0]; }
        }

        /// Asks Windows for the rights, and has a second MHX set the rules.
        public static void Ask(string ppsspp)
        {
            try
            {
                using (var p = Process.Start(new ProcessStartInfo(Me, Argument + (ppsspp == null ? "" : " \"" + ppsspp + "\"")) { Verb = "runas", UseShellExecute = true }))
                {
                    p.WaitForExit();
                    if (p.ExitCode != 0) throw new Problem("Windows did not take the change. Allow MHX and PPSSPP in Windows Security, under Firewall, for private and public networks.");
                }
            }
            catch (Win32Exception) { throw new Problem("Nothing was changed. Windows has to ask you before MHX may let guests in."); }
        }

        /// With the rights: MHX's server port and PPSSPP, for devices of the own networks only. Rules that shut these two out go.
        public static int Set(string[] args)
        {
            try
            {
                dynamic policy = Policy();
                Allow(policy, "MHX, server", Me, Tcp, Ports);
                var ppsspp = args.Length > 1 ? args[1] : null;
                if (ppsspp != null && File.Exists(ppsspp) && Regex.IsMatch(Path.GetFileName(ppsspp), @"\APPSSPP\w*\.exe\z", RegexOptions.IgnoreCase))
                {
                    Allow(policy, "MHX, PPSSPP hunts (TCP)", ppsspp, Tcp, null);
                    Allow(policy, "MHX, PPSSPP hunts (UDP)", ppsspp, Udp, null);
                }
                return 0;
            }
            catch (Exception) { return 1; }
        }

        static void Allow(dynamic policy, string name, string program, int protocol, string port)
        {
            foreach (dynamic r in policy.Rules)
            {
                string of = r.ApplicationName;
                if (!string.IsNullOrEmpty(of) && Same(of, program) && r.Direction == 1 && r.Action == 0) r.Enabled = false; // removing goes by name, and others may have the same
            }
            for (int i = 0; i < 20 && Has(policy, name); i++) policy.Rules.Remove(name);
            dynamic rule = Activator.CreateInstance(Type.GetTypeFromProgID("HNetCfg.FWRule", true));
            rule.Name = name;
            rule.Description = "Made by MHX, so that phones and PCs in your own networks can join.";
            rule.ApplicationName = program;
            rule.Protocol = protocol;
            if (port != null) rule.LocalPorts = port;
            rule.RemoteAddresses = "LocalSubnet";
            rule.Direction = 1;
            rule.Action = 1;
            rule.Profiles = Everywhere;
            rule.Enabled = true;
            policy.Rules.Add(rule);
        }
        static bool Has(dynamic policy, string name) { try { return policy.Rules.Item(name) != null; } catch (Exception) { return false; } }
    }
}
