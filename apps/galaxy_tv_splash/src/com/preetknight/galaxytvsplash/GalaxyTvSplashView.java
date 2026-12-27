package com.preetknight.galaxytvsplash;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.SweepGradient;
import android.graphics.Typeface;
import android.os.SystemClock;
import android.view.View;

/**
 * Hardware-accelerated 60 FPS OLED-pure-black "Galaxy TV" boot & hotplug animation view.
 * Styled to match Google Pixel TV's sleek cinema look with a Samsung Galaxy cobalt-cyan-violet palette.
 */
public final class GalaxyTvSplashView extends View {

    public interface Listener {
        void onAudioCue();
        void onAnimationDone();
    }

    private static final long TOTAL_MS       = 4700L;
    private static final long START_DELAY_MS = 350L;
    private static final long AUDIO_CUE_MS   = 400L;

    private final Listener listener;
    private final Typeface tfBold;
    private final Typeface tfLight;

    private final Paint glowPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint iconStrokePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint iconGlowPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint playPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint textGalaxyPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint textTvPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint dotPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint fadePaint = new Paint();

    private final RectF iconRect = new RectF();
    private final Path playPath = new Path();
    private final Matrix gradMatrix = new Matrix();

    private final int[] galaxyColors = new int[]{
            Color.parseColor("#2563EB"), // Galaxy Cobalt Blue
            Color.parseColor("#38BDF8"), // Sky Cyan
            Color.parseColor("#22D3EE"), // Luminous Cyan
            Color.parseColor("#818CF8"), // Cosmic Indigo
            Color.parseColor("#A855F7"), // Galaxy Violet
            Color.parseColor("#2563EB")  // Seamless wrap
    };

    private final int[] dotColors = new int[]{
            Color.parseColor("#2563EB"),
            Color.parseColor("#38BDF8"),
            Color.parseColor("#22D3EE"),
            Color.parseColor("#818CF8")
    };

    private long startMs = 0L;
    private boolean audioFired = false;
    private boolean doneFired = false;

    public GalaxyTvSplashView(Context ctx, Listener listener) {
        super(ctx);
        this.listener = listener;
        setLayerType(LAYER_TYPE_HARDWARE, null);

        Typeface base = null;
        try {
            base = Typeface.createFromAsset(ctx.getAssets(), "GoogleSans-Regular.ttf");
        } catch (Throwable ignored) {}
        if (base != null) {
            tfBold = Typeface.create(base, Typeface.BOLD);
            tfLight = Typeface.create(base, Typeface.NORMAL);
        } else {
            tfBold = Typeface.create("sans-serif-medium", Typeface.BOLD);
            tfLight = Typeface.create("sans-serif-light", Typeface.NORMAL);
        }

        iconStrokePaint.setStyle(Paint.Style.STROKE);
        iconStrokePaint.setStrokeCap(Paint.Cap.ROUND);
        iconStrokePaint.setStrokeJoin(Paint.Join.ROUND);

        iconGlowPaint.setStyle(Paint.Style.STROKE);
        playPaint.setStyle(Paint.Style.FILL);
        playPaint.setColor(Color.WHITE);

        textGalaxyPaint.setTypeface(tfBold);
        textGalaxyPaint.setColor(Color.WHITE);

        textTvPaint.setTypeface(tfLight);
        textTvPaint.setColor(Color.parseColor("#E2E8F0"));

        dotPaint.setStyle(Paint.Style.FILL);
        fadePaint.setColor(Color.BLACK);
    }

    public void start() {
        startMs = SystemClock.uptimeMillis();
        audioFired = false;
        doneFired = false;
        postInvalidateOnAnimation();
    }

    private static float clamp01(float v) {
        return v < 0f ? 0f : (v > 1f ? 1f : v);
    }

    private static float easeOutCubic(float t) {
        float p = 1f - clamp01(t);
        return 1f - p * p * p;
    }

    private static float easeOutExpo(float t) {
        float c = clamp01(t);
        return c >= 1f ? 1f : 1f - (float) Math.pow(2.0, -10.0 * c);
    }

    private static float smoothstep(float t) {
        float c = clamp01(t);
        return c * c * (3f - 2f * c);
    }

    @Override
    protected void onDraw(Canvas canvas) {
        canvas.drawColor(Color.BLACK);
        if (startMs == 0L) return;

        long elapsed = SystemClock.uptimeMillis() - startMs;
        if (!audioFired && elapsed >= AUDIO_CUE_MS) {
            audioFired = true;
            if (listener != null) listener.onAudioCue();
        }

        float w = getWidth();
        float h = getHeight();
        if (w <= 0 || h <= 0) {
            postInvalidateOnAnimation();
            return;
        }

        // Pure black settle before reveal
        if (elapsed < START_DELAY_MS) {
            postInvalidateOnAnimation();
            return;
        }

        float t = (elapsed - START_DELAY_MS); // ms since animation start (0..4350)

        // Layout metrics scaled proportionally to viewport height
        float textSize = h * 0.088f;
        textGalaxyPaint.setTextSize(textSize);
        textTvPaint.setTextSize(textSize);

        String word1 = "Galaxy";
        String word2 = " TV";
        float w1 = textGalaxyPaint.measureText(word1);
        float w2 = textTvPaint.measureText(word2);
        float textTotalW = w1 + w2;

        float iconW = h * 0.132f;
        float iconH = iconW * 0.72f;
        float iconCorner = iconH * 0.24f;
        float gap = h * 0.036f;

        float totalW = iconW + gap + textTotalW;
        float startX = (w - totalW) * 0.5f;
        float cy = h * 0.485f;

        float iconCx = startX + iconW * 0.5f;
        float iconCy = cy;

        // 1. Subtle deep-space radial bloom behind the logo
        float glowIn = easeOutCubic(t / 1300f);
        float glowPulse = 0.92f + 0.08f * (float) Math.sin(t * 0.0024);
        int glowAlpha = Math.round(46f * glowIn * glowPulse);
        if (glowAlpha > 0) {
            RadialGradient rg = new RadialGradient(
                    w * 0.5f, cy, h * 0.42f,
                    new int[]{
                            Color.argb(glowAlpha, 37, 99, 235),
                            Color.argb(glowAlpha / 2, 14, 165, 233),
                            Color.TRANSPARENT
                    },
                    new float[]{0f, 0.45f, 1f},
                    Shader.TileMode.CLAMP);
            glowPaint.setShader(rg);
            canvas.drawRect(0, 0, w, h, glowPaint);
        }

        // 2. Rounded TV Icon with rotating Samsung Galaxy gradient border + Play triangle
        float iconP = easeOutExpo(t / 950f);
        float iconAlpha = easeOutCubic(t / 650f);
        float iconScale = 0.72f + 0.28f * iconP;

        if (iconAlpha > 0.01f) {
            canvas.save();
            canvas.translate(iconCx, iconCy);
            canvas.scale(iconScale, iconScale);

            float halfW = iconW * 0.5f;
            float halfH = iconH * 0.5f;
            iconRect.set(-halfW, -halfH, halfW, halfH);

            float angle = (t * 0.085f) % 360f;
            SweepGradient sg = new SweepGradient(0f, 0f, galaxyColors, null);
            gradMatrix.setRotate(angle);
            sg.setLocalMatrix(gradMatrix);

            // Soft outer neon halo stroke
            iconGlowPaint.setShader(sg);
            iconGlowPaint.setStrokeWidth(h * 0.015f);
            iconGlowPaint.setAlpha(Math.round(52f * iconAlpha));
            canvas.drawRoundRect(iconRect, iconCorner, iconCorner, iconGlowPaint);

            // Crisp main TV frame gradient stroke
            iconStrokePaint.setShader(sg);
            iconStrokePaint.setStrokeWidth(h * 0.0085f);
            iconStrokePaint.setAlpha(Math.round(255f * iconAlpha));
            canvas.drawRoundRect(iconRect, iconCorner, iconCorner, iconStrokePaint);

            // Crisp centered Play triangle inside the TV icon
            float triP = easeOutCubic((t - 180f) / 600f);
            if (triP > 0.01f) {
                float triSize = iconH * 0.27f * (0.82f + 0.18f * triP);
                float ox = triSize * 0.16f;
                playPath.reset();
                playPath.moveTo(-triSize * 0.62f + ox, -triSize * 0.85f);
                playPath.lineTo(triSize * 0.92f + ox, 0f);
                playPath.lineTo(-triSize * 0.62f + ox, triSize * 0.85f);
                playPath.close();
                playPaint.setAlpha(Math.round(255f * triP));
                canvas.drawPath(playPath, playPaint);
            }
            canvas.restore();
        }

        // 3. "Galaxy TV" sleek left-to-right light-reveal sweep (matching Pixel TV style!)
        float textT = (t - 450f) / 1350f;
        if (textT > 0f) {
            float reveal = easeOutCubic(textT);
            float slideX = (1f - easeOutExpo(textT)) * (h * 0.022f);
            float tx = startX + iconW + gap + slideX;

            Paint.FontMetrics fm = textGalaxyPaint.getFontMetrics();
            float baseline = cy - (fm.ascent + fm.descent) * 0.5f;

            // Horizontal soft-edge alpha wipe across "Galaxy TV"
            float edge = tx + textTotalW * (reveal * 1.25f);
            float soft = textTotalW * 0.32f;
            float x0 = edge - soft;
            float x1 = edge;

            if (reveal < 0.99f) {
                LinearGradient g1 = new LinearGradient(
                        x0, 0, x1, 0,
                        Color.WHITE, Color.TRANSPARENT, Shader.TileMode.CLAMP);
                textGalaxyPaint.setShader(g1);
                LinearGradient g2 = new LinearGradient(
                        x0, 0, x1, 0,
                        Color.parseColor("#CBD5E1"), Color.TRANSPARENT, Shader.TileMode.CLAMP);
                textTvPaint.setShader(g2);
            } else {
                // Subtle shimmering specular sheen sweep across settled text
                float sheenT = clamp01((t - 2100f) / 1100f);
                if (sheenT > 0f && sheenT < 1f) {
                    float sx = tx - textTotalW * 0.3f + textTotalW * 1.6f * smoothstep(sheenT);
                    LinearGradient sh1 = new LinearGradient(
                            sx - textTotalW * 0.22f, 0, sx + textTotalW * 0.22f, 0,
                            new int[]{ Color.parseColor("#E8EEF8"), Color.WHITE, Color.parseColor("#93C5FD"), Color.WHITE, Color.parseColor("#E8EEF8") },
                            new float[]{ 0f, 0.35f, 0.5f, 0.65f, 1f },
                            Shader.TileMode.CLAMP);
                    textGalaxyPaint.setShader(sh1);
                    textTvPaint.setShader(sh1);
                } else {
                    textGalaxyPaint.setShader(null);
                    textTvPaint.setShader(null);
                }
            }

            canvas.drawText(word1, tx, baseline, textGalaxyPaint);
            canvas.drawText(word2, tx + w1, baseline, textTvPaint);
        }

        // 4. Four subtle cosmic pulsing dots underneath (matching Google Pixel TV preview_p1_045.png!)
        float dotsIn = easeOutCubic((t - 1550f) / 600f);
        if (dotsIn > 0.01f) {
            float dotY = cy + h * 0.112f;
            float dotSpacing = h * 0.022f;
            float baseRadius = h * 0.0044f;
            float dotsStartX = w * 0.5f - dotSpacing * 1.5f;

            for (int i = 0; i < 4; i++) {
                float phase = (t - 1550f) * 0.0065f - i * 0.65f;
                float wave = 0.5f + 0.5f * (float) Math.sin(phase);
                float r = baseRadius * (0.85f + 0.38f * wave);
                float dy = -h * 0.0045f * wave;
                int a = Math.round((150f + 105f * wave) * dotsIn);
                dotPaint.setColor(dotColors[i]);
                dotPaint.setAlpha(a);
                canvas.drawCircle(dotsStartX + i * dotSpacing, dotY + dy, r, dotPaint);
            }
        }

        // 5. Silky pure-OLED-black fade-out curtain at the end
        long fadeStart = TOTAL_MS - START_DELAY_MS - 580L;
        if (t > fadeStart) {
            float fp = smoothstep((t - fadeStart) / 580f);
            fadePaint.setAlpha(Math.round(255f * fp));
            canvas.drawRect(0, 0, w, h, fadePaint);
        }

        if (elapsed >= TOTAL_MS) {
            if (!doneFired) {
                doneFired = true;
                if (listener != null) listener.onAnimationDone();
            }
            return;
        }

        postInvalidateOnAnimation();
    }
}
