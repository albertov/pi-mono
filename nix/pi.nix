{
  lib,
  stdenv,
  bun,
  nodejs,
  ripgrep,
  fd,
  makeBinaryWrapper,
  autoPatchelfHook,
  node_modules,
}:

let
  bunTargetMap = {
    "x86_64-linux" = "bun-linux-x64";
    "aarch64-linux" = "bun-linux-arm64";
    "x86_64-darwin" = "bun-darwin-x64";
    "aarch64-darwin" = "bun-darwin-arm64";
  };
  bunTarget = bunTargetMap.${stdenv.hostPlatform.system};

  codingAgentPkg = lib.pipe ../packages/coding-agent/package.json [
    builtins.readFile
    builtins.fromJSON
  ];

  workspacePackageJsons = import ./workspace-packages.nix ../.;
in
stdenv.mkDerivation {
  pname = "pi";
  version = codingAgentPkg.version;
  inherit node_modules;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.intersection (lib.fileset.fromSource (lib.sources.cleanSource ../. )) (
      lib.fileset.unions ([
        # Root config
        ../package.json
        (lib.fileset.maybeMissing ../bun.lock)
        ../tsconfig.base.json
        ../tsconfig.json

        # Source code for packages needed by the binary (tui → ai → agent → coding-agent)
        ../packages/tui/src
        ../packages/tui/tsconfig.build.json
        ../packages/ai/src
        ../packages/ai/tsconfig.build.json
        ../packages/agent/src
        ../packages/agent/tsconfig.build.json
        ../packages/coding-agent/src
        ../packages/coding-agent/tsconfig.build.json

        # Binary assets
        ../packages/coding-agent/docs
        ../packages/coding-agent/examples
        ../packages/coding-agent/README.md
        ../packages/coding-agent/CHANGELOG.md
      ] ++ workspacePackageJsons)
    );
  };

  nativeBuildInputs =
    [
      bun
      nodejs # for patchShebangs
      makeBinaryWrapper
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      autoPatchelfHook
    ];

  # autoPatchelfHook needs these for the tsgo native binary on Linux
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    stdenv.cc.cc.lib # libstdc++
  ];

  # Don't shrink RPATHs or strip the bun-compiled binary — it embeds the
  # application bytecode in the ELF and patching corrupts it.
  dontPatchELF = true;
  dontStrip = true;

  configurePhase = ''
    runHook preConfigure

    # Copy pre-built node_modules from the FOD (root + workspace-specific)
    cp -R ${node_modules}/node_modules ./node_modules
    chmod -R u+w node_modules

    # Copy workspace-specific node_modules
    for dir in ${node_modules}/packages/*/node_modules; do
      if [ -d "$dir" ]; then
        pkg=$(dirname "$dir" | xargs basename)
        mkdir -p "packages/$pkg"
        cp -R "$dir" "packages/$pkg/node_modules"
        chmod -R u+w "packages/$pkg/node_modules"
      fi
    done

    # Fix workspace symlinks. The FOD used cp -RL which dereferenced workspace
    # symlinks (e.g. packages/agent/node_modules/@mariozechner/pi-ai -> ../../../ai)
    # into stale copies. Re-create them pointing to the actual workspace dirs.
    declare -A wsMap
    for ws in packages/*/package.json; do
      wsDir=$(dirname "$ws")
      wsName=$(node -e "console.log(JSON.parse(require('fs').readFileSync('$ws','utf8')).name)")
      wsMap["$wsName"]="$wsDir"
    done
    for ws in packages/*/node_modules; do
      if [ ! -d "$ws" ]; then continue; fi
      for name in "''${!wsMap[@]}"; do
        # Convert scoped package name to path: @scope/pkg -> @scope/pkg
        pkgPath="$ws/$name"
        if [ -d "$pkgPath" ]; then
          wsTarget="''${wsMap[$name]}"
          rm -rf "$pkgPath"
          # Create relative symlink: packages/agent/node_modules/@mariozechner/pi-ai -> ../../../ai
          wsBasename=$(basename "$wsTarget")
          # Count depth: packages/X/node_modules/@scope/pkg = 4 levels up to get to packages/
          relPrefix=$(realpath --relative-to="$(dirname "$pkgPath")" "$wsTarget")
          ln -s "$relPrefix" "$pkgPath"
        fi
      done
    done

    # Hoist bun's deduped packages so TypeScript module resolution can find them.
    # Bun stores packages in node_modules/.bun/<pkg>@<ver>/node_modules/<pkg>/
    # but TypeScript (tsgo/Node.js) expects a flat node_modules/ layout.
    # Walk every package directory inside .bun/ and hoist to root node_modules/.
    if [ -d node_modules/.bun ]; then
      for bunPkg in node_modules/.bun/*/node_modules; do
        if [ ! -d "$bunPkg" ]; then continue; fi
        # Handle scoped packages (@scope/name)
        for scope in "$bunPkg"/@*; do
          if [ ! -d "$scope" ]; then continue; fi
          scope_name=$(basename "$scope")
          mkdir -p "node_modules/$scope_name"
          for pkg in "$scope"/*; do
            if [ ! -d "$pkg" ] && [ ! -L "$pkg" ]; then continue; fi
            pkg_name=$(basename "$pkg")
            target="node_modules/$scope_name/$pkg_name"
            if [ ! -e "$target" ]; then
              cp -RL "$pkg" "$target"
            fi
          done
        done
        # Handle non-scoped packages
        for pkg in "$bunPkg"/*; do
          pkg_name=$(basename "$pkg")
          if [ "$pkg_name" = ".bin" ] || [[ "$pkg_name" == @* ]] || [[ "$pkg_name" == .* ]]; then
            continue
          fi
          if [ ! -d "$pkg" ] && [ ! -L "$pkg" ]; then continue; fi
          target="node_modules/$pkg_name"
          if [ ! -e "$target" ]; then
            cp -RL "$pkg" "$target" 2>/dev/null || true
          fi
        done
      done
    fi

    # Patch shebangs so tsgo and other bin scripts are executable
    patchShebangs node_modules
    patchShebangs packages/*/node_modules 2>/dev/null || true

    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild

    export HOME=$(mktemp -d)

    # Build packages in dependency order using tsgo
    echo "==> Building @mariozechner/pi-tui..."
    node node_modules/@typescript/native-preview/bin/tsgo.js -p packages/tui/tsconfig.build.json

    echo "==> Building @mariozechner/pi-ai..."
    # Note: skip generate-models — models.generated.ts is already in the source tree
    node node_modules/@typescript/native-preview/bin/tsgo.js -p packages/ai/tsconfig.build.json

    echo "==> Building @mariozechner/pi-agent-core..."
    node node_modules/@typescript/native-preview/bin/tsgo.js -p packages/agent/tsconfig.build.json

    echo "==> Building @mariozechner/pi-coding-agent..."
    # --declaration false: we only need JS output for bun build --compile,
    # and TS2742 errors from @sinclair/typebox path resolution only affect .d.ts emit
    node node_modules/@typescript/native-preview/bin/tsgo.js -p packages/coding-agent/tsconfig.build.json --declaration false --declarationMap false

    # Copy assets that the build script normally copies via shx
    (
      cd packages/coding-agent
      mkdir -p dist/modes/interactive/theme
      cp src/modes/interactive/theme/*.json dist/modes/interactive/theme/

      mkdir -p dist/modes/interactive/assets
      cp src/modes/interactive/assets/*.png dist/modes/interactive/assets/

      mkdir -p dist/core/export-html/vendor
      cp src/core/export-html/template.html src/core/export-html/template.css src/core/export-html/template.js dist/core/export-html/
      cp src/core/export-html/vendor/*.js dist/core/export-html/vendor/

      chmod +x dist/cli.js
    )

    # Compile the binary with bun
    echo "==> Compiling pi binary for ${bunTarget}..."
    bun build --compile \
      --external koffi \
      --target=${bunTarget} \
      ./packages/coding-agent/dist/bun/cli.js \
      --outfile pi-binary

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/pi

    # Install the binary
    install -Dm755 pi-binary $out/bin/.pi-unwrapped

    # Install runtime assets to share/
    install -Dm644 packages/coding-agent/package.json $out/share/pi/package.json
    cp packages/coding-agent/README.md $out/share/pi/
    cp packages/coding-agent/CHANGELOG.md $out/share/pi/

    # photon wasm
    cp node_modules/@silvia-odwyer/photon-node/photon_rs_bg.wasm $out/share/pi/

    # theme
    mkdir -p $out/share/pi/theme
    cp packages/coding-agent/dist/modes/interactive/theme/*.json $out/share/pi/theme/

    # assets (images)
    mkdir -p $out/share/pi/assets
    cp packages/coding-agent/dist/modes/interactive/assets/*.png $out/share/pi/assets/

    # export-html templates
    mkdir -p $out/share/pi/export-html/vendor
    cp packages/coding-agent/dist/core/export-html/template.html $out/share/pi/export-html/
    cp packages/coding-agent/dist/core/export-html/template.css $out/share/pi/export-html/
    cp packages/coding-agent/dist/core/export-html/template.js $out/share/pi/export-html/
    cp packages/coding-agent/dist/core/export-html/vendor/*.js $out/share/pi/export-html/vendor/

    # docs and examples
    cp -r packages/coding-agent/docs $out/share/pi/
    cp -r packages/coding-agent/examples $out/share/pi/

    # Symlink assets next to binary so dirname(process.execPath) resolution works
    ln -s $out/share/pi/photon_rs_bg.wasm $out/bin/photon_rs_bg.wasm
    ln -s $out/share/pi/theme $out/bin/theme
    ln -s $out/share/pi/assets $out/bin/assets
    ln -s $out/share/pi/export-html $out/bin/export-html
    ln -s $out/share/pi/docs $out/bin/docs
    ln -s $out/share/pi/examples $out/bin/examples
    ln -s $out/share/pi/package.json $out/bin/package.json
    ln -s $out/share/pi/README.md $out/bin/README.md
    ln -s $out/share/pi/CHANGELOG.md $out/bin/CHANGELOG.md

    # Wrap binary to inject runtime PATH dependencies
    makeBinaryWrapper $out/bin/.pi-unwrapped $out/bin/pi \
      --prefix PATH : ${lib.makeBinPath [ ripgrep fd ]}

    runHook postInstall
  '';

  meta = {
    description = "AI coding agent CLI with read, bash, edit, write tools and session management";
    homepage = "https://github.com/badlogic/pi-mono";
    license = lib.licenses.mit;
    mainProgram = "pi";
    inherit (node_modules.meta) platforms;
  };
}
