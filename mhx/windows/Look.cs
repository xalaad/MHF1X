// What the window is drawn with, all of it by itself: the scales and signs, the knotted cord of the game's menus, cut corners, slots of a hall, the titles of the games, and its sounds.
using System;
using System.IO;
using System.Linq;
using System.Media;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Mhx
{
    public static class Look
    {
        static readonly string Fonts = Unpack();
        public static readonly FontFamily Carved = Font("Metamorphous", "Palatino Linotype"), Body = Font("Alegreya Sans", "Segoe UI");
        /// A horned skull, a wyvern's track, claw marks and a fang, for the ground.
        public static readonly Geometry[] Shapes = new[] {
            "F0 M34 22c2 16 9 24 19 27 9-5 25-5 34 0 10-3 17-11 19-27 9 19 5 36-11 44 2 8-1 15-7 19l-4 17-7-5-7 6-7-6-7 5-4-17c-6-4-9-11-7-19-16-8-20-25-11-44zM54 66l12 8-1 6c-6 1-11-5-11-14zm32 0-12 8 1 6c6 1 11-5 11-14z",
            "F0 M212 104c-11 0-17-9-14-19-9-9-19-19-24-34 11 8 20 13 29 18-1-16 2-33 9-51 7 18 10 35 9 51 9-5 18-10 29-18-5 15-15 25-24 34 3 10-3 19-14 19z",
            "F0 M28 254c5-37 20-71 45-98-13 32-26 63-45 98zM54 262c5-40 21-78 48-108-14 36-28 70-48 108zM82 260c5-34 18-65 41-90-12 30-24 59-41 90z",
            "F0 M190 168c21-7 41 1 48 20 7 20-2 44-28 66 8-25 6-41-4-50-8-7-15-16-16-36zm9 9c2 10 6 16 12 19 8-1 12-6 11-13-7-6-14-8-23-6z",
        }.Select(s => { var g = Geometry.Parse(s); g.Freeze(); return g; }).ToArray();
        public static readonly Brush Scales = Weave(32, 32, Hide()), Signs = Weave(280, 280, Marks());

        static FontFamily Font(string name, string otherwise) { return Fonts == null ? new FontFamily(otherwise) : new FontFamily(new Uri(Fonts), "./#" + name + ", " + otherwise + ", Segoe UI"); }

        /// WPF reads fonts only from files. Returns their folder, or null if it cannot be written.
        static string Unpack()
        {
            try
            {
#if TEST
                var folder = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "fonts");
#else
                var folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"MHX\fonts");
#endif
                Directory.CreateDirectory(folder);
                var all = Assembly.GetExecutingAssembly();
                foreach (var name in all.GetManifestResourceNames().Where(n => n.EndsWith(".ttf")))
                    using (var from = all.GetManifestResourceStream(name))
                    {
                        var path = Path.Combine(folder, name);
                        if (File.Exists(path) && new FileInfo(path).Length == from.Length) continue;
                        using (var to = File.Create(path)) from.CopyTo(to);
                    }
                return folder + Path.DirectorySeparatorChar;
            }
            catch (Exception) { return null; }
        }

        /// The title picture of a game (F1, F2, FU, P3), for the time before its disc is here and for discs without a picture.
        public static ImageSource Title(string game)
        {
            using (var from = Assembly.GetExecutingAssembly().GetManifestResourceStream(game + ".jpg"))
            using (var all = new MemoryStream()) { from.CopyTo(all); return Picture(all.ToArray()); }
        }
        public static ImageSource Picture(byte[] data)
        {
            if (data == null) return null;
            try { var b = new BitmapImage(); b.BeginInit(); b.CacheOption = BitmapCacheOption.OnLoad; b.StreamSource = new MemoryStream(data); b.EndInit(); b.Freeze(); return b; }
            catch (Exception) { return null; } // not a picture
        }

        public static Brush Solid(string color) { var b = new SolidColorBrush((Color)ColorConverter.ConvertFromString(color)); b.Freeze(); return b; }
        static Pen Line(string color, double width) { var p = new Pen(Solid(color), width) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round, LineJoin = PenLineJoin.Round }; p.Freeze(); return p; }
        static Brush Weave(double w, double h, Drawing drawing)
        {
            var b = new DrawingBrush(drawing) { TileMode = TileMode.Tile, Viewport = new Rect(0, 0, w, h), ViewportUnits = BrushMappingMode.Absolute, Viewbox = new Rect(0, 0, w, h), ViewboxUnits = BrushMappingMode.Absolute, Stretch = Stretch.None };
            RenderOptions.SetCachingHint(b, CachingHint.Cache);
            b.Freeze();
            return b;
        }

        /// Scales, the same as on the website: a dark edge and a light one below it.
        static Drawing Hide()
        {
            var g = new DrawingGroup { ClipGeometry = new RectangleGeometry(new Rect(0, 0, 32, 32)) };
            using (var d = g.Open())
                foreach (var line in new[] { new { Pen = Line("#4C000000", 1.5), Y = 0 }, new { Pen = Line("#10FFE9C0", 1.5), Y = 2 } })
                    foreach (var at in new[] { new Point(0, 1), new Point(-16, 17), new Point(16, 17), new Point(-16, -15), new Point(16, -15) })
                        d.DrawGeometry(null, line.Pen, Geometry.Parse(string.Format(System.Globalization.CultureInfo.InvariantCulture, "M{0},{1} q1,13 16,15 q15,-2 16,-15", at.X, at.Y + line.Y)));
            return g;
        }

        /// The signs, for the wide ground.
        static Drawing Marks()
        {
            var g = new DrawingGroup();
            using (var d = g.Open()) foreach (var shape in Shapes) d.DrawGeometry(Solid("#0EFFE9C0"), null, shape);
            return g;
        }

        // ---- Sounds, made of a few sines

        public static bool Sounds;
        static readonly SoundPlayer Turn = Tone(0.05, 0, 520, 780), Choose = Tone(0.05, 0, 660, 990), Depart = Tone(0.5, 0.11, 392, 523, 659, 784), Flame = Tone(0.6, 0.16, 587, 880, 587, 880);
        public static void Tick() { Play(Turn); }
        public static void Pick() { Play(Choose); }
        public static void Horn() { Play(Depart); }
        public static void Call() { Play(Flame); }
        static void Play(SoundPlayer s) { if (Sounds) try { s.Play(); } catch (Exception) { } } // a PC without sound

        static SoundPlayer Tone(double length, double apart, params double[] notes)
        {
            const int rate = 22050;
            int count = (int)((length + apart * notes.Length) * rate);
            var all = new MemoryStream();
            var w = new BinaryWriter(all);
            w.Write("RIFF".ToCharArray()); w.Write(36 + count * 2); w.Write("WAVEfmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1); w.Write(rate); w.Write(rate * 2); w.Write((short)2); w.Write((short)16); w.Write("data".ToCharArray()); w.Write(count * 2);
            for (int i = 0; i < count; i++)
            {
                double t = i / (double)rate, sum = 0;
                for (int n = 0; n < notes.Length; n++) { double at = t - n * apart; if (at >= 0) sum += Math.Sin(2 * Math.PI * notes[n] * at) * Math.Exp(-at * 6 / length) * Math.Min(1, at * 400); }
                w.Write((short)(sum * 2600));
            }
            all.Position = 0;
            return new SoundPlayer(all);
        }
    }

    /// A frame of knotted cord around a menu, as in the game. The notches fit the size.
    public class Cord : Decorator
    {
        public static readonly DependencyProperty StrokeProperty = DependencyProperty.Register("Stroke", typeof(Brush), typeof(Cord), new FrameworkPropertyMetadata(Look.Solid("#7CC36A"), FrameworkPropertyMetadataOptions.AffectsRender));
        public static readonly DependencyProperty FillProperty = DependencyProperty.Register("Fill", typeof(Brush), typeof(Cord), new FrameworkPropertyMetadata(Look.Solid("#F2142617"), FrameworkPropertyMetadataOptions.AffectsRender));
        public Brush Stroke { get { return (Brush)GetValue(StrokeProperty); } set { SetValue(StrokeProperty, value); } }
        public Brush Fill { get { return (Brush)GetValue(FillProperty); } set { SetValue(FillProperty, value); } }
        const double Edge = 12, Corner = 14, Step = 26;

        protected override Size MeasureOverride(Size room)
        {
            if (Child == null) return new Size(2 * Edge, 2 * Edge);
            Child.Measure(new Size(Math.Max(0, room.Width - 2 * Edge), Math.Max(0, room.Height - 2 * Edge)));
            return new Size(Child.DesiredSize.Width + 2 * Edge, Child.DesiredSize.Height + 2 * Edge);
        }
        protected override Size ArrangeOverride(Size size)
        {
            if (Child != null) Child.Arrange(new Rect(Edge, Edge, Math.Max(0, size.Width - 2 * Edge), Math.Max(0, size.Height - 2 * Edge)));
            return size;
        }

        /// One side, from corner to corner, seen from the top left. `turn` brings it to its place.
        static void Side(StreamGeometryContext g, double length, Func<double, double, Point> turn)
        {
            double inner = length - 2 * Corner;
            int notches = Math.Max(1, (int)Math.Round(inner / Step));
            double step = inner / notches;
            g.BeginFigure(turn(1, 4), false, false);
            for (int i = 0; i < notches; i++)
            {
                double at = Corner + i * step;
                g.LineTo(turn(at + step * .25, 4), true, false); g.LineTo(turn(at + step * .25, 7), true, false);
                g.LineTo(turn(at + step * .75, 7), true, false); g.LineTo(turn(at + step * .75, 4), true, false);
            }
            g.LineTo(turn(length - 1, 4), true, false);
            g.BeginFigure(turn(4, 10), false, false); g.LineTo(turn(10, 10), true, false); g.LineTo(turn(10, 4), true, false); // the knot
        }

        protected override void OnRender(DrawingContext d)
        {
            double w = Math.Round(ActualWidth), h = Math.Round(ActualHeight);
            if (w < 40 || h < 40) return;
            var inside = new Rect(5.5, 5.5, w - 11, h - 11);
            d.DrawRectangle(Fill, null, inside);
            d.DrawRectangle(Look.Scales, null, inside);
            var line = new StreamGeometry();
            using (var g = line.Open())
            {
                Side(g, w, (x, y) => new Point(x, y)); Side(g, h, (x, y) => new Point(w - y, x));
                Side(g, w, (x, y) => new Point(w - x, h - y)); Side(g, h, (x, y) => new Point(y, h - x));
            }
            line.Freeze();
            d.DrawGeometry(null, new Pen(Look.Solid("#08130A"), 4), line);
            d.DrawGeometry(null, new Pen(Stroke, 1.6), line);
        }
    }

    /// A box with its corners cut off: buttons, tags.
    public class Cut : Decorator
    {
        public static readonly DependencyProperty FillProperty = DependencyProperty.Register("Fill", typeof(Brush), typeof(Cut), new FrameworkPropertyMetadata(null, FrameworkPropertyMetadataOptions.AffectsRender));
        public static readonly DependencyProperty StrokeProperty = DependencyProperty.Register("Stroke", typeof(Brush), typeof(Cut), new FrameworkPropertyMetadata(null, FrameworkPropertyMetadataOptions.AffectsRender));
        public Brush Fill { get { return (Brush)GetValue(FillProperty); } set { SetValue(FillProperty, value); } }
        public Brush Stroke { get { return (Brush)GetValue(StrokeProperty); } set { SetValue(StrokeProperty, value); } }
        protected override void OnRender(DrawingContext d)
        {
            double w = ActualWidth, h = ActualHeight, c = Math.Min(7, h / 4);
            if (w < 2 * c + 1) return;
            var g = new PathGeometry(new[] { new PathFigure(new Point(c, .5), new[] { new PolyLineSegment(new[] { new Point(w - c, .5), new Point(w - .5, c), new Point(w - .5, h - c), new Point(w - c, h - .5), new Point(c, h - .5), new Point(.5, h - c), new Point(.5, c) }, true) }, true) });
            d.DrawGeometry(Fill, Stroke == null ? null : new Pen(Stroke, 1), g);
        }
    }
    /// A ring that fills, for the making of a game.
    public class Ring : FrameworkElement
    {
        public static readonly DependencyProperty ShareProperty = DependencyProperty.Register("Share", typeof(double), typeof(Ring), new FrameworkPropertyMetadata(0.0, FrameworkPropertyMetadataOptions.AffectsRender));
        public static readonly DependencyProperty InkProperty = DependencyProperty.Register("Ink", typeof(Brush), typeof(Ring), new FrameworkPropertyMetadata(Brushes.White, FrameworkPropertyMetadataOptions.AffectsRender));
        public double Share { get { return (double)GetValue(ShareProperty); } set { SetValue(ShareProperty, value); } }
        public Brush Ink { get { return (Brush)GetValue(InkProperty); } set { SetValue(InkProperty, value); } }

        protected override void OnRender(DrawingContext to)
        {
            const double thick = 16;
            double r = Math.Min(ActualWidth, ActualHeight) / 2 - thick / 2, share = Math.Max(0, Math.Min(1, Share));
            var middle = new Point(ActualWidth / 2, ActualHeight / 2);
            if (r <= 0) return;
            to.DrawEllipse(null, new Pen(Look.Solid("#90000000"), thick), middle, r, r);
            if (share > .999) { to.DrawEllipse(null, new Pen(Ink, thick), middle, r, r); return; }
            if (share <= 0) return;
            double a = share * 2 * Math.PI;
            var way = new StreamGeometry();
            using (var g = way.Open()) { g.BeginFigure(new Point(middle.X, middle.Y - r), false, false); g.ArcTo(new Point(middle.X + r * Math.Sin(a), middle.Y - r * Math.Cos(a)), new Size(r, r), 0, share > .5, SweepDirection.Clockwise, true, false); }
            to.DrawGeometry(null, new Pen(Ink, thick), way);
        }
    }


    /// The places of a hall, taken ones lit.
    public class Slots : FrameworkElement
    {
        public static readonly DependencyProperty TakenProperty = DependencyProperty.Register("Taken", typeof(int), typeof(Slots), new FrameworkPropertyMetadata(0, FrameworkPropertyMetadataOptions.AffectsRender));
        public static readonly DependencyProperty MostProperty = DependencyProperty.Register("Most", typeof(int), typeof(Slots), new FrameworkPropertyMetadata(10, FrameworkPropertyMetadataOptions.AffectsRender | FrameworkPropertyMetadataOptions.AffectsMeasure));
        public int Taken { get { return (int)GetValue(TakenProperty); } set { SetValue(TakenProperty, value); } }
        public int Most { get { return (int)GetValue(MostProperty); } set { SetValue(MostProperty, value); } }
        static readonly Brush On = Look.Solid("#8FD07A"), Full = Look.Solid("#FF8A4C"), Off = Look.Solid("#33513A");
        protected override Size MeasureOverride(Size room) { return new Size(Most * 11 - 3, 12); }
        protected override void OnRender(DrawingContext d) { for (int i = 0; i < Most; i++) d.DrawRectangle(i >= Taken ? Off : Taken >= Most ? Full : On, null, new Rect(i * 11, 0, 8, 12)); }
    }
}
