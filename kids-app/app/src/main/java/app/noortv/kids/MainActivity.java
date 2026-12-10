package app.noortv.kids;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * «سفينة النجاة»: a closed library of hand-picked videos for children. No internet permission, no search, no
 * suggestions; it only shows what was pushed to the TV with tools/kids-push.sh, laid out as
 *   <external files>/<"1 القرآن">/<id>.mp4 + <id>.jpg + <id>.txt (title)
 * One row per folder, sorted by the number in front of the folder name.
 */
public class MainActivity extends Activity {
    static final int GOLD = Color.rgb(212, 175, 55);
    private final ExecutorService thumbs = Executors.newFixedThreadPool(2);
    private final Handler ui = new Handler(Looper.getMainLooper());
    private LinearLayout rows;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        ScrollView scroll = new ScrollView(this);
        scroll.setBackground(new GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                new int[]{Color.rgb(12, 40, 32), Color.rgb(4, 14, 11)}));
        rows = new LinearLayout(this);
        rows.setOrientation(LinearLayout.VERTICAL);
        rows.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        rows.setPadding(70, 50, 70, 60);
        scroll.addView(rows);
        setContentView(scroll);

        TextView title = text("سفينة النجاة", 44, Color.WHITE, true);
        rows.addView(title);
        TextView sub = text("محتوى نقي يقرّبك من الله", 22, GOLD, false);
        sub.setPadding(0, 0, 0, 20);
        rows.addView(sub);
        build();
    }

    private void build() {
        File root = getExternalFilesDir(null);
        File[] sections = root == null ? null : root.listFiles(File::isDirectory);
        if (sections == null || sections.length == 0) {
            rows.addView(text("ما فيه مقاطع على التلفزيون للحين", 28, Color.WHITE, false));
            return;
        }
        Arrays.sort(sections, (a, c) -> a.getName().compareTo(c.getName()));
        View first = null;
        for (File sec : sections) {
            File[] vids = sec.listFiles((d, n) -> n.endsWith(".mp4"));
            if (vids == null || vids.length == 0) continue;
            Arrays.sort(vids, (a, c) -> Long.compare(order(a), order(c)));

            TextView head = text(sec.getName().replaceFirst("^\\d+\\s*", ""), 30, GOLD, true);
            head.setGravity(Gravity.START);
            head.setPadding(10, 34, 10, 12);
            rows.addView(head);

            HorizontalScrollView hs = new HorizontalScrollView(this);
            hs.setHorizontalScrollBarEnabled(false);
            hs.setClipToPadding(false);
            LinearLayout row = new LinearLayout(this);
            row.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
            row.setPadding(10, 14, 10, 14);
            hs.addView(row);
            rows.addView(hs);

            ArrayList<String> playlist = new ArrayList<>();
            for (File v : vids) playlist.add(v.getAbsolutePath());
            for (int i = 0; i < vids.length; i++) {
                View card = card(vids[i], playlist, i);
                row.addView(card);
                if (first == null) first = card;
            }
        }
        if (first != null) first.requestFocus();
    }

    /** Videos play in the order they were listed: kids-push.sh writes that order into <id>.n */
    private static long order(File mp4) {
        try {
            File n = sibling(mp4, ".n");
            return n.exists() ? Long.parseLong(new String(Files.readAllBytes(n.toPath())).trim()) : mp4.lastModified();
        } catch (Exception e) {
            return mp4.lastModified();
        }
    }

    private View card(File mp4, ArrayList<String> playlist, int index) {
        LinearLayout c = new LinearLayout(this);
        c.setOrientation(LinearLayout.VERTICAL);
        c.setFocusable(true);
        c.setClickable(true);
        c.setPadding(8, 8, 8, 12);
        GradientDrawable off = new GradientDrawable();
        off.setCornerRadius(18);
        off.setColor(Color.argb(40, 255, 255, 255));
        GradientDrawable on = new GradientDrawable();
        on.setCornerRadius(18);
        on.setColor(Color.argb(70, 255, 255, 255));
        on.setStroke(5, GOLD);
        c.setBackground(off);
        c.setOnFocusChangeListener((v, has) -> {
            v.setBackground(has ? on : off);
            v.animate().scaleX(has ? 1.07f : 1f).scaleY(has ? 1.07f : 1f).setDuration(120).start();
        });

        FrameLayout pic = new FrameLayout(this);
        ImageView img = new ImageView(this);
        img.setScaleType(ImageView.ScaleType.CENTER_CROP);
        img.setBackgroundColor(Color.rgb(20, 50, 40));
        img.setClipToOutline(true);
        GradientDrawable clip = new GradientDrawable();
        clip.setCornerRadius(12);
        img.setBackground(clip);
        pic.addView(img, new FrameLayout.LayoutParams(400, 225));
        c.addView(pic);

        TextView t = text(title(mp4), 19, Color.WHITE, false);
        t.setGravity(Gravity.START);
        t.setMaxLines(2);
        t.setEllipsize(TextUtils.TruncateAt.END);
        t.setPadding(6, 10, 6, 0);
        c.addView(t, new LinearLayout.LayoutParams(400, LinearLayout.LayoutParams.WRAP_CONTENT));

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(416, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMarginEnd(28);
        c.setLayoutParams(lp);
        c.setOnClickListener(v -> startActivity(new Intent(this, VideoActivity.class)
                .putStringArrayListExtra("list", playlist).putExtra("i", index)));

        File jpg = sibling(mp4, ".jpg");
        if (jpg.exists()) thumbs.execute(() -> {
            BitmapFactory.Options o = new BitmapFactory.Options();
            o.inSampleSize = 2;
            Bitmap bm = BitmapFactory.decodeFile(jpg.getAbsolutePath(), o);
            if (bm != null) ui.post(() -> img.setImageBitmap(bm));
        });
        return c;
    }

    static File sibling(File mp4, String ext) {
        return new File(mp4.getParentFile(), mp4.getName().replaceFirst("\\.mp4$", ext));
    }

    static String title(File mp4) {
        try {
            String s = new String(Files.readAllBytes(sibling(mp4, ".txt").toPath()), StandardCharsets.UTF_8).trim();
            return s.isEmpty() ? mp4.getName() : s;
        } catch (Exception e) {
            return mp4.getName();
        }
    }

    TextView text(String s, int sp, int color, boolean bold) {
        TextView t = new TextView(this);
        t.setText(s);
        t.setTextSize(sp);
        t.setTextColor(color);
        if (bold) t.setTypeface(Typeface.DEFAULT_BOLD);
        return t;
    }
}
