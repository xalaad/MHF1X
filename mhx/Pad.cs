// A game controller moves through the window like the keyboard does.
using System;
using System.Runtime.InteropServices;

namespace Mhx
{
    class Pad
    {
        [Flags] public enum Key { Up = 1, Down = 2, Left = 4, Right = 8, Start = 16, L = 256, R = 512, A = 4096, B = 8192, X = 16384, Y = 32768 }
        [StructLayout(LayoutKind.Sequential)] struct State { public uint Packet; public ushort Buttons; public byte LeftTrigger, RightTrigger; public short LeftX, LeftY, RightX, RightY; }
        [DllImport("xinput1_4.dll")] static extern int XInputGetState(int player, out State state);

        Key held;
        DateTime again, look;
        bool missing;
        public bool There;

        /// What was pressed since the last question. A direction that is held repeats.
        public Key Pressed()
        {
            var now = DateTime.UtcNow;
            if (missing || !There && now < look) return 0; // asking for one that is not there is slow
            look = now.AddSeconds(3);
            State s;
            try { There = XInputGetState(0, out s) == 0; }
            catch (Exception) { missing = true; There = false; return 0; }
            if (!There) { held = 0; return 0; }
            var keys = (Key)s.Buttons;
            const int far = 18000;
            if (s.LeftY > far) keys |= Key.Up; if (s.LeftY < -far) keys |= Key.Down; if (s.LeftX < -far) keys |= Key.Left; if (s.LeftX > far) keys |= Key.Right;
            var fresh = keys & ~held;
            var way = keys & (Key.Up | Key.Down | Key.Left | Key.Right);
            if (fresh != 0) again = now.AddMilliseconds(420);
            else if (way != 0 && now > again) { fresh = way; again = now.AddMilliseconds(110); }
            held = keys;
            return fresh;
        }
    }
}
