{ xwayland-satellite }:

xwayland-satellite.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./titlebar.patch ];
})
