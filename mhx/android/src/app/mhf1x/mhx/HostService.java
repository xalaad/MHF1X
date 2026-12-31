package app.mhf1x.mhx;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.net.wifi.WifiManager;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;

/** Keeps the own server running while the game is on the screen, with a line among the notifications. */
public final class HostService extends Service {
    private static final String CHANNEL = "server", STOP = "stop";
    private PowerManager.WakeLock awake;
    private WifiManager.WifiLock wifi;

    static void run(Context c, boolean on) {
        Intent i = new Intent(c, HostService.class);
        if (on) c.startForegroundService(i); else c.stopService(i);
    }

    @Override public IBinder onBind(Intent intent) { return null; }

    @Override public int onStartCommand(Intent intent, int flags, int id) {
        if (intent != null && STOP.equals(intent.getAction())) { Core.get(this).host(false); return START_NOT_STICKY; }
        NotificationManager all = getSystemService(NotificationManager.class);
        all.createNotificationChannel(new NotificationChannel(CHANNEL, "Your server", NotificationManager.IMPORTANCE_LOW));
        Notification n = new Notification.Builder(this, CHANNEL).setSmallIcon(R.drawable.sign).setColor(0xFF24B152)
            .setContentTitle("Your server is on").setContentText("Hunters around you can join this phone.")
            .setContentIntent(PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class), PendingIntent.FLAG_IMMUTABLE))
            .addAction(new Notification.Action.Builder(null, "Switch off", PendingIntent.getService(this, 1, new Intent(this, HostService.class).setAction(STOP), PendingIntent.FLAG_IMMUTABLE)).build())
            .setOngoing(true).build();
        if (Build.VERSION.SDK_INT >= 29) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE); else startForeground(1, n);
        if (awake == null) {
            awake = getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "mhx:server");
            awake.acquire();
            wifi = ((WifiManager) getApplicationContext().getSystemService(WIFI_SERVICE)).createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "mhx:server");
            wifi.acquire();
        }
        Core.get(this).serve(true);
        return START_STICKY;
    }

    @Override public void onDestroy() {
        Core.get(this).serve(false);
        if (awake != null) { awake.release(); wifi.release(); awake = null; }
        super.onDestroy();
    }
}
