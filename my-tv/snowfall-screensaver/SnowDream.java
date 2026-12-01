package com.livingroom.snowfall;

import android.service.dreams.DreamService;

/** Screensaver: falling snow over a night sky with a clock. No permissions, no network. */
public class SnowDream extends DreamService {
    private SnowView view;

    @Override
    public void onAttachedToWindow() {
        super.onAttachedToWindow();
        setInteractive(false);
        setFullscreen(true);
        view = new SnowView(this);
        setContentView(view);
    }

    @Override
    public void onDreamingStarted() {
        super.onDreamingStarted();
        if (view != null) view.setRunning(true);
    }

    @Override
    public void onDreamingStopped() {
        if (view != null) view.setRunning(false);
        super.onDreamingStopped();
    }
}
