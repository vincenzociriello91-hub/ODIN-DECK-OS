import unittest

from odin_deck.profile_session import ProfileStack, start_profile


class ProfileSessionTests(unittest.TestCase):
    def test_round_trip_restores_present_and_missing_preferences(self):
        original = {"hud": "hidden", "theme": "dark"}
        applied, session = start_profile(
            original, {"hud": "compact", "controller_navigation": "simplified"}
        )

        self.assertEqual(
            applied,
            {"hud": "compact", "controller_navigation": "simplified", "theme": "dark"},
        )
        self.assertEqual(session.restore(applied), original)
        self.assertEqual(original, {"hud": "hidden", "theme": "dark"})
        self.assertEqual(applied["hud"], "compact")

    def test_restore_preserves_external_changes_and_deleted_keys(self):
        applied, session = start_profile(
            {"hud": "hidden", "controller_navigation": "standard"},
            {"hud": "compact", "controller_navigation": "simplified"},
        )
        applied["hud"] = "detailed"
        del applied["controller_navigation"]
        applied["theme"] = "light"
        self.assertEqual(session.restore(applied), {"hud": "detailed", "theme": "light"})

    def test_restore_is_idempotent_when_preferences_are_unchanged(self):
        applied, session = start_profile({"hud": "hidden"}, {"hud": "compact"})
        restored = session.restore(applied)
        self.assertEqual(session.restore(restored), restored)

    def test_matching_preference_is_not_claimed_by_the_session(self):
        applied, session = start_profile({"hud": "compact"}, {"hud": "compact"})
        self.assertEqual(session.changes, ())
        self.assertEqual(session.restore(applied), {"hud": "compact"})

    def test_empty_profile_preserves_state(self):
        original = {"theme": "dark"}
        applied, session = start_profile(original, {})
        self.assertEqual(applied, original)
        self.assertIsNot(applied, original)
        self.assertEqual(session.changes, ())

    def test_invalid_profiles_are_rejected_without_mutating_current(self):
        original = {"hud": "hidden"}
        for invalid in (
            {"hud": "compact", "cpu": "overclock"},
            {"hud": "unknown"},
            {"hud": ["compact"]},
        ):
            with self.subTest(invalid=invalid):
                with self.assertRaises(ValueError):
                    start_profile(original, invalid)
                self.assertEqual(original, {"hud": "hidden"})

    def test_invalid_prior_snapshot_is_rejected(self):
        with self.assertRaises(ValueError):
            start_profile({"hud": None}, {"hud": "compact"})


    def test_nested_sessions_restore_in_reverse_order(self):
        stack = ProfileStack({"hud": "hidden"})
        first = stack.start({"hud": "compact"})
        second = stack.start({"hud": "detailed"})
        self.assertEqual(stack.preferences["hud"], "detailed")
        self.assertEqual(stack.restore(second), {"hud": "compact"})
        self.assertEqual(stack.restore(first), {"hud": "hidden"})

    def test_out_of_order_or_repeated_restore_rejected(self):
        stack = ProfileStack({"hud": "hidden"})
        first = stack.start({"hud": "compact"})
        second = stack.start({"hud": "detailed"})
        with self.assertRaises(ValueError):
            stack.restore(first)
        self.assertEqual(stack.preferences, {"hud": "detailed"})
        stack.restore(second)
        stack.restore(first)
        with self.assertRaises(ValueError):
            stack.restore(first)

    def test_foreign_session_and_external_dict_mutation_rejected(self):
        stack = ProfileStack({"hud": "hidden"})
        session = stack.start({"hud": "compact"})
        foreign = ProfileStack({"hud": "hidden"}).start({"hud": "compact"})
        with self.assertRaises(ValueError):
            stack.restore(foreign)
        copy = stack.preferences
        copy["hud"] = "detailed"
        self.assertEqual(stack.preferences, {"hud": "compact"})
        self.assertEqual(stack.restore(session), {"hud": "hidden"})

    def test_recovers_nested_session_when_start_result_is_lost(self):
        stack = ProfileStack({"hud": "hidden"})
        first = stack.start({"hud": "compact"})
        stack.start({"hud": "detailed"})
        active = stack.active_session
        self.assertIsNotNone(active)
        self.assertIsNot(active, first)
        self.assertEqual(stack.restore(active), {"hud": "compact"})
        self.assertIs(stack.active_session, first)
        self.assertEqual(stack.restore(first), {"hud": "hidden"})
        self.assertIsNone(stack.active_session)

    def test_invalid_start_preserves_active_session_and_preferences(self):
        stack = ProfileStack({"hud": "hidden"})
        active = stack.start({"hud": "compact"})
        with self.assertRaises(ValueError):
            stack.start({"hud": "invalid"})
        self.assertIs(stack.active_session, active)
        self.assertEqual(stack.preferences, {"hud": "compact"})


if __name__ == "__main__":
    unittest.main()
