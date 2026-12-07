"""Reversible gaming preferences for an in-memory launcher prototype."""

from collections.abc import Mapping
from dataclasses import dataclass

# Launcher preferences only. No setting denotes a hardware write.
_CHOICES = {
    "hud": frozenset({"hidden", "compact", "detailed"}),
    "controller_navigation": frozenset({"standard", "simplified"}),
}


@dataclass(frozen=True)
class PreferenceChange:
    key: str
    previous: str | None
    applied: str


@dataclass(frozen=True)
class ProfileSession:
    """Snapshot of the keys this session actually changed."""

    changes: tuple[PreferenceChange, ...]

    def restore(self, current: Mapping[str, str]) -> dict[str, str]:
        """Restore owned values and preserve edits made while playing."""
        restored = dict(current)
        for change in self.changes:
            if restored.get(change.key) != change.applied:
                continue
            if change.previous is None:
                del restored[change.key]
            else:
                restored[change.key] = change.previous
        return restored


def start_profile(
    current: Mapping[str, str], profile: Mapping[str, str]
) -> tuple[dict[str, str], ProfileSession]:
    """Validate a profile and return new preferences plus its rollback snapshot."""
    requested = dict(profile)
    for key, value in requested.items():
        if key not in _CHOICES or not isinstance(value, str) or value not in _CHOICES[key]:
            raise ValueError(f"Unsupported gaming preference: {key!r}")
        if key in current and not isinstance(current[key], str):
            raise ValueError(f"Unsupported current preference type: {key!r}")

    changes = tuple(
        PreferenceChange(key, current.get(key), value)
        for key, value in requested.items()
        if current.get(key) != value
    )
    return {**current, **requested}, ProfileSession(changes)


class ProfileStack:
    """Serializes nested sessions: only the most recent session can close.

    This is an in-memory prototype; external writers still require ownership
    tracking in the eventual Android implementation.
    """

    def __init__(self, initial: Mapping[str, str]):
        self._current = dict(initial)
        self._sessions: list[ProfileSession] = []

    @property
    def preferences(self) -> dict[str, str]:
        """Return a copy so callers cannot mutate stack state accidentally."""
        return dict(self._current)

    def start(self, profile: Mapping[str, str]) -> ProfileSession:
        updated, session = start_profile(self._current, profile)
        self._current = updated
        self._sessions.append(session)
        return session

    def restore(self, session: ProfileSession) -> dict[str, str]:
        """Close a session once, in LIFO order; reject stale/foreign sessions."""
        if not self._sessions or self._sessions[-1] is not session:
            raise ValueError("Profile sessions must be restored in LIFO order")
        self._current = session.restore(self._current)
        self._sessions.pop()
        return self.preferences
