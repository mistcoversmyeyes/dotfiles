import { theme } from "herdr";
import { mode, overrides, defaults } from "./browser-colors.js";

function diffTint(color) {
  return /^#[0-9a-f]{6}([0-9a-f]{2})?$/i.test(color) ? color.slice(0, 7) + "28" : undefined;
}

export function palette() {
  if (mode === "vscode") return { ...defaults, ...overrides };

  const herdr = theme();
  const colors = {
    panel: herdr.background,
    surface: herdr.surface,
    border: herdr.border,
    foreground: herdr.foreground,
    muted: herdr.muted,
    accent: herdr.accent,
    selected: herdr.selected,
    hover: herdr.hover,
    badge: herdr.raised,
    badgeBorder: herdr.input,
    badgeIcon: herdr.background,
    controlBorder: herdr.input,
    checked: herdr.selected,
    searchMatch: herdr.blocked,
    added: herdr.done,
    removed: herdr.ansi1,
    modified: herdr.blocked,
    diffAdded: diffTint(herdr.done),
    diffRemoved: diffTint(herdr.ansi1),
    worktree: herdr.dim,
    lanes: [herdr.ansi4, herdr.ansi5, herdr.ansi2, herdr.ansi3, herdr.ansi6, herdr.ansi1].filter(Boolean),
  };
  return {
    ...defaults,
    ...Object.fromEntries(Object.entries(colors).filter(([key, v]) => key === "lanes" ? v.length : v)),
    ...overrides,
  };
}
