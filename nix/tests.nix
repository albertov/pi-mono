{
  lib,
  stdenvNoCC,
  bun,
  nodejs,
  node_modules,
}:

let
  workspacePackageJsons = import ./workspace-packages.nix ../.;
in
stdenvNoCC.mkDerivation {
  pname = "pi-tests";
  version = "0.0.1";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.intersection (lib.fileset.fromSource (lib.sources.cleanSource ../. )) (
      lib.fileset.unions ([
        # Root config
        ../package.json
        (lib.fileset.maybeMissing ../bun.lock)
        ../tsconfig.base.json
        ../tsconfig.json

        # Source code for all packages
        ../packages/tui/src
        ../packages/tui/tsconfig.build.json
        ../packages/ai/src
        ../packages/ai/tsconfig.build.json
        ../packages/agent/src
        ../packages/agent/tsconfig.build.json
        ../packages/coding-agent/src
        ../packages/coding-agent/test
        ../packages/coding-agent/tsconfig.build.json
        ../packages/coding-agent/vitest.config.ts

        # docs and examples needed by the build
        ../packages/coding-agent/docs
        ../packages/coding-agent/examples
        ../packages/coding-agent/README.md
        ../packages/coding-agent/CHANGELOG.md
      ] ++ workspacePackageJsons)
    );
  };

  nativeBuildInputs = [ bun nodejs ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    export HOME=$(mktemp -d)

    # Copy pre-built node_modules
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

    # Fix workspace symlinks (same logic as pi.nix)
    declare -A wsMap
    for ws in packages/*/package.json; do
      wsDir=$(dirname "$ws")
      wsName=$(node -e "console.log(JSON.parse(require('fs').readFileSync('$ws','utf8')).name)")
      wsMap["$wsName"]="$wsDir"
    done
    for ws in packages/*/node_modules; do
      if [ ! -d "$ws" ]; then continue; fi
      for name in "''${!wsMap[@]}"; do
        pkgPath="$ws/$name"
        if [ -d "$pkgPath" ]; then
          wsTarget="''${wsMap[$name]}"
          rm -rf "$pkgPath"
          relPrefix=$(realpath --relative-to="$(dirname "$pkgPath")" "$wsTarget")
          ln -s "$relPrefix" "$pkgPath"
        fi
      done
    done

    # Hoist bun's deduped packages (same logic as pi.nix)
    if [ -d node_modules/.bun ]; then
      for bunPkg in node_modules/.bun/*/node_modules; do
        if [ ! -d "$bunPkg" ]; then continue; fi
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

    patchShebangs node_modules
    patchShebangs packages/*/node_modules 2>/dev/null || true

    # Run vitest on coding-agent.
    # Only include tests known to pass in the nix sandbox (no network,
    # no home dir, no git, no subprocess spawning). Expand as more tests
    # are made sandbox-compatible.
    echo "==> Running coding-agent tests..."
    cd packages/coding-agent
    node --experimental-vm-modules ../../node_modules/vitest/vitest.mjs run \
      test/compaction-serialization.test.ts \
      test/compaction-extensions-example.test.ts \
      test/clipboard-image.test.ts \
      test/clipboard-image-bmp-conversion.test.ts \
      test/footer-data-provider.test.ts \
      test/frontmatter.test.ts \
      test/git-ssh-url.test.ts \
      test/image-processing.test.ts \
      test/initial-message.test.ts \
      test/package-manager.test.ts \
      test/package-manager-ssh.test.ts \
      test/path-utils.test.ts \
      test/plan-mode-utils.test.ts \
      test/print-mode.test.ts \
      test/prompt-templates.test.ts \
      test/rpc-jsonl.test.ts \
      test/session-info-modified-timestamp.test.ts \
      test/session-manager/build-context.test.ts \
      test/session-manager/custom-session-id.test.ts \
      test/session-manager/file-operations.test.ts \
      test/session-manager/labels.test.ts \
      test/session-manager/migration.test.ts \
      test/session-manager/save-entry.test.ts \
      test/settings-manager.test.ts \
      test/settings-manager-bug.test.ts \
      test/skills.test.ts \
      test/system-prompt.test.ts \
      test/theme-export.test.ts \
      test/trigger-compact-extension.test.ts \
      2>&1

    runHook postBuild
  '';

  installPhase = ''
    # checks need an output; write a success marker
    mkdir -p $out
    echo "tests passed" > $out/result
  '';
}
