_final: prev:
let
  # Both protocol scanners must compile the same private wire contract.
  geometryProtocol = ''
    cp ${../patches/niri-satellite-geometry-v1.xml} niri-satellite-geometry-v1.xml
  '';
in
{
  niri = prev.niri.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../patches/niri/satellite-geometry.patch ];
    postPatch = (old.postPatch or "") + geometryProtocol;
  });
  xwayland-satellite = prev.xwayland-satellite.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../patches/xwayland-satellite/early-fullscreen.patch
      ../patches/xwayland-satellite/popup-origin.patch
      ../patches/xwayland-satellite/configure-ack.patch

      # Window ownership and lifecycle.
      ../patches/xwayland-satellite/transient-parent-resolution.patch
      ../patches/xwayland-satellite/focus-ownership.patch
      ../patches/xwayland-satellite/wine-hidden-windows.patch
      ../patches/xwayland-satellite/fullscreen-state-machine.patch

      # Monitor selection and parent-relative geometry.
      ../patches/xwayland-satellite/stable-primary-output.patch
      ../patches/xwayland-satellite/popup-coordinate-tracking.patch

      # Use Niri's placement when launched on its private connection.
      ../patches/xwayland-satellite/niri-geometry.patch

      # Restore iconified X clients before handing keyboard focus back.
      ../patches/xwayland-satellite/icccm-focus.patch
    ];
    postPatch = (old.postPatch or "") + geometryProtocol;

    # The integration fixture runs its own compositor and rootless Xwayland.
    doCheck = true;
    nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ prev.xwayland ];
    preCheck = ''
      export XDG_RUNTIME_DIR=$(mktemp -d)
    '';
    cargoTestFlags = [ "--lib" "--test" "integration" ];
    checkFlags = [
      "activation"
      "focus"
      "transient"
      "override_redirect"
      "hidden_helper"
      "fullscreen"
      "popup"
      "output"
      "scale"
      "configure_ack"
      "satellite_geometry"
      "quick_delete"
      "quick_destroy_window"
    ];
  });
}
