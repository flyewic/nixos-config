# Pure Nix option-tree -> JSON IR extractor for generating TypeScript `.d.ts` files.
# Walks `lib.types.*` safely with a depth cap so recursive/large modules never blow up.
{ lib }:
let
  tryDeep =
    expr:
    let
      res = builtins.tryEval (builtins.deepSeq expr expr);
    in
    res;

  cleanDescription =
    opt:
    let
      rawEval = builtins.tryEval (opt.description or null);
      raw = if rawEval.success then rawEval.value else null;
      text =
        if builtins.isString raw then
          raw
        else if builtins.isAttrs raw && raw ? text && builtins.isString raw.text then
          raw.text
        else
          null;
    in
    if text == null then null else lib.strings.trim text;

  extractType =
    depth: t:
    let
      name = t.name or "unknown";
      nested = t.nestedTypes or { };
      payload = (t.functor or { }).payload or null;
    in
    if depth <= 0 then
      { kind = "unknown"; }
    else if name == "bool" then
      {
        kind = "primitive";
        value = "boolean";
      }
    else if
      builtins.elem name [
        "str"
        "singleLineStr"
        "lines"
        "commas"
        "nonEmptyStr"
        "separatedString"
        "path"
        "pathInStore"
        "pathWith"
      ]
      || lib.hasPrefix "strMatching" name
      || lib.hasPrefix "passwdEntry" name
    then
      {
        kind = "primitive";
        value = "string";
      }
    else if
      builtins.elem name [
        "int"
        "signedInt"
        "unsignedInt"
        "port"
        "float"
        "number"
        "positiveInt"
      ]
      || lib.hasPrefix "intBetween" name
      || lib.hasPrefix "ints." name
      || lib.hasPrefix "unsignedInt" name
      || lib.hasPrefix "signedInt" name
    then
      {
        kind = "primitive";
        value = "number";
      }
    else if name == "enum" && builtins.isAttrs payload && payload ? values then
      {
        kind = "enum";
        values = builtins.filter (
          v: builtins.isString v || builtins.isInt v || builtins.isFloat v || builtins.isBool v
        ) payload.values;
      }
    else if name == "enum" && builtins.isList payload then
      {
        kind = "enum";
        values = builtins.filter (
          v: builtins.isString v || builtins.isInt v || builtins.isFloat v || builtins.isBool v
        ) payload;
      }
    else if name == "nullOr" && nested ? elemType then
      {
        kind = "nullOr";
        elem = extractType depth nested.elemType;
      }
    else if (name == "listOf" || name == "nonEmptyListOf") && nested ? elemType then
      {
        kind = "list";
        elem = extractType (depth - 1) nested.elemType;
      }
    else if
      (name == "attrsOf" || name == "lazyAttrsOf" || name == "attrsWith") && nested ? elemType
    then
      {
        kind = "record";
        elem = extractType (depth - 1) nested.elemType;
      }
    else if name == "either" && nested ? left && nested ? right then
      {
        kind = "union";
        members = [
          (extractType (depth - 1) nested.left)
          (extractType (depth - 1) nested.right)
        ];
      }
    else if name == "oneOf" && builtins.isList payload then
      {
        kind = "union";
        members = map (extractType (depth - 1)) payload;
      }
    else if name == "coercedTo" && nested ? coercedType && nested ? finalType then
      {
        kind = "union";
        members = [
          (extractType (depth - 1) nested.coercedType)
          (extractType (depth - 1) nested.finalType)
        ];
      }
    else if name == "coercedTo" && nested ? finalType then
      extractType depth nested.finalType
    else if (name == "uniq" || name == "unique") && nested ? elemType then
      extractType depth nested.elemType
    else if name == "submodule" && t ? getSubOptions then
      let
        sub = tryDeep (extractTree (depth - 1) (t.getSubOptions [ ]));
      in
      if sub.success then
        {
          kind = "object";
          fields = sub.value;
        }
      else
        {
          kind = "record";
          elem = {
            kind = "unknown";
          };
        }
    else if name == "attrs" then
      {
        kind = "record";
        elem = {
          kind = "unknown";
        };
      }
    else
      { kind = "unknown"; };

  extractTree =
    depth: attrs:
    if depth <= 0 || !builtins.isAttrs attrs then
      { }
    else
      let
        visibleNames = builtins.filter (
          k:
          !(lib.hasPrefix "_" k)
          && (
            let
              v = builtins.tryEval attrs.${k};
            in
            v.success
            && builtins.isAttrs v.value
            && !(v.value.internal or false)
            && (v.value.visible or true) != false
          )
        ) (builtins.attrNames attrs);
      in
      builtins.listToAttrs (
        builtins.filter (x: x != null) (
          map (
            k:
            let
              v = attrs.${k};
              isOpt = (v._type or null) == "option";
            in
            if isOpt then
              let
                typeEval = tryDeep (extractType (depth - 1) v.type);
              in
              if typeEval.success then
                {
                  name = k;
                  value = {
                    kind = "option";
                    optional = v ? default;
                    readOnly = v.readOnly or false;
                    description = cleanDescription v;
                    type = typeEval.value;
                  };
                }
              else
                null
            else
              let
                subEval = tryDeep (extractTree (depth - 1) v);
              in
              if subEval.success && subEval.value != { } then
                {
                  name = k;
                  value = {
                    kind = "namespace";
                    fields = subEval.value;
                  };
                }
              else
                null
          ) visibleNames
        )
      );
in
{
  inherit extractTree;
}
