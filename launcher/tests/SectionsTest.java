package dev.odindeck.launcher;

public final class SectionsTest {
    public static void main(String[] args) {
        expect(Sections.HOME.left(), Sections.HOME);
        expect(Sections.HOME.right(), Sections.GAMES);
        expect(Sections.GAMES.left(), Sections.HOME);
        expect(Sections.GAMES.right(), Sections.CLOUD);
        expect(Sections.CLOUD.left(), Sections.GAMES);
        expect(Sections.CLOUD.right(), Sections.SETTINGS);
        expect(Sections.SETTINGS.left(), Sections.CLOUD);
        expect(Sections.SETTINGS.right(), Sections.SETTINGS);
        for (Sections section : Sections.values()) {
            expect(Sections.fromName(section.name()), section);
        }
        expect(Sections.fromName(null), Sections.HOME);
        expect(Sections.fromName("unknown"), Sections.HOME);
        System.out.println("14 navigation and state assertions passed.");
    }

    private static void expect(Sections actual, Sections expected) {
        if (actual != expected) {
            throw new AssertionError("Expected " + expected + ", got " + actual);
        }
    }
}
