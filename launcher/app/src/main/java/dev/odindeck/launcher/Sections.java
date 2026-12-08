package dev.odindeck.launcher;

enum Sections {
    HOME, GAMES, CLOUD, SETTINGS;

    Sections left() {
        return this == HOME ? HOME : values()[ordinal() - 1];
    }

    Sections right() {
        return this == SETTINGS ? SETTINGS : values()[ordinal() + 1];
    }

    static Sections fromName(String name) {
        for (Sections section : values()) {
            if (section.name().equals(name)) {
                return section;
            }
        }
        return HOME;
    }
}
