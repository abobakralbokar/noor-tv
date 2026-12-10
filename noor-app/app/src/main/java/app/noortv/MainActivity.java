package app.noortv;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

/** Plays this shortcut's recitation in the app (PlayerActivity), so it works with the YouTube app locked. */
public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        if (BuildConfig.REMINDERS) {
            Reminder.schedule(this);
            Adhan.schedule(this);
            MessageServer.start(this);
        }
        startActivity(new Intent(this, PlayerActivity.class));
        finish();
    }
}
