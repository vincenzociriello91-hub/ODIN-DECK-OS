package dev.odindeck.launcher;

import android.app.Activity;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.KeyEvent;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

public final class LauncherActivity extends Activity {
    private static final String SECTION_KEY = "section";
    private static final int BACKGROUND = Color.rgb(19, 24, 27);
    private static final int SURFACE = Color.rgb(32, 40, 45);
    private static final int ACCENT = Color.rgb(253, 185, 112);
    private static final int INK = Color.rgb(244, 241, 235);
    private static final int MUTED = Color.rgb(177, 188, 192);

    private final Button[] tabs = new Button[Sections.values().length];
    private Sections current = Sections.HOME;
    private TextView heading;
    private TextView body;

    @Override
    public void onCreate(Bundle savedState) {
        super.onCreate(savedState);
        if (savedState != null) {
            current = Sections.fromName(savedState.getString(SECTION_KEY));
        }

        ScrollView scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        scroll.setBackgroundColor(BACKGROUND);
        LinearLayout page = new LinearLayout(this);
        page.setOrientation(LinearLayout.VERTICAL);
        page.setPadding(dp(20), dp(20), dp(20), dp(20));
        scroll.addView(page);

        TextView brand = text(R.string.app_name, 16, ACCENT);
        brand.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        page.addView(brand);

        LinearLayout navigation = new LinearLayout(this);
        navigation.setOrientation(LinearLayout.HORIZONTAL);
        navigation.setLayoutDirection(LinearLayout.LAYOUT_DIRECTION_LTR);
        LinearLayout.LayoutParams navigationParams = new LinearLayout.LayoutParams(-1, -2);
        navigationParams.setMargins(0, dp(18), 0, dp(18));
        page.addView(navigation, navigationParams);
        for (Sections section : Sections.values()) {
            Button tab = new Button(this);
            tab.setText(title(section));
            tab.setAllCaps(false);
            tab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tab.setMinHeight(dp(52));
            tab.setMinimumWidth(0);
            tab.setPadding(dp(3), dp(6), dp(3), dp(6));
            tab.setFocusableInTouchMode(true);
            tab.setOnFocusChangeListener((view, focused) -> {
                if (focused) {
                    show(section);
                } else {
                    style(tab, section == current);
                }
            });
            tab.setOnClickListener(view -> show(section));
            tab.setOnKeyListener((view, keyCode, event) -> moveFocus(section, keyCode, event));
            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(0, -2, 1);
            params.setMargins(dp(2), 0, dp(2), 0);
            navigation.addView(tab, params);
            tabs[section.ordinal()] = tab;
        }

        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setPadding(dp(20), dp(20), dp(20), dp(24));
        panel.setBackground(shape(SURFACE, SURFACE));
        page.addView(panel, new LinearLayout.LayoutParams(-1, -2));
        heading = text(title(current), 28, INK);
        heading.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        heading.setAccessibilityHeading(true);
        panel.addView(heading);
        body = text(message(current), 16, MUTED);
        body.setPadding(0, dp(8), 0, 0);
        panel.addView(body);

        Sections initial = current;
        setContentView(scroll);
        show(initial);
        tabs[initial.ordinal()].requestFocus();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        outState.putString(SECTION_KEY, current.name());
        super.onSaveInstanceState(outState);
    }

    private boolean moveFocus(Sections from, int keyCode, KeyEvent event) {
        Sections destination;
        switch (keyCode) {
            case KeyEvent.KEYCODE_DPAD_LEFT:
                destination = from.left();
                break;
            case KeyEvent.KEYCODE_DPAD_RIGHT:
                destination = from.right();
                break;
            default:
                return false;
        }
        if (event.getAction() == KeyEvent.ACTION_DOWN && destination != from) {
            tabs[destination.ordinal()].requestFocus();
        }
        return true;
    }

    private void show(Sections section) {
        current = section;
        heading.setText(title(section));
        body.setText(message(section));
        for (Sections candidate : Sections.values()) {
            style(tabs[candidate.ordinal()], candidate == section);
        }
    }

    private void style(Button tab, boolean active) {
        tab.setSelected(active);
        tab.setTextColor(active ? BACKGROUND : INK);
        tab.setBackground(shape(active ? ACCENT : SURFACE, tab.hasFocus() ? Color.WHITE : SURFACE));
    }

    private GradientDrawable shape(int fill, int border) {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(fill);
        shape.setCornerRadius(dp(10));
        shape.setStroke(dp(2), border);
        return shape;
    }

    private TextView text(int resource, int size, int color) {
        TextView view = new TextView(this);
        view.setText(resource);
        view.setTextSize(TypedValue.COMPLEX_UNIT_SP, size);
        view.setTextColor(color);
        return view;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private static int title(Sections section) {
        return switch (section) {
            case HOME -> R.string.home;
            case GAMES -> R.string.games;
            case CLOUD -> R.string.cloud;
            case SETTINGS -> R.string.settings;
        };
    }

    private static int message(Sections section) {
        return switch (section) {
            case HOME -> R.string.home_body;
            case GAMES -> R.string.games_body;
            case CLOUD -> R.string.cloud_body;
            case SETTINGS -> R.string.settings_body;
        };
    }
}
