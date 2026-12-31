package net.sollium.androlomiri;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.os.Process;

/**
 * Starts the app again, from a process of its own: the desktop's process has to end first, and its
 * Linux processes end with it. Shows nothing.
 */
public final class RestartActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        restart(this);
        finish();
    }

    /** Call this outside the desktop's process. Returns whether the app could be started. */
    static boolean restart(Activity from) {
        ActivityManager manager = (ActivityManager) from.getSystemService(Context.ACTIVITY_SERVICE);
        if (manager.getRunningAppProcesses() != null) {
            for (ActivityManager.RunningAppProcessInfo info : manager.getRunningAppProcesses()) {
                if (info.processName.equals(from.getPackageName())) {
                    Process.killProcess(info.pid);
                }
            }
        }
        Intent launch = from.getPackageManager().getLaunchIntentForPackage(from.getPackageName());
        if (launch == null) {
            return false;
        }
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        from.startActivity(launch);
        return true;
    }
}
