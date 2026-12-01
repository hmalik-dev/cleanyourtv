package com.livingroom.snowfall;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.os.SystemClock;
import android.text.format.DateFormat;
import android.view.View;

import java.util.Calendar;
import java.util.Locale;
import java.util.Random;

/**
 * Slow falling snow in three depth layers plus a few turning crystals, over the same
 * midnight-blue sky as the Home wallpaper, with a clock that shifts each minute (burn-in).
 * Drawn on the GPU at most 30 times a second, and only while the screensaver is showing.
 */
final class SnowView extends View {
    private static final long FRAME_MS = 33L;          // ~30 fps cap
    private static final int DOTS = 110, CRYSTALS = 7;

    private final float[] x = new float[DOTS], y = new float[DOTS], r = new float[DOTS],
            v = new float[DOTS], ph = new float[DOTS];
    private final int[] a = new int[DOTS];
    private final float[] cx = new float[CRYSTALS], cy = new float[CRYSTALS], cs = new float[CRYSTALS],
            cv = new float[CRYSTALS], crot = new float[CRYSTALS], cspin = new float[CRYSTALS];

    private final Paint sky = new Paint(), glow = new Paint(), flake = new Paint(Paint.ANTI_ALIAS_FLAG),
            crystal = new Paint(Paint.ANTI_ALIAS_FLAG), timeP = new Paint(Paint.ANTI_ALIAS_FLAG),
            ampmP = new Paint(Paint.ANTI_ALIAS_FLAG), dateP = new Paint(Paint.ANTI_ALIAS_FLAG),
            lineP = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path star = new Path();
    private final Random rnd = new Random();
    private final Calendar cal = Calendar.getInstance();

    private boolean running;
    private long last;
    private double t;
    private int w, h, lastMinute = -1;
    private float clockX, clockY;
    private String timeText = "", ampmText = "", dateText = "";

    SnowView(Context c) {
        super(c);
        setLayerType(LAYER_TYPE_HARDWARE, null);
        flake.setColor(0xFFF0F6FF);
        crystal.setColor(0xFFEAF2FF);
        crystal.setStyle(Paint.Style.STROKE);
        crystal.setStrokeCap(Paint.Cap.ROUND);
        Typeface light = Typeface.create("sans-serif-light", Typeface.NORMAL);
        timeP.setTypeface(light); timeP.setColor(0xFFFFFFFF);
        ampmP.setTypeface(Typeface.create("sans-serif", Typeface.NORMAL)); ampmP.setColor(0xD9FFFFFF);
        dateP.setTypeface(Typeface.create("sans-serif", Typeface.NORMAL)); dateP.setColor(0xB3FFFFFF);
        lineP.setColor(0x40FFFFFF);
        // six-armed crystal of unit size
        for (int k = 0; k < 6; k++) {
            double ang = k * Math.PI / 3;
            float ex = (float) Math.cos(ang), ey = (float) Math.sin(ang);
            star.moveTo(0, 0); star.lineTo(ex, ey);
            float bx = ex * 0.55f, by = ey * 0.55f;
            for (double d : new double[]{0.6, -0.6}) {
                star.moveTo(bx, by);
                star.lineTo(bx + (float) Math.cos(ang + d) * 0.28f, by + (float) Math.sin(ang + d) * 0.28f);
            }
        }
    }

    void setRunning(boolean on) {
        running = on;
        last = SystemClock.uptimeMillis();
        if (on) invalidate();
    }

    @Override
    protected void onSizeChanged(int nw, int nh, int ow, int oh) {
        w = nw; h = nh;
        float s = h / 1080f;
        sky.setShader(new LinearGradient(0, 0, 0, h, 0xFF101A2E, 0xFF070910, Shader.TileMode.CLAMP));
        glow.setShader(new RadialGradient(w * 0.8f, h * 0.08f, 700 * s, 0x29466496, 0x00466496, Shader.TileMode.CLAMP));
        for (int i = 0; i < DOTS; i++) spawnDot(i, true);
        for (int i = 0; i < CRYSTALS; i++) spawnCrystal(i, true);
        timeP.setTextSize(150 * s); ampmP.setTextSize(40 * s); dateP.setTextSize(34 * s);
        dateP.setLetterSpacing(0.18f);
        crystal.setStrokeWidth(1.6f * s);
        lastMinute = -1;
    }

    private void spawnDot(int i, boolean anywhere) {
        float s = h / 1080f;
        float depth = rnd.nextFloat();                      // 0 = far, 1 = near
        depth = depth * depth;
        r[i] = (0.9f + depth * 3.2f) * s;
        v[i] = (28f + depth * 85f + rnd.nextFloat() * 12f) * s;  // px per second
        a[i] = (int) (70 + depth * 150);
        x[i] = rnd.nextFloat() * w;
        y[i] = anywhere ? rnd.nextFloat() * h : -10 * s - rnd.nextFloat() * 40 * s;
        ph[i] = rnd.nextFloat() * 6.283f;
    }

    private void spawnCrystal(int i, boolean anywhere) {
        float s = h / 1080f;
        cs[i] = (9f + rnd.nextFloat() * 13f) * s;
        cv[i] = (35f + rnd.nextFloat() * 30f) * s;
        cx[i] = rnd.nextFloat() * w;
        cy[i] = anywhere ? rnd.nextFloat() * h : -cs[i] * 2;
        crot[i] = rnd.nextFloat() * 6.283f;
        cspin[i] = (rnd.nextFloat() - 0.5f) * 0.5f;
    }

    private void updateClock() {
        cal.setTimeInMillis(System.currentTimeMillis());
        int minute = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE);
        if (minute == lastMinute) return;
        lastMinute = minute;
        boolean h24 = DateFormat.is24HourFormat(getContext());
        timeText = DateFormat.format(h24 ? "H:mm" : "h:mm", cal).toString();
        ampmText = h24 ? "" : DateFormat.format("a", cal).toString().toUpperCase(Locale.US);
        dateText = DateFormat.format("EEEE MMMM d", cal).toString().toUpperCase(Locale.US);
        float s = h / 1080f;
        // wander within the lower-left area so nothing burns in
        clockX = (110 + rnd.nextFloat() * 260) * s;
        clockY = h - (190 + rnd.nextFloat() * 160) * s;
    }

    @Override
    protected void onDraw(Canvas c) {
        if (w == 0) return;
        long now = SystemClock.uptimeMillis();
        float dt = Math.min(0.1f, (now - last) / 1000f);
        last = now;
        t += dt;

        c.drawRect(0, 0, w, h, sky);
        c.drawRect(0, 0, w, h, glow);

        float s = h / 1080f;
        for (int i = 0; i < DOTS; i++) {
            y[i] += v[i] * dt;
            float sway = (float) Math.sin(t * 0.6 + ph[i]) * (6f + r[i] * 3f);
            float px = x[i] + sway + (float) (t * 6 * s) % w;  // a gentle breeze to the right
            if (px > w) px -= w;
            if (y[i] - r[i] > h) spawnDot(i, false);
            flake.setAlpha(a[i] / 4);
            c.drawCircle(px, y[i], r[i] * 2.1f, flake);
            flake.setAlpha(a[i]);
            c.drawCircle(px, y[i], r[i], flake);
        }
        for (int i = 0; i < CRYSTALS; i++) {
            cy[i] += cv[i] * dt;
            crot[i] += cspin[i] * dt;
            if (cy[i] - cs[i] > h) spawnCrystal(i, false);
            float px = cx[i] + (float) Math.sin(t * 0.4 + i) * 14f * s;
            crystal.setAlpha(110);
            c.save();
            c.translate(px, cy[i]);
            c.rotate((float) Math.toDegrees(crot[i]));
            c.scale(cs[i], cs[i]);
            crystal.setStrokeWidth(1.6f * s / cs[i]);
            c.drawPath(star, crystal);
            c.restore();
        }

        updateClock();
        float tw = timeP.measureText(timeText);
        c.drawText(timeText, clockX, clockY, timeP);
        if (!ampmText.isEmpty()) c.drawText(ampmText, clockX + tw + 18 * s, clockY, ampmP);
        float lx = clockX + tw + (ampmText.isEmpty() ? 40 : ampmP.measureText(ampmText) + 58) * s;
        c.drawRect(lx, clockY - 70 * s, lx + 2 * s, clockY, lineP);
        c.drawText(dateText, lx + 34 * s, clockY - 4 * s, dateP);

        if (running) postInvalidateDelayed(Math.max(1, FRAME_MS - (SystemClock.uptimeMillis() - now)));
    }

    @Override
    protected void onDetachedFromWindow() {
        running = false;
        super.onDetachedFromWindow();
    }
}
