package app.mhf1x.mhx;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.graphics.BitmapFactory;
import android.os.Build;
import android.os.IBinder;

/** Hears of SOS flares while MHX is not on the screen. Android asks for a line among the notifications in return. */
public final class FlareService extends Service {
    private static final String WATCH = "watch", FLARES = "flares";
    private static final int LINE = 2, NEWS = 3;

    static void run(Context c, boolean on) {
        Intent i = new Intent(c, FlareService.class);
        if (on) c.startForegroundService(i); else c.stopService(i);
    }

    @Override public IBinder onBind(Intent intent) { return null; }

    @Override public int onStartCommand(Intent intent, int flags, int id) {
        Core core = Core.get(this);
        Notification n = line(this, core);
        if (Build.VERSION.SDK_INT >= 34) startForeground(LINE, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE); else startForeground(LINE, n);
        core.watch(true);
        return START_STICKY;
    }

    @Override public void onDestroy() { Core.get(this).watch(false); super.onDestroy(); }

    private static Notification line(Context c, Core core) {
        c.getSystemService(NotificationManager.class).createNotificationChannel(new NotificationChannel(WATCH, "Watching for flares", NotificationManager.IMPORTANCE_MIN));
        return new Notification.Builder(c, WATCH).setSmallIcon(R.drawable.flare).setColor(0xFF24B152).setOngoing(true).setContentIntent(open(c, "", LINE))
            .setContentTitle("MHX watches for SOS flares").setContentText("You are told when a hunter needs help.").build();
    }
    /** The line, after something changed. */
    static void tell(Context c, Core core) { c.getSystemService(NotificationManager.class).notify(LINE, line(c, core)); }

    /** What a press on the notification opens: MHX, with this flare. */
    private static PendingIntent open(Context c, String flare, int number) {
        return PendingIntent.getActivity(c, number, new Intent(c, MainActivity.class).putExtra("flare", flare).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
    }

    /** One hunter needs help. A newer flare takes the place of the one before. */
    static void news(Context c, Sos.Flare f, Object quest) {
        NotificationManager all = c.getSystemService(NotificationManager.class);
        NotificationChannel channel = new NotificationChannel(FLARES, "SOS flares", NotificationManager.IMPORTANCE_HIGH);
        channel.setDescription("A hunter on a public server needs help");
        channel.enableLights(true);
        channel.setLightColor(0xFFFFE04A);
        channel.setVibrationPattern(new long[] { 0, 70, 90, 70, 90, 220 });
        all.createNotificationChannel(channel);
        String what = quest == null ? "Any quest" : Json.text(quest, "name"), rank = quest == null ? "" : Json.text(quest, "rank") + " " + Json.number(Json.get(quest, "stars")) + "\u2605, " + Json.text(quest, "place") + "\n";
        String places = f.free + (f.free == 1 ? " place free" : " places free");
        all.notify(NEWS, new Notification.Builder(c, FLARES).setSmallIcon(R.drawable.flare).setColor(0xFFE8B04B).setColorized(true)
            .setLargeIcon(BitmapFactory.decodeResource(c.getResources(), R.mipmap.icon)).setCategory(Notification.CATEGORY_SOCIAL)
            .setSubText("SOS").setContentTitle(f.name + " needs help: " + what).setContentText(f.where + ", " + places)
            .setStyle(new Notification.BigTextStyle().bigText(rank + f.where + ", " + f.server + "\n" + places))
            .setAutoCancel(true).setOnlyAlertOnce(false).setTimeoutAfter(15 * 60000).setContentIntent(open(c, f.id, NEWS))
            .addAction(new Notification.Action.Builder(null, "Join", open(c, "join " + f.id, 5)).build()).build());
    }
    static void quiet(Context c) { c.getSystemService(NotificationManager.class).cancel(NEWS); }
}
