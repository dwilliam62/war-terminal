# Warp Terminal Integration Plan for ddubsos

## Security Assessment ✅ CLEAN

The `war-terminal` project has been thoroughly audited and found to be **secure and legitimate**:

- ✅ Uses official Warp Terminal release URLs from `releases.warp.dev`
- ✅ Implements proper SHA256 hash verification
- ✅ Uses standard NixOS packaging patterns
- ✅ No privilege escalation attempts
- ✅ No malicious network operations
- ✅ Clean dependency chain with standard nixpkgs libraries
- ✅ Transparent, readable source code

**Minor cleanup needed:**
- Remove empty file `warp/t` 
- Consider making `warp-latest.sh` less aggressive (auto-runs `home-manager switch`)

## Integration Strategy

### Goal
Integrate the current Warp Terminal packaging into ddubsos while:
1. Using a different package name (`warp-terminal-current`) to avoid conflicts
2. Following ddubsos overlay patterns
3. Maintaining the existing `warp-terminal` from nixpkgs as default
4. Allowing users to opt-in to the current/bleeding-edge version

### Package Naming
- **New package name**: `warp-terminal-current` 
- **Rationale**: 
  - Distinguishes from stable `warp-terminal` in nixpkgs
  - Clearly indicates this provides the very latest version
  - Prevents conflicts with system package manager

### Integration Steps

#### 1. Add as Flake Input
Add to `ddubsos/flake.nix` inputs section:

```nix
warp-terminal-current = {
  type = "path";
  path = "../Projects/war-terminal";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

#### 2. Expose Through Overlay
Update `ddubsos/modules/core/overlays.nix`:

```nix
{ inputs, ... }:
{
  nixpkgs.overlays = [
    (final: prev: {
      # Existing packages...
      hyprpanel = inputs.hyprpanel.packages.${final.system}.default;
      ags = inputs.ags.packages.${final.system}.default;
      agsv1 = final.runCommand "agsv1" { nativeBuildInputs = [ final.makeWrapper ]; } ''
        mkdir -p $out/bin
        makeWrapper ${inputs.ags.packages.${final.system}.default}/bin/ags $out/bin/agsv1
      '';
      wfetch = inputs.wfetch.packages.${final.system}.default;
      quickshell = inputs.quickshell.packages.${final.system}.default;
      
      # NEW: Current Warp Terminal
      warp-terminal-current = final.callPackage "${inputs.warp-terminal-current}/warp/package.nix" { };
    })
  ];
}
```

#### 3. Create Optional Module
Create `ddubsos/modules/apps/warp-terminal-current.nix`:

```nix
{ lib, pkgs, config, ... }:

with lib;

let
  cfg = config.programs.warp-terminal-current;
in
{
  options.programs.warp-terminal-current = {
    enable = mkEnableOption "Warp Terminal (current/bleeding-edge version)";
    
    package = mkOption {
      type = types.package;
      default = pkgs.warp-terminal-current;
      description = "The warp-terminal-current package to use";
    };
    
    waylandSupport = mkOption {
      type = types.bool;
      default = true;
      description = "Enable Wayland support for Warp Terminal";
    };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];
    
    # Optional: create desktop entry with different name
    environment.etc."xdg/applications/warp-terminal-current.desktop".text = ''
      [Desktop Entry]
      Name=Warp Terminal (Current)
      Comment=Rust-based terminal (Latest Version)
      Exec=warp-terminal
      Icon=warp-terminal
      Type=Application
      Categories=System;TerminalEmulator;
      StartupWMClass=warp
    '';
  };
}
```

#### 4. Usage Documentation
Users can then enable it in their configurations with:

```nix
programs.warp-terminal-current.enable = true;
```

### File Structure in ddubsos
```
ddubsos/
├── flake.nix (add input)
├── modules/core/overlays.nix (expose package)  
├── modules/apps/warp-terminal-current.nix (new optional module)
└── hosts/*/default.nix (users opt-in as needed)
```

### Benefits of This Approach

1. **Non-invasive**: Doesn't affect existing `warp-terminal` package
2. **Follows ddubsos patterns**: Uses overlay system correctly  
3. **Optional**: Users must explicitly enable the current version
4. **Maintainable**: Easy to update via the war-terminal repo
5. **Clear naming**: Distinguishes purpose from stable version
6. **Desktop integration**: Creates separate desktop entry

### Implementation Workflow

1. **Test locally first**: Implement in dev branch of war-terminal
2. **Clean up**: Remove the empty `t` file and any unnecessary components
3. **Adapt package.nix**: Ensure it works correctly in ddubsos context
4. **Update scripts**: Modify update scripts to work with ddubsos integration
5. **Documentation**: Update README in war-terminal for ddubsos usage

### Maintenance Strategy

- **war-terminal repo**: Maintains the packaging and update scripts
- **ddubsos**: Simply references the war-terminal flake input
- **Updates**: Users can update by running flake update in ddubsos
- **Rollbacks**: NixOS generation rollback handles any issues

## Next Steps

1. ✅ Clean up war-terminal project (remove `t` file)
2. ✅ Create improved package.nix that works well with ddubsos
3. ✅ Add flake.nix to war-terminal project for proper flake support
4. ✅ Test integration locally in dev branch
5. ⏳ Integrate into ddubsos following the plan above
6. ⏳ Document usage in ddubsos documentation

## Compatibility Notes

- **NixOS Version**: Compatible with nixos-unstable (ddubsos standard)
- **Architecture**: Supports x86_64-linux and aarch64-linux
- **Wayland**: Full Wayland support available
- **Dependencies**: All dependencies available in nixpkgs

## Risk Assessment: LOW

- ✅ Source is clean and audited
- ✅ Non-breaking change (additive only) 
- ✅ Follows established ddubsos patterns
- ✅ Easy rollback via NixOS generations
- ✅ Doesn't conflict with existing packages
