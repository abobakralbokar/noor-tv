package app.noortv.kids;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.WindowManager;
import android.widget.FrameLayout;
import android.widget.TextView;
import android.widget.VideoView;

import java.io.File;
import java.util.ArrayList;

/**
 * Plays one video full screen, then the next one in the same section, and back to the list after the last.
 * OK pauses, left/right jump 10 seconds, and pausing shows the title.
 */
public class VideoActivity extends Activity {
    private VideoView video;
    private TextView label;
    private ArrayList<String> list;
    private int i;
    private final Handler ui = new Handler(Looper.getMainLooper());

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        list = getIntent().getStringArrayListExtra("list");
        i = getIntent().getIntExtra("i", 0);

        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.BLACK);
        video = new VideoView(this);
        root.addView(video, new FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT, Gravity.CENTER));
        label = new TextView(this);
        label.setTextColor(Color.WHITE);
        label.setTextSize(26);
        label.setBackgroundColor(Color.argb(170, 0, 0, 0));
        label.setPadding(40, 24, 40, 24);
        label.setGravity(Gravity.CENTER);
        root.addView(label, new FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM));
        setContentView(root);

        video.setOnCompletionListener(mp -> {
            if (++i < list.size()) play(); else finish();
        });
        video.setOnErrorListener((mp, what, extra) -> {
            if (++i < list.size()) play(); else finish();
            return true;
        });
        play();
    }

    private void play() {
        File f = new File(list.get(i));
        video.setVideoPath(f.getAbsolutePath());
        video.start();
        flash(MainActivity.title(f));
    }

    private void flash(String s) {
        label.setText(s);
        label.setAlpha(1f);
        ui.removeCallbacksAndMessages(null);
        ui.postDelayed(() -> label.animate().alpha(0f).setDuration(600).start(), 4000);
    }

    @Override
    public boolean onKeyDown(int code, KeyEvent e) {
        switch (code) {
            case KeyEvent.KEYCODE_DPAD_CENTER: case KeyEvent.KEYCODE_ENTER: case KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE:
                if (video.isPlaying()) { video.pause(); label.setText("⏸  " + MainActivity.title(new File(list.get(i)))); label.setAlpha(1f); ui.removeCallbacksAndMessages(null); }
                else { video.start(); flash(MainActivity.title(new File(list.get(i)))); }
                return true;
            case KeyEvent.KEYCODE_DPAD_RIGHT: case KeyEvent.KEYCODE_MEDIA_FAST_FORWARD:
                video.seekTo(Math.min(video.getDuration() - 500, video.getCurrentPosition() + 10_000));
                return true;
            case KeyEvent.KEYCODE_DPAD_LEFT: case KeyEvent.KEYCODE_MEDIA_REWIND:
                video.seekTo(Math.max(0, video.getCurrentPosition() - 10_000));
                return true;
        }
        return super.onKeyDown(code, e);
    }

    @Override
    protected void onStop() {
        super.onStop();
        video.stopPlayback();
        finish();
    }
}
