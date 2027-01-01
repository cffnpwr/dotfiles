{ inputs, ... }:
{
  dotfiles.modules.common.core.nixpkgs = {
    nixpkgs.config.allowUnfree = true;
    nixpkgs.overlays = [
      # numtideのバイナリキャッシュを使うため、llm-agents.nixのnixpkgsでビルドしたpackagesを使用
      (_final: prev: {
        llm-agents = inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system};
      })

      inputs.go-overlay.overlays.default
      inputs.fenix.overlays.default
      inputs.omp.overlays.default

      # 自作パッケージ
      (import ../../pkgs)
    ];
  };
}
