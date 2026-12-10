package app.noortv;

import android.app.Activity;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.MediaPlayer;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.Locale;

/**
 * Plays this shortcut's recitation from res/raw/content inside the app, so the card works with the YouTube app locked.
 * OK pauses, left/right jump 30 seconds, and a long recitation (Baqarah) resumes where it was stopped.
 */
public class PlayerActivity extends Activity {
    private static final int GOLD = Color.rgb(212, 175, 55);
    private MediaPlayer player;
    private TextView state, time;
    private View bar;
    private FrameLayout track;
    private final Handler tick = new Handler(Looper.getMainLooper());
    private SharedPreferences prefs;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        prefs = getSharedPreferences("player", MODE_PRIVATE);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        GradientDrawable bg = new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{Color.rgb(10, 32, 26), Color.rgb(4, 12, 10)});
        root.setBackground(bg);
        root.setPadding(160, 80, 160, 80);

        TextView title = text(getString(R.string.app_name), 64, Color.WHITE, true);
        root.addView(title);
        root.addView(text(BuildConfig.READER, 30, GOLD, false));

        state = text("", 28, Color.rgb(190, 200, 195), false);
        state.setPadding(0, 60, 0, 30);
        root.addView(state);

        track = new FrameLayout(this);
        GradientDrawable tb = new GradientDrawable();
        tb.setColor(Color.argb(60, 255, 255, 255));
        tb.setCornerRadius(8);
        track.setBackground(tb);
        bar = new View(this);
        GradientDrawable fill = new GradientDrawable();
        fill.setColor(GOLD);
        fill.setCornerRadius(8);
        bar.setBackground(fill);
        track.addView(bar, new FrameLayout.LayoutParams(0, FrameLayout.LayoutParams.MATCH_PARENT));
        root.addView(track, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 14));

        time = text("", 26, Color.rgb(190, 200, 195), false);
        time.setPadding(0, 20, 0, 50);
        root.addView(time);
        root.addView(text("زر OK: إيقاف وتشغيل   ·   يمين ويسار: ٣٠ ثانية   ·   رجوع: خروج", 22, Color.rgb(120, 135, 128), false));
        setContentView(root);

        player = MediaPlayer.create(this, R.raw.content);
        if (player == null) { state.setText("ما لقيت التلاوة في التطبيق"); return; }
        int saved = prefs.getInt("pos", 0);
        if (saved > 30_000 && saved < player.getDuration() - 60_000) player.seekTo(saved);
        player.setOnCompletionListener(mp -> { prefs.edit().putInt("pos", 0).apply(); finish(); });
        player.start();
        tick.post(update);
    }

    private final Runnable update = new Runnable() {
        @Override public void run() {
            if (player == null) return;
            int pos = player.getCurrentPosition(), dur = Math.max(1, player.getDuration());
            state.setText(player.isPlaying() ? "▶  يعمل الآن" : "⏸  متوقف");
            time.setText(fmt(pos) + "  /  " + fmt(dur));
            FrameLayout.LayoutParams lp = (FrameLayout.LayoutParams) bar.getLayoutParams();
            lp.width = (int) ((long) track.getWidth() * pos / dur);
            bar.setLayoutParams(lp);
            tick.postDelayed(this, 500);
        }
    };

    @Override
    public boolean onKeyDown(int code, KeyEvent e) {
        if (player == null) return super.onKeyDown(code, e);
        switch (code) {
            case KeyEvent.KEYCODE_DPAD_CENTER: case KeyEvent.KEYCODE_ENTER: case KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE:
                if (player.isPlaying()) player.pause(); else player.start();
                return true;
            case KeyEvent.KEYCODE_MEDIA_PLAY: player.start(); return true;
            case KeyEvent.KEYCODE_MEDIA_PAUSE: player.pause(); return true;
            case KeyEvent.KEYCODE_DPAD_RIGHT: case KeyEvent.KEYCODE_MEDIA_FAST_FORWARD:
                player.seekTo(Math.min(player.getDuration() - 1000, player.getCurrentPosition() + 30_000));
                return true;
            case KeyEvent.KEYCODE_DPAD_LEFT: case KeyEvent.KEYCODE_MEDIA_REWIND:
                player.seekTo(Math.max(0, player.getCurrentPosition() - 30_000));
                return true;
        }
        return super.onKeyDown(code, e);
    }

    @Override
    protected void onStop() {
        super.onStop();
        if (player != null) {
            prefs.edit().putInt("pos", player.getCurrentPosition()).apply();
            player.release();
            player = null;
        }
        tick.removeCallbacksAndMessages(null);
        finish();
    }

    private TextView text(String s, int sp, int color, boolean bold) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(sp);
        t.setTextColor(color);
        t.setGravity(Gravity.CENTER);
        if (bold) t.setTypeface(Typeface.DEFAULT_BOLD);
        return t;
    }

    private static String fmt(int ms) {
        int s = ms / 1000;
        return s >= 3600 ? String.format(Locale.US, "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
                : String.format(Locale.US, "%d:%02d", s / 60, s % 60);
    }
}
