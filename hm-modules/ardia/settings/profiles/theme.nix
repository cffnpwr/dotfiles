{ lib }:
let
  inherit (lib) mkOption types;

  themeLookOptions = {
    colors = mkOption {
      type = types.addCheck (types.listOf (types.strMatching "#[0-9a-fA-F]{6}")) (
        colors: lib.length colors >= 1 && lib.length colors <= 3
      );
      example = [
        "#E63BFF"
        "#3B6BFF"
      ];
      description = "One to three theme colors in the form `#rrggbb`. Two or more colors form a gradient.";
    };
    intensity = mkOption {
      type = types.numbers.between 0 1;
      default = 0.6;
      description = "Intensity, from 0 to 1.";
    };
    grain = mkOption {
      type = types.numbers.between 0 1;
      default = 0;
      description = "Noise, from 0 to 1.";
    };
    texture = mkOption {
      type = types.enum [
        "grain"
        "sand"
        "denim"
        "tweed"
      ];
      default = "grain";
      description = "Pattern of the noise.";
    };
    translucency = mkOption {
      type = types.numbers.between 0 1;
      default = 1;
      description = "Pass-through blur, from 0 to 1.";
    };
    angle = mkOption {
      type = types.nullOr (types.ints.between 0 359);
      default = null;
      defaultText = lib.literalMD "`null`, which leaves Ardia's own default (`135`) in effect";
      description = "Direction of the gradient in degrees.";
    };
  };

in
types.submodule {
  options = themeLookOptions // {
    mode = mkOption {
      type = types.enum [
        "auto"
        "light"
        "dark"
      ];
      default = "auto";
      description = "Appearance. `auto` matches the system.";
    };
    dark = mkOption {
      type = types.nullOr (types.submodule { options = themeLookOptions; });
      default = null;
      description = "Look used in the dark appearance. `null` uses the same look in both appearances.";
    };
  };
}
