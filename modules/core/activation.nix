{
  # nix-darwinのアクティベーションに処理を追加
  # nix-darwinは決まった名前のactivationScriptsだけを実行し、postActivationへの追記の順序はmkBefore・mkAfterとモジュールの読み込み順で決まるため、
  # 名前と依存関係を持つエントリーとして宣言してpostActivationに追記
  # 順序はNixOSの`system.activationScripts`と同じく`lib.stringAfter`で指定
  dotfiles.modules.darwin.core.activation =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.system.activationScript;

      entryType = lib.types.submodule {
        options = {
          deps = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Names of the entries to run before this entry.";
          };
          text = lib.mkOption {
            type = lib.types.lines;
            description = "Shell script to run.";
          };
        };
      };

      entries = lib.mapAttrs (
        name: entry:
        let
          normalized = if builtins.isString entry then lib.stringsWithDeps.noDepEntry entry else entry;
        in
        normalized
        // {
          text = ''
            # ${name}
            ${normalized.text}
          '';
        }
      ) cfg;

      entryList = lib.mapAttrsToList (name: entry: entry // { inherit name; }) entries;
      sorted = lib.toposort (a: b: builtins.elem a.name b.deps) entryList;

      missingDeps = lib.concatMap (
        entry: map (dep: "${entry.name} -> ${dep}") (lib.filter (dep: !entries ? ${dep}) entry.deps)
      ) entryList;
    in
    {
      options.dotfiles.system.activationScript = lib.mkOption {
        type = lib.types.attrsOf (lib.types.either lib.types.str entryType);
        default = { };
        description = ''
          Shell script snippets to run during nix-darwin activation, after the home-manager activation.
        '';
      };

      config = lib.mkIf (cfg != { }) {
        assertions = [
          {
            assertion = missingDeps == [ ];
            message = "dotfiles.system.activationScript: unknown dependencies: ${lib.concatStringsSep ", " missingDeps}";
          }
          {
            assertion = sorted ? result;
            message = "dotfiles.system.activationScript: dependency cycle: ${
              lib.concatMapStringsSep " -> " (entry: entry.name) (sorted.cycle or [ ])
            }";
          }
        ];

        # home-managerのnix-darwinモジュールは優先度を指定せずにpostActivationへ追記するため、mkAfterで末尾に追加
        system.activationScripts.postActivation.text = lib.mkAfter (
          lib.concatMapStringsSep "\n" (entry: entry.text) (sorted.result or [ ])
        );
      };
    };
}
