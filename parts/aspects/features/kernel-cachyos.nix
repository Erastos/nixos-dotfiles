{ den, ... }: {
  den.aspects.cachyos-kernel = {
    nixos = { pkgs, ... }:
      let
        kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto-x86_64-v3;
      in {
        boot.kernelPackages = kernelPackages.extend (_self: super: {
          vmware = super.vmware.overrideAttrs (old: {
            makeFlags = (old.makeFlags or []) ++ [
              "CC=${super.kernel.stdenv.cc}/bin/clang"
            ];
            # Sign after stripping so the module signatures remain valid.
            postFixup = (old.postFixup or "") + ''
              for module in vmmon vmnet; do
                ${pkgs.kmodigest}/bin/kmodigest "$out/lib/modules/${super.kernel.modDirVersion}/misc/$module.ko"
              done
            '';
          });
        });
      };
  };
}
