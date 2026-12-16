{
  lib,
  pkgs,
  # strict = false: ジョブが失敗した場合警告を出力して`exit 0`で終了
  # strict = true: ジョブが失敗した場合`exit 1`で終了
  strict ? false,
  # environment: ジョブのEnvironmentVariablesに期待する値。`launchctl print`の出力とここに列挙した値が一致するまで待機
  environment ? { },
}:
let
  sed = lib.getExe pkgs.gnused;

  # `strict=falseでジョブが失敗した場合警告を出力して`exit 0`で終了
  onFailure =
    message:
    if strict then
      ":"
    else
      ''
        warn "${message}"
        exit 0
      '';

  checkEnvironment = lib.concatStrings (
    lib.mapAttrsToList (name: value: ''
      actual=$(printf '%s\n' "$output" | ${sed} -n $'/^\tenvironment = {/,/^\t}/s/^\t\t'${lib.escapeShellArg name}$' => //p')
      if [[ "$actual" != ${lib.escapeShellArg value} ]]; then
        # 期待する値と異なる場合は待機
        ready=false
      fi
    '') environment
  );
in
# launchdのジョブが成功するまで待機するスクリプト
# 第一引数はサービスのターゲット（例: `system/org.nixos.activate-agenix`, `gui/$UID/org.nix-community.home.activate-agenix`）
# 第二引数は待機時間の上限（秒）
# home-managerの`restartRunningAgent`と同じく`launchctl print`の出力から状態を取得
pkgs.writeShellScript "wait-for-launchd-job" ''
  service=$1
  timeout=$2
  deadline=$((SECONDS + timeout))

  warn() {
    printf 'warning: %s\n' "$1" >&2
  }

  while :; do
    ready=false
    if ! output=$(/bin/launchctl print "$service" 2>/dev/null); then
      ${onFailure "Cannot inspect running state of '$service'"}
    else
      state=$(printf '%s\n' "$output" | ${sed} -n $'s/^\tstate = //p')
      pid=$(printf '%s\n' "$output" | ${sed} -n $'s/^\tpid = //p')
      exitCode=$(printf '%s\n' "$output" | ${sed} -n $'s/^\tlast exit code = //p')
      if [[ "$pid" =~ ^[1-9][0-9]*$ ]]; then
        # PIDが表示されている場合は実行中
        :
      elif [[ -z "$pid" && ( "$state" == "not running" || "$state" == "spawn scheduled" ) ]]; then
        # 終了コードが0以外の場合はlaunchdの再実行を待機
        if [[ "$exitCode" == "0" ]]; then
          ready=true
        fi
      else
        ${onFailure "Cannot determine running state of '$service': state=$state pid=$pid"}
      fi
      ${checkEnvironment}
      if $ready; then
        exit 0
      fi
    fi

    if ((SECONDS >= deadline)); then
      warn "'$service' did not finish within $timeout seconds: last exit code=$exitCode"
      exit ${if strict then "1" else "0"}
    fi

    sleep 1
  done
''
