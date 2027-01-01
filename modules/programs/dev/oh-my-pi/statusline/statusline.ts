import type { ExtensionAPI, ExtensionContext } from "@oh-my-pi/pi-coding-agent";

import { providerDisplayName, providerLogo } from "@oh-my-pi/pi-catalog/compat/auth";

const WIDGET_KEY = "claude-code-three-line-statusline";
const ICON = {
  directory: "\uf4d4",
  git: "\uf418",
  context: "\u{F09D1}",
  model: "\u{F06A9}",
  moon: "",
  shortWindow: "\ue386",
  longWindow: "\u{F0A33}",
  month: "\uf073",
};
const PROVIDER_ICONS: Record<string, string> = {
  "kimi-code": ICON.moon,
  moonshot: ICON.moon,
};
const ANSI = {
  reset: "\x1b[0m",
  dim: "\x1b[2m",
  cyan: "\x1b[36m",
  yellow: "\x1b[33m",
  green: "\x1b[32m",
  red: "\x1b[31m",
  id: "\x1b[1;38;5;4m",
};
// 表示幅の計算ではANSIの制御文字を対象から外す。
// eslint-disable-next-line no-control-regex
const ANSI_PATTERN = /\x1b\[[0-9;]*m/g;

interface UsageLimit {
  label?: string;
  window?: {
    label?: string;
    durationMs?: number | null;
  };
  amount?: {
    usedFraction?: number;
  };
}

interface UsageReport {
  metadata?: {
    credentialId?: number;
  };
  limits?: UsageLimit[];
}

interface UsageResponse {
  reports?: UsageReport[];
}

interface StatuslineState {
  pi: ExtensionAPI;
  ctx: ExtensionContext;
  active: boolean;
  timers: Timer[];
  branch: string;
  commit: string;
  quotaProvider: string | null | undefined;
  quotaLines: string[];
  quotaRefreshing: boolean;
  credentialId: number | undefined;
}

const isActive = (state: StatuslineState): boolean => state.active;

const color = (text: string, code: string): string => {
  return `${code}${text}${ANSI.reset}`;
};

const meter = (percent: number): string => {
  const rounded = Math.round(percent);
  const filled = Math.min(10, Math.max(0, Math.round(percent / 10)));
  let level = ANSI.green;
  if (rounded >= 90) {
    level = ANSI.red;
  } else if (rounded >= 70) {
    level = ANSI.yellow;
  }
  const filledBar = color("█".repeat(filled), level);
  const emptyBar = color("░".repeat(10 - filled), ANSI.dim);
  const percentage = `${String(rounded).padStart(3, " ")}%`;

  return `${filledBar}${emptyBar} ${color(percentage, level)}`;
};

const visibleWidth = (text: string): number => {
  return Array.from(text.replace(ANSI_PATTERN, "")).length;
};

const joinColumns = (left: string, right: string, width: number): string => {
  if (!right) {
    return left;
  }
  const padding = " ".repeat(Math.max(0, width - visibleWidth(left)));

  return `${left}${padding}${color(" | ", ANSI.dim)}${right}`;
};

const displayPath = (cwd: string): string => {
  const home = process.env.HOME;
  if (!home) {
    return cwd;
  }
  if (cwd === home) {
    return "~";
  }
  if (cwd.startsWith(`${home}/`)) {
    return `~${cwd.slice(home.length)}`;
  }

  return cwd;
};

const formatQuota = (limit: UsageLimit): string => {
  const duration = limit.window?.durationMs;
  const shortWindow = duration === 18_000_000;
  const longWindow = duration === 604_800_000;
  let icon = ICON.month;
  if (shortWindow) {
    icon = ICON.shortWindow;
  } else if (longWindow) {
    icon = ICON.longWindow;
  }
  const label = String(
    limit.window?.label ?? limit.label ?? "quota",
  ).replace(/ limit$/i, "");
  const quota = `${icon} ${meter((limit.amount?.usedFraction ?? 0) * 100)}`;

  return shortWindow || longWindow
    ? quota
    : `${quota}${color(` (${label})`, ANSI.dim)}`;
};

const render = (state: StatuslineState): void => {
  if (!isActive(state)) {
    return;
  }

  const { ctx } = state;
  const model = ctx.models.current();
  const path = color(displayPath(ctx.cwd), ANSI.cyan);
  const pathColumn = `${ICON.directory} ${path}`;
  const commit = state.commit ? `:${color(state.commit, ANSI.id)}` : "";
  const gitColumn = state.branch
    ? `${ICON.git} ${color(state.branch, ANSI.green)}${commit}`
    : "";
  const contextPercent = ctx.getContextUsage()?.percent ?? 0;
  const contextColumn = `${ICON.context} ${meter(contextPercent)}`;
  const thinking = state.pi.getThinkingLevel();
  const modelName = model?.name ?? model?.id ?? "no-model";
  const provider = model?.provider;
  const logo = provider ? (providerLogo(provider) ?? provider) : undefined;
  const modelIcon = (logo && PROVIDER_ICONS[logo]) || ICON.model;
  const modelLabel = provider
    ? `${providerDisplayName(provider)}/${modelName}`
    : modelName;
  const thinkingLabel = thinking
    ? color(`(${thinking})`, ANSI.dim)
    : "";
  const modelColumn = `${modelIcon} ${color(modelLabel, ANSI.yellow)}${thinkingLabel}`;
  const firstQuota = state.quotaLines[0] ?? "";
  const secondQuota = state.quotaLines[1] ?? "";
  const width = Math.max(
    visibleWidth(contextColumn),
    visibleWidth(firstQuota),
  );

  ctx.ui.setWidget(
    WIDGET_KEY,
    [
      joinColumns(pathColumn, gitColumn, visibleWidth(pathColumn)),
      joinColumns(contextColumn, modelColumn, width),
      firstQuota ? joinColumns(firstQuota, secondQuota, width) : "",
    ],
    { placement: "belowEditor" },
  );
};

const updateGit = async (state: StatuslineState): Promise<void> => {
  try {
    const result = await state.pi.exec(
      "git",
      [
        "-C",
        state.ctx.cwd,
        "--no-optional-locks",
        "status",
        "--porcelain=v2",
        "--branch",
      ],
      { cwd: state.ctx.cwd, timeout: 5_000 },
    );
    if (!isActive(state)) {
      return;
    }

    let branch = "";
    let commit = "";
    if (result.code === 0) {
      for (const line of result.stdout.split("\n")) {
        const headPrefix = "# branch.head ";
        const oidPrefix = "# branch.oid ";
        if (line.startsWith(headPrefix)) {
          branch = line.slice(headPrefix.length);
        }
        if (line.startsWith(oidPrefix)) {
          commit = line.slice(oidPrefix.length);
        }
      }
    }
    state.branch = branch === "(detached)" ? "HEAD" : branch;
    state.commit = commit === "(initial)" ? "" : commit.slice(0, 8);
    render(state);
  } catch {
    // Gitが使えない場所ではパスだけを表示する。
    if (isActive(state)) {
      state.branch = "";
      state.commit = "";
      render(state);
    }
  }
};

const updateQuota = async (state: StatuslineState): Promise<void> => {
  if (state.quotaRefreshing || !isActive(state)) {
    return;
  }

  const provider = state.ctx.models.current()?.provider;
  if (state.quotaProvider !== provider) {
    state.quotaLines = [];
  }
  state.quotaProvider = provider;
  if (!provider) {
    render(state);

    return;
  }

  state.quotaRefreshing = true;
  try {
    const result = await state.pi.exec(
      "omp",
      ["usage", "--no-extensions", "--json", "--provider", provider],
      { cwd: state.ctx.cwd, timeout: 20_000 },
    );
    const currentProvider = state.ctx.models.current()?.provider;
    if (result.code !== 0 || !isActive(state) || currentProvider !== provider) {
      return;
    }

    const data = JSON.parse(result.stdout) as UsageResponse;
    const reports = Array.isArray(data.reports) ? data.reports : [];
    const credentialId = state.credentialId;
    const report = credentialId
      ? (reports.find(
        (candidate) => candidate.metadata?.credentialId === credentialId,
      ) ?? reports[0])
      : reports[0];
    const limits = (report?.limits ?? [])
      .filter((limit) => Number.isFinite(limit.amount?.usedFraction))
      .slice(0, 2);
    state.quotaLines = limits.map(formatQuota);
  } catch {
    // 一時的な取得失敗時は、同じプロバイダーの前回値を保持する。
  } finally {
    state.quotaRefreshing = false;
    if (isActive(state)) {
      render(state);
    }
  }
};

export default function extension(pi: ExtensionAPI): void {
  let current: StatuslineState | undefined;

  const stop = (): void => {
    if (!current) {
      return;
    }
    const state = current;
    current = undefined;
    state.active = false;
    for (const timer of state.timers) {
      state.ctx.clearTimer(timer);
    }
    state.ctx.ui.setWidget(WIDGET_KEY, undefined);
  };

  const start = (ctx: ExtensionContext): void => {
    if (ctx.mode !== "tui" || ctx.agent.kind === "sub") {
      return;
    }
    stop();
    const state: StatuslineState = {
      pi,
      ctx,
      active: true,
      timers: [],
      branch: "",
      commit: "",
      quotaProvider: null,
      quotaLines: [],
      quotaRefreshing: false,
      credentialId: undefined,
    };
    current = state;

    render(state);
    state.timers = [
      ctx.setInterval(() => {
        const provider = ctx.models.current()?.provider;
        if (state.quotaProvider !== provider) {
          void updateQuota(state);
        }
        render(state);
      }, 1_000),
      ctx.setInterval(() => updateGit(state), 5_000),
      ctx.setInterval(() => updateQuota(state), 60_000),
    ];
    void updateGit(state);
    void updateQuota(state);
  };

  pi.on("session_start", (_event, ctx) => start(ctx));
  pi.on("session_switch", (_event, ctx) => start(ctx));
  pi.on("session_before_switch", stop);
  pi.on("session_shutdown", stop);

  const refresh = (_event: unknown, ctx: ExtensionContext): void => {
    const state = current;
    if (state?.ctx !== ctx) {
      return;
    }
    render(state);
  };
  pi.on("turn_start", refresh);
  pi.on("turn_end", refresh);
  pi.on("agent_end", refresh);
  pi.on("session_branch", refresh);
  pi.on("session_compact", refresh);
  pi.on("session_clear", refresh);

  pi.on("after_provider_response", (event, ctx) => {
    const state = current;
    if (state?.ctx !== ctx || !event.credentialId) {
      return;
    }
    state.credentialId = event.credentialId;
    void updateQuota(state);
  });
}
