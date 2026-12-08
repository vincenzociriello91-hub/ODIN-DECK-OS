package dev.odindeck.launcher;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.ApplicationInfo;
import android.content.pm.ResolveInfo;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Build;
import android.util.TypedValue;
import android.view.KeyEvent;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.text.Collator;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;

public final class LauncherActivity extends Activity {
    private static final String SECTION_KEY = "section";
    private static final String FAVORITE_KEY = "favorite_game";
    private static final String GAME_KEY = "focused_game";
    private static final int BACKGROUND = Color.rgb(19, 24, 27);
    private static final int SURFACE = Color.rgb(32, 40, 45);
    private static final int ACCENT = Color.rgb(253, 185, 112);
    private static final int INK = Color.rgb(244, 241, 235);
    private static final int MUTED = Color.rgb(177, 188, 192);

    private final Button[] tabs = new Button[Sections.values().length];
    private Sections current = Sections.HOME;
    private TextView heading;
    private TextView body;
    private LinearLayout gameList;
    private String returnGame;
    private final Runnable recheckGames = () -> {
        if (current == Sections.GAMES) {
            refreshGamesKeepingFocus();
        }
    };
    private final BroadcastReceiver packageChanges = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (current == Sections.GAMES && !(Intent.ACTION_PACKAGE_REMOVED.equals(intent.getAction())
                    && intent.getBooleanExtra(Intent.EXTRA_REPLACING, false))) {
                refreshGamesKeepingFocus();
            }
        }
    };

    private record Game(ComponentName component, String label) {}

    @Override
    public void onCreate(Bundle savedState) {
        super.onCreate(savedState);
        if (savedState != null) {
            current = Sections.fromName(savedState.getString(SECTION_KEY));
            returnGame = savedState.getString(GAME_KEY);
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
        gameList = new LinearLayout(this);
        gameList.setOrientation(LinearLayout.VERTICAL);
        panel.addView(gameList, new LinearLayout.LayoutParams(-1, -2));

        Sections initial = current;
        setContentView(scroll);
        show(initial);
        tabs[initial.ordinal()].requestFocus();
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        outState.putString(SECTION_KEY, current.name());
        View focus = getCurrentFocus();
        outState.putString(GAME_KEY, focus != null && focus.getTag() instanceof String game
                ? game : returnGame);
        super.onSaveInstanceState(outState);
    }

    @Override
    protected void onStart() {
        super.onStart();
        var changes = new IntentFilter(Intent.ACTION_PACKAGE_ADDED);
        changes.addAction(Intent.ACTION_PACKAGE_REMOVED);
        changes.addAction(Intent.ACTION_PACKAGE_CHANGED);
        changes.addDataScheme("package");
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(packageChanges, changes, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(packageChanges, changes);
        }
    }

    @Override
    protected void onStop() {
        gameList.removeCallbacks(recheckGames);
        unregisterReceiver(packageChanges);
        super.onStop();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (current == Sections.GAMES) {
            refreshGamesKeepingFocus();
        }
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (gameList == null) {
            return;
        }
        gameList.removeCallbacks(recheckGames);
        if (hasFocus && current == Sections.GAMES) {
            // The window can return before PackageManager drops an uninstalled game.
            gameList.postDelayed(recheckGames, 750);
            gameList.postDelayed(recheckGames, 3000);
        }
    }

    private void refreshGamesKeepingFocus() {
        View focus = getCurrentFocus();
        String component = returnGame;
        if (component == null && focus != null && focus.getTag() instanceof String game) {
            component = game;
        }
        returnGame = null;
        refreshGames();
        if (component != null) {
            View button = gameList.findViewWithTag(component);
            if (button == null || !button.requestFocus()) {
                tabs[Sections.GAMES.ordinal()].requestFocus();
            }
        }
    }

    private boolean moveFocus(Sections from, int keyCode, KeyEvent event) {
        Sections destination;
        switch (keyCode) {
            case KeyEvent.KEYCODE_DPAD_DOWN:
                if (from != Sections.GAMES || gameList.getChildCount() == 0) {
                    return false;
                }
                if (event.getAction() == KeyEvent.ACTION_DOWN) {
                    gameList.getChildAt(0).requestFocus();
                }
                return true;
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
        if (section == Sections.GAMES) {
            refreshGames();
        } else {
            gameList.setVisibility(View.GONE);
        }
        for (Sections candidate : Sections.values()) {
            style(tabs[candidate.ordinal()], candidate == section);
        }
    }

    private void refreshGames() {
        var byComponent = new LinkedHashMap<ComponentName, Game>();
        Intent launcher = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
        for (ResolveInfo entry : getPackageManager().queryIntentActivities(launcher, 0)) {
            var activity = entry.activityInfo;
            if (activity == null || !activity.exported || activity.packageName.equals(getPackageName())) {
                continue;
            }
            var app = activity.applicationInfo;
            if (app.category != ApplicationInfo.CATEGORY_GAME
                    && (app.flags & ApplicationInfo.FLAG_IS_GAME) == 0) {
                continue;
            }
            var component = new ComponentName(activity.packageName, activity.name);
            CharSequence label = entry.loadLabel(getPackageManager());
            byComponent.putIfAbsent(component, new Game(component,
                    label == null || label.length() == 0 ? activity.packageName : label.toString()));
        }
        var preferences = getPreferences(MODE_PRIVATE);
        var favorite = ComponentName.unflattenFromString(preferences.getString(FAVORITE_KEY, ""));
        if (favorite != null && !byComponent.containsKey(favorite)) {
            preferences.edit().remove(FAVORITE_KEY).apply();
        }
        var games = new ArrayList<>(byComponent.values());
        games.sort(Comparator.<Game, Boolean>comparing(game -> !game.component().equals(favorite))
                .thenComparing(Game::label, Collator.getInstance())
                .thenComparing(game -> game.component().flattenToString()));
        gameList.removeAllViews();
        gameList.setVisibility(View.VISIBLE);
        body.setText(games.isEmpty() ? R.string.games_body : R.string.games_hint);
        for (Game game : games) {
            var button = new Button(this);
            boolean pinned = game.component().equals(favorite);
            button.setText(pinned ? getString(R.string.favorite_game, game.label()) : game.label());
            button.setAllCaps(false);
            button.setFocusableInTouchMode(true);
            button.setTag(game.component().flattenToString());
            button.setOnFocusChangeListener((view, focus) -> style(button, focus));
            button.setOnClickListener(view -> launchGame(game));
            boolean first = gameList.getChildCount() == 0;
            button.setOnKeyListener((view, key, event) -> {
                if (key == KeyEvent.KEYCODE_BUTTON_Y) {
                    if (event.getAction() == KeyEvent.ACTION_DOWN && event.getRepeatCount() == 0) {
                        setFavorite(game, pinned);
                    }
                    return true;
                }
                if (!first || key != KeyEvent.KEYCODE_DPAD_UP) {
                    return false;
                }
                if (event.getAction() == KeyEvent.ACTION_DOWN) {
                    tabs[Sections.GAMES.ordinal()].requestFocus();
                }
                return true;
            });
            style(button, false);
            gameList.addView(button, new LinearLayout.LayoutParams(-1, -2));
        }
    }

    private void setFavorite(Game game, boolean pinned) {
        var editor = getPreferences(MODE_PRIVATE).edit();
        if (pinned) {
            editor.remove(FAVORITE_KEY);
        } else {
            editor.putString(FAVORITE_KEY, game.component().flattenToString());
        }
        editor.apply();
        refreshGamesKeepingFocus();
    }

    private void launchGame(Game game) {
        try {
            startActivity(Intent.makeMainActivity(game.component()));
            returnGame = game.component().flattenToString();
        } catch (ActivityNotFoundException | SecurityException error) {
            tabs[Sections.GAMES.ordinal()].requestFocus();
            refreshGames();
            body.setText(R.string.game_unavailable);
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
