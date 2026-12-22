{ lib, pkgs }:
let
  inherit (lib) types;

  jsonType = (pkgs.formats.json { }).type;

  # Ardiaのsettings.schemaが返す内容と同じファイル
  rows = lib.importJSON pkgs.ardia.settingSchemas;
  configRows = lib.filter (row: row.writable) rows;

  toType =
    s:
    let
      names = lib.toList (s.type or [ ]);
      baseNames = lib.remove "null" names;
      name = lib.head baseNames;
      hasRange = s ? minimum && s ? maximum;

      base =
        if s ? enum then
          types.enum s.enum
        else if lib.length baseNames != 1 then
          jsonType
        else if name == "boolean" then
          types.bool
        else if name == "string" then
          types.str
        else if name == "integer" then
          if hasRange then types.ints.between s.minimum s.maximum else types.int
        else if name == "number" then
          if hasRange then types.numbers.between s.minimum s.maximum else types.number
        else if name == "array" then
          types.listOf (if s ? items then toType s.items else jsonType)
        else if name == "object" then
          if s ? properties then
            types.submodule { options = lib.mapAttrs (toOption (s.required or [ ])) s.properties; }
          else if lib.isAttrs (s.additionalProperties or null) then
            types.attrsOf (toType s.additionalProperties)
          else
            types.attrsOf jsonType
        else
          jsonType;
    in
    if lib.elem "null" names then types.nullOr base else base;

  toOption =
    required: name: s:
    lib.mkOption (
      lib.optionalAttrs (s ? description) { inherit (s) description; }
      // (
        if lib.elem name required then
          { type = toType s; }
        else
          {
            type = types.nullOr (toType s);
            # 必須でないキーの既定値はnull
            default = null;
          }
          // lib.optionalAttrs (s ? default) {
            defaultText = lib.literalMD "`null`, which leaves Ardia's own default (`${builtins.toJSON s.default}`) in effect";
          }
      )
    );

  removeNulls =
    value:
    if lib.isAttrs value then
      lib.mapAttrs (_: removeNulls) (lib.filterAttrs (_: v: v != null) value)
    else if lib.isList value then
      map removeNulls value
    else
      value;
  schemaOptions = lib.listToAttrs (
    map (
      row: lib.nameValuePair row.key (toOption [ ] row.key (row.schema // { inherit (row) default; }))
    ) configRows
  );

  unset =
    type: description:
    lib.mkOption {
      type = types.nullOr type;
      default = null;
      inherit description;
    };

  # 操作に伴って変化するサイドバーの幅とヒントの表示回数を除いた、設定の既定値
  schemaDefaults = lib.listToAttrs (
    map (row: lib.nameValuePair row.key row.default) (
      lib.filter (
        row:
        !lib.elem row.key [
          "sidebarWidth"
          "copyUrlHintsShown"
        ]
      ) rows
    )
  );
in
{
  inherit removeNulls schemaDefaults unset;

  schemaOptions = lib.mapAttrs (
    key: description:
    schemaOptions.${key} // lib.optionalAttrs (description != null) { inherit description; }
  );
  schemaValues =
    groups: lib.mergeAttrsList (map (lib.filterAttrs (key: _: schemaOptions ? ${key})) groups);
}
